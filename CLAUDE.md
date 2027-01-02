# CLAUDE.md

JWT認証のサンプルアプリ。Rails 8.1 APIモード (リポジトリルート) と Nuxt 4 SPA (front/) のモノレポ。API仕様の正本は apidoc/openapi.yaml。

## 全域で守ること

- バックエンドのコマンドはホストで実行する (RAILS_ENV=test bundle exec rspec / bundle exec standardrb / bundle exec brakeman / bin/rails c)。開発・テストの DB は SQLite のファイル (storage/) で、起動するサービスはない。必要な環境変数 (BASE_URL / SECRET_KEY_BASE など) は README を参照。BASE_URL が無いと JWT の iss/aud 関連の spec が落ちる。フロントエンドは front/ で pnpm。
- API は全リクエストに X-Requested-With: XMLHttpRequest ヘッダーが必要で、無いと403になる (CSRF対策)。バックエンドの実装・テスト、フロントエンドのAPI呼び出しすべてに影響する。
- 認証は HttpOnly Cookie を使うため CORS は credentials: true。ポート: API 33000 / Front 3000。
- Rubyファイルは先頭に # frozen_string_literal: true を付ける。
- コミットメッセージに Co-Authored-By 行を含めない。
- 詳細な規約は各ディレクトリの CLAUDE.md にある (app/, config/, spec/, front/)。

## セットアップ・CI

- bin/setup で DB作成・スキーマ読み込み・シード投入まで行う (db:prepare)。作り直すときは bin/rails db:reset。
- 本番の DB は Turso。接続は lib/turso のアダプタ (sqlite3 アダプタを継承) が行う。Rails の更新時は libSQL に対する spec (README の「Turso 用のアダプタ」) で確認する。
- ブランチは main のみ。PR は main ベースで作り、マージごとに Release Drafter がリリースを公開する。
- PRごとに standardrb + Brakeman + RSpec が走る (SimpleCov→Codecov)。デプロイは Heroku (heroku.yml)。
