# 依存パッケージのインストールまでを行う共通ステージ
FROM node:26.15.1-alpine AS base

ARG WORKDIR=app

ENV LANG=C.UTF-8 \
    TZ=Asia/Tokyo \
    HOST=0.0.0.0

WORKDIR /${WORKDIR}

# Node.js 25 以降は corepack を同梱しないため npm から入れる
# pnpm のバージョンは package.json の packageManager に従う
RUN npm install -g corepack@0.37.0 && corepack enable

COPY package.json pnpm-lock.yaml pnpm-workspace.yaml .npmrc ./
RUN pnpm install --frozen-lockfile

COPY . ./

# 開発用(docker-compose.yml から target: dev で使う)
FROM base AS dev

ARG API_URL
ENV API_URL=${API_URL}

CMD ["pnpm", "run", "dev"]

# 本番用の .output を作る
FROM base AS build

# runtimeConfig.public の値はビルド時に埋め込まれる
ARG API_URL
ARG APP_NAME
ENV API_URL=${API_URL} \
    APP_NAME=${APP_NAME}

RUN pnpm run build

# 本番用。.output は依存込みで自己完結しているため node_modules は不要
FROM node:26.15.1-alpine AS production

ARG WORKDIR=app

ENV NODE_ENV=production \
    LANG=C.UTF-8 \
    TZ=Asia/Tokyo \
    HOST=0.0.0.0

WORKDIR /${WORKDIR}

COPY --from=build --chown=node:node /${WORKDIR}/.output ./.output

USER node

CMD ["node", ".output/server/index.mjs"]
