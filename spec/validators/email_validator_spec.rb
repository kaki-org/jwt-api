# frozen_string_literal: true

require "rails_helper"

RSpec.describe EmailValidator do
  let(:model_class) do
    Class.new do
      include ActiveModel::Validations

      attr_accessor :email

      validates :email, email: true

      def self.name
        "EmailValidatorTestModel"
      end

      def email_activated?
        false
      end
    end
  end

  def valid_email?(email)
    model_class.new.tap { |m| m.email = email }.valid?
  end

  context "有効なメールアドレスの場合" do
    %w[
      a@ex.com
      A@EX.COM
      first.last@example.co.uk
      a.a+a@ex.com
      a_b@ex.com
      1.1@ex.com
      o'reilly@ex.com
      a~a@ex.com
      a!b#c@ex.com
      user@sub.domain.example.jp
      user@xn--wgv71a119e.jp
      a@e-x.co.jp
    ].each do |email|
      it "#{email} を受け付ける" do
        expect(valid_email?(email)).to be true
      end
    end
  end

  context "無効なメールアドレスの場合" do
    %w[
      aaa
      a.ex.com
      a@ex.
      a@ex@co.jp
      .a@ex.com
      a.@ex.com
      a..b@ex.com
      a@localhost
      a@-ex.com
      a@ex-.com
      a@e_x.com
      a@|.com
      a@?,com
      "a"@ex.com
      メール@ex.com
      a@例え.jp
      a＠ex.com
      Ａ@ex.com
      １@ex.com
    ].each do |email|
      it "#{email} を弾く" do
        expect(valid_email?(email)).to be false
      end
    end
  end

  context "255文字を超える場合" do
    it "too_long のエラーになる" do
      domain = "@example.com"
      model = model_class.new
      model.email = ("a" * (256 - domain.length)) + domain
      model.valid?
      expect(model.errors.details[:email]).to include(error: :too_long, count: 255)
    end
  end
end
