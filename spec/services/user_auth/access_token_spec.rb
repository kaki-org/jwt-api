# frozen_string_literal: true

require "rails_helper"

RSpec.describe UserAuth::AccessToken do
  let!(:user) { active_user }
  let!(:encode) { described_class.new(user_id: user.id) }
  let!(:lifetime) { UserAuth.access_token_lifetime }
  let!(:expect_lifetime) { lifetime.from_now.to_i }

  describe "エンコード検証" do
    context "encode_tokenを使用する場合" do
      let!(:payload) { encode.payload }
      let!(:user_claim) { encode.send(:user_claim) }

      it "トークン有効期限は期待される時間と同じか(1秒許容)" do
        expect(encode.send(:token_expiration)).to be_within(1.seconds).of(expect_lifetime)
      end

      it "発行時のpayloadは想定通りか" do
        expect(payload[:exp]).to be_within(1.second).of(expect_lifetime)
        expect(payload[user_claim]).to eq(encode.user_id)
        expect(payload[:iss]).to eq(UserAuth.token_issuer)
        expect(payload[:aud]).to eq(UserAuth.token_audience)
      end
    end

    context "lifetimeを指定する場合" do
      let(:encode) { described_class.new(user_id: user.id, payload: {lifetime: 10.minutes}) }

      it "有効期限に反映され、payloadには残らない" do
        expect(encode.payload[:exp]).to be_within(1.second).of(10.minutes.from_now.to_i)
        expect(encode.payload).not_to have_key(:lifetime)
      end
    end
  end

  describe "デコード検証" do
    context "decode_tokenを使用する場合" do
      let!(:decode) { described_class.new(token: encode.token) }
      let!(:payload) { decode.payload }
      let!(:verify_claims) { decode.send(:verify_claims) }

      it "デコードユーザーは一致しているか" do
        expect(decode.entity_for_user).to eq(user)
      end

      it "verify_claimsは想定どおりか" do
        expect(verify_claims[:iss]).to eq(UserAuth.token_issuer)
        expect(verify_claims[:aud]).to eq(UserAuth.token_audience)
        expect(verify_claims[:algorithm]).to eq(UserAuth.token_signature_algorithm)
        expect(verify_claims[:verify_expiration]).to be_truthy
        expect(verify_claims[:verify_iss]).to be_truthy
        expect(verify_claims[:verify_aud]).to be_truthy
        expect(verify_claims[:sub]).to be_falsy
        expect(verify_claims[:verify_sub]).to be_falsy
      end

      it "有効期限内はエラーを吐いていないか" do
        travel_to(lifetime.from_now - 1.second) do
          expect(described_class.new(token: encode.token)).to be_truthy
        end
      end

      it "有効期限後トークンはエラーを吐いているか" do
        travel_to(lifetime.from_now) do
          expect { described_class.new(token: encode.token) }.to raise_error(JWT::ExpiredSignature)
        end
      end

      it "トークンが書き換えられた場合エラーを吐いているか" do
        expect { described_class.new(token: "#{encode.token}aaaaaaa") }.to raise_error(JWT::DecodeError)
      end

      it "別の鍵で署名されたtokenはエラーを吐いているか" do
        forged_token = JWT.encode(encode.payload, SecureRandom.hex(32), "HS256")
        expect { described_class.new(token: forged_token) }.to raise_error(JWT::VerificationError)
      end

      it "署名の無いtoken(alg: none)はエラーを吐いているか" do
        unsigned_token = JWT.encode(encode.payload, nil, "none")
        expect { described_class.new(token: unsigned_token) }.to raise_error(JWT::IncorrectAlgorithm)
      end

      it "subを復号できないtokenはユーザーを返さないか" do
        token = described_class.new(payload: {sub: "invalid"}).token
        expect { described_class.new(token:).entity_for_user }.to raise_error(ActiveRecord::RecordNotFound)
      end

      it "issuerが改ざんされたtokenはエラーを吐いているか" do
        invalid_token = described_class.new(payload: {iss: "invalid"}).token
        expect { described_class.new(token: invalid_token) }.to raise_error(JWT::InvalidIssuerError)
      end

      it "audienceが改ざんされたtokenはエラーを吐いているか" do
        invalid_token = described_class.new(payload: {aud: "invalid"}).token
        expect { described_class.new(token: invalid_token) }.to raise_error(JWT::InvalidAudError)
      end
    end
  end

  describe "デコードオプション" do
    context "verify_claimsを使用する場合" do
      let!(:sub) { encode.user_id }
      let!(:decode) { described_class.new(token: encode.token, options: {sub:}) }

      it "subオプションは有効か" do
        verify_claims = decode.send(:verify_claims)
        expect(verify_claims[:sub]).to eq(sub)
        expect(verify_claims[:verify_sub]).to be_truthy
      end

      it "subオプションで有効なユーザは返ってきているか" do
        expect(decode.entity_for_user).to eq(user)
      end

      it "不正なsubにはエラーを吐いているか" do
        expect do
          described_class.new(token: encode.token, options: {sub: "invalid"})
        end.to raise_error(JWT::InvalidSubError)
      end
    end
  end

  describe "not activeユーザーの挙動" do
    context "not_active_userの場合" do
      let!(:not_active) do
        User.create(name: "a", email: "a@a.a", password: "password")
      end
      let!(:encode_token) { described_class.new(user_id: not_active.id).token }
      let!(:decode_token_user) { described_class.new(token: encode_token).entity_for_user }

      it "not activeと判定されているか" do
        expect(not_active.activated).to be_falsy
      end

      it "アクティブではないユーザも取得できているか" do
        expect(decode_token_user).to eq(not_active)
      end
    end
  end

  describe "失効検証" do
    context "ログアウトを実行する場合" do
      let!(:token) { user.encode_access_token.token }

      it "発行時のpayloadにverが含まれているか" do
        expect(user.encode_access_token.payload[:ver]).to eq(user.token_version)
      end

      it "ログアウト前のトークンは有効か" do
        expect(described_class.new(token:).entity_for_user).to eq(user)
      end

      it "ログアウト後の旧トークンはエラーを吐いているか" do
        user.forget
        expect { described_class.new(token:).entity_for_user }.to raise_error(UserAuth::RevokedTokenError)
      end

      it "verクレームの無いレガシートークンはtoken_versionが初期値の間は有効か" do
        legacy_token = described_class.new(user_id: user.id).token
        expect(described_class.new(token: legacy_token).entity_for_user).to eq(user)
      end
    end
  end
end
