# frozen_string_literal: true

require "rails_helper"

# libSQL サーバーに実際に接続して確かめる。CI ではサービスコンテナを使う
# 手元で動かすとき: docker compose --profile turso up -d libsql && TURSO_TEST_URL=http://127.0.0.1:18080 bundle exec rspec spec/lib/turso
RSpec.describe "Turso::Adapter", if: ENV["TURSO_TEST_URL"].present? do
  # 接続先が別なので、テスト用のトランザクションでは包まない
  self.use_transactional_tests = false

  let(:connection) { record_class.lease_connection }
  let(:record_class) { TursoTestRecord }
  let(:owner_class) { Class.new(TursoTestRecord) { self.table_name = "turso_owners" } }
  let(:item_class) { Class.new(TursoTestRecord) { self.table_name = "turso_items" } }

  before do
    stub_const("TursoTestRecord", Class.new(ApplicationRecord) { self.abstract_class = true })
    record_class.establish_connection(adapter: "turso", database: ENV.fetch("TURSO_TEST_URL"))
    drop_tables
    connection.create_table(:turso_owners) { |t| t.string :email, null: false, index: {unique: true} }
    connection.create_table(:turso_items) do |t|
      t.references :owner, null: false, foreign_key: {to_table: :turso_owners}
      t.string :name, limit: 30
      t.boolean :done, default: false, null: false
      t.float :score
      t.bigint :size
      t.binary :body
      t.datetime :due_at
      t.timestamps
    end
  end

  after do
    drop_tables
    record_class.remove_connection
  end

  def drop_tables
    %i[turso_items turso_owners].each { |table| connection.drop_table(table, if_exists: true) }
  end

  def create_owner(email = "a@example.com")
    owner_class.create!(email:)
  end

  it "各型の値を保存して同じ値で読み出せること" do
    due_at = Time.zone.local(2026, 12, 31, 12, 34, 56.789r)
    attributes = {name: "引用符 ' と ? と \\", done: true, score: 1.5, size: (2**60) + 1, body: "\x00\xFF".b, due_at:}
    item = item_class.create!(owner_id: create_owner.id, **attributes)

    expect(item_class.find(item.id)).to have_attributes(attributes)
    expect(item_class.where(name: attributes[:name], done: true).where("size > ?", 2**60).ids).to eq [item.id]
  end

  it "更新・削除した件数を返すこと" do
    owner = create_owner
    3.times { |n| item_class.create!(owner_id: owner.id, name: "item#{n}") }

    expect(item_class.where(name: %w[item0 item1]).update_all(done: true)).to eq 2
    expect(item_class.where(done: true).delete_all).to eq 2
    expect(item_class.count).to eq 1
  end

  it "制約違反を Active Record の例外にすること" do
    create_owner

    expect { create_owner }.to raise_error(ActiveRecord::RecordNotUnique)
    expect { owner_class.create!(email: nil) }.to raise_error(ActiveRecord::NotNullViolation)
    expect { item_class.create!(owner_id: 0) }.to raise_error(ActiveRecord::InvalidForeignKey)
    expect { connection.execute("SELECT * FROM missing_table") }.to raise_error(ActiveRecord::StatementInvalid)
  end

  describe "トランザクション" do
    it "例外が起きたら取り消し、その後も使えること" do
      expect { record_class.transaction { create_owner && raise(ArgumentError) } }.to raise_error(ArgumentError)
      expect(owner_class.count).to eq 0

      record_class.transaction { create_owner }
      expect(owner_class.count).to eq 1
    end

    it "内側だけを取り消せること" do
      record_class.transaction do
        create_owner("outer@example.com")
        record_class.transaction(requires_new: true) do
          create_owner("inner@example.com")
          raise ActiveRecord::Rollback
        end
      end

      expect(owner_class.pluck(:email)).to eq ["outer@example.com"]
    end

    it "途中で接続を失ったら例外にし、外側で実行しないこと" do
      expect do
        record_class.transaction do
          create_owner("lost@example.com")
          connection.raw_connection.send(:pipeline, [{type: "close"}])
          create_owner("outside@example.com")
        end
      end.to raise_error(ActiveRecord::ConnectionFailed)

      connection.reconnect!
      expect(owner_class.count).to eq 0
    end
  end

  it "複数の文をまとめて実行できること" do
    fixtures = {"turso_owners" => [{id: 1, email: "a@example.com"}, {id: 2, email: "b@example.com"}]}
    connection.insert_fixtures_set(fixtures, ["turso_owners"])

    expect(owner_class.order(:id).pluck(:email)).to eq %w[a@example.com b@example.com]
  end

  it "ほかの書き込みと競合したら StatementTimeout にすること" do
    allow(connection.raw_connection).to receive(:execute).and_wrap_original do |original, sql, *args|
      raise Turso::BusyError, "database is locked" if sql.include?("COUNT")

      original.call(sql, *args)
    end

    expect { owner_class.count }.to raise_error(ActiveRecord::StatementTimeout)
  end

  it "fork した子プロセスでは親の接続を捨ててつなぎ直すこと" do
    create_owner
    connection.discard!

    expect(connection).not_to be_connected
    connection.reconnect!
    expect(owner_class.count).to eq 1
  end

  it "ファイルの SQLite と異なる点を正しく答えること" do
    expect(connection).to be_database_exists
    expect(connection).to be_supports_concurrent_connections
    expect(connection.encoding).to eq "UTF-8"
    expect { connection.class.dbconsole(nil) }.to raise_error(NotImplementedError)
  end

  it "データを保ったままカラムを変更できること" do
    owner = create_owner
    item_class.create!(owner_id: owner.id, name: "item")

    connection.transaction { connection.change_column(:turso_items, :name, :string, null: false) }
    connection.change_column_null(:turso_owners, :email, true)
    item_class.reset_column_information

    expect(item_class.columns_hash["name"].null).to be false
    expect(item_class.pluck(:name, :owner_id)).to eq [["item", owner.id]]
    expect(connection.foreign_keys(:turso_items).map(&:to_table)).to eq ["turso_owners"]
    expect(connection.indexes(:turso_owners).map { |index| [index.columns, index.unique] }).to eq [[["email"], true]]
    expect { item_class.create!(owner_id: 0, name: "x") }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
