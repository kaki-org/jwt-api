# ベースイメージを指定する
# FROM ベースイメージ:タグ
#
# ステージ構成
#   base        ... 実行時に必要なものだけを入れた共通の土台
#   builder     ... ビルドツールを入れて本番用の gem をインストールする
#   development ... builder に development / test 用の gem を足す（docker-compose.yml が使う）
#   production  ... base に builder の gem とアプリだけをコピーする（heroku.yml が使う）
# heroku.yml はステージを指定せず最後のステージを使うため、production を必ず末尾に置く
FROM ruby:4.1.0-alpine AS base

# Dockerfile内で使用する変数を定義
# appが入る予定
ARG WORKDIR

# 環境変数を定義(Dockerfile, コンテナで参照可能)
# Rails ENV["TZ"] => Asia/Tokyo
# BUNDLE_FORCE_RUBY_PLATFORM => gemをビルド済みバイナリではなくソースからインストールする
# BUNDLE_WITHOUT => インストールも読み込みもしないgemのグループ
ENV HOME=/${WORKDIR} \
    LANG=C.UTF-8 \
    TZ=Asia/Tokyo \
    BUNDLE_FORCE_RUBY_PLATFORM=true \
    BUNDLE_WITHOUT=development:test

# Dockerfile内で指定した命令を実行する ... RUN, COPY, ADD, ENTRYPOINT, CMD
# 作業ディレクトリを定義
# コンテナ/app/Railsアプリ
WORKDIR ${HOME}

# apk ... Alpine Linuxのコマンド
# apk upgrade = インストールパッケージを最新のものに
# apk add = パッケージのインストールを実行
# --no-cache = パッケージをキャッシュしないようにする(Dockerイメージを軽量化する事ができる)
# libpq / yaml = pg / psych の実行に必要な共有ライブラリ
RUN apk upgrade --no-cache && \
    apk add --no-cache libpq tzdata yaml

FROM base AS builder

# gemのコンパイルにだけ必要なパッケージ。production には含めない
RUN apk add --no-cache build-base postgresql-dev yaml-dev

# ホスト側(pc)のファイルをコンテナにコピー
# COPY コピー元(ホスト) コピー先(コンテナ)
# コピー元(ホスト) ... Dockerfileがあるディレクトリ以下を指定(api) ../ NG
# コピー先(コンテナ) ... 絶対パス or 相対パス(./ ... 今いる(カレント)ディレクトリ)
COPY Gemfile* ./

# bundle install = Gemのインストールコマンド
# -j4(jobs=4) = Gemインストールの高速化
# cache = ダウンロードした .gem ファイル。インストール後は不要
RUN gem install bundler --no-document && \
    bundle install -j4 && \
    rm -rf "${GEM_HOME}/cache"

FROM builder AS development

# git と psql（rails dbconsole）は開発時にコンテナ内で使う
RUN apk add --no-cache git postgresql-client

# 空にすると全グループが対象になる
ENV BUNDLE_WITHOUT=""
RUN bundle install -j4

COPY . ./

FROM base AS production

COPY --from=builder ${GEM_HOME} ${GEM_HOME}

# . ... Dockerfileがあるディレクトリすべてのファイル(サブディレクトリを含む)
COPY . ./

# tmp は .dockerignore の対象。pumaがpidファイルを書き込むため用意する
# heroku はroot以外のユーザーで実行するため、全ユーザーに書き込みを許可する
RUN mkdir -p tmp/cache tmp/pids && \
    chmod -R 1777 tmp


# -b ... バインド。プロセスを指定したip(0.0.0.0)アドレスに紐付け(バインド)する
# CMD ["rails", "server", "-b", "0.0.0.0"]

# ホスト(PC)    | コンテナ
# ブラウザ(外部) | Rails
