# 技術スタック

## バックエンド（Rails API）

- **フレームワーク**: Rails（API専用モード）
- **Rubyバージョン**: `.tool-versions`を参照
- **データベース**: SQLite（本番はTurso）
- **認証**: パスワードハッシュ化にbcryptを使用したJWT
- **主要Gem**:
  - `jwt` - JSON Web Token実装
  - `bcrypt` - パスワードハッシュ化
  - `rack-cors` - クロスオリジンリソース共有
  - `sqlite3` - SQLiteアダプター（本番は`lib/turso`が継承して使う）
  - `puma` - Webサーバー

## フロントエンド（Nuxt.js）

- **フレームワーク**: Nuxt 4（SPAモード）
- **Nodeバージョン**: `front/.tool-versions`を参照
- **UIフレームワーク**: Vuetify（マテリアルデザイン）
- **主要依存関係**:
  - `@nuxtjs/i18n` - 国際化
  - `jwt-decode` - JWTトークンデコード
  - `core-js` - JavaScriptポリフィル

## 開発ツール

- **コンテナ化**: Docker & Docker Compose
- **テスト**: RSpec（Rails）、ESLint（フロントエンド）
- **コード品質**: Standard Ruby (standardrb)、Brakeman

## よく使用するコマンド

### 開発環境セットアップ
ホストで Rails を実行するため、以下に加えて必要な環境変数を README の「Rails 側の設定」に従って設定する。
```bash
# 初期セットアップ
bin/setup

# Rails APIサーバー起動
bin/rails s -p 33000

# Nuxt.jsフロントエンド起動
cd front && pnpm dev

# テスト実行
RAILS_ENV=test bundle exec rspec
bundle exec standardrb
bundle exec brakeman
```

### Docker操作
```bash
# 全サービス起動
docker compose up

# APIのみ起動
docker compose up api
```

### データベース操作
```bash
# マイグレーション実行
bin/rails db:migrate

# シードデータ投入
bin/rails db:seed

# データベースリセット
bin/rails db:reset
```

## 環境設定

- **開発環境**: 設定に`.env`ファイルを使用
- **本番環境**: 環境変数を使用したHeroku
- **主要変数**: `RAILS_MASTER_KEY`、`TURSO_DATABASE_URL`、`TURSO_AUTH_TOKEN`、`API_DOMAIN`、`BASE_URL`
