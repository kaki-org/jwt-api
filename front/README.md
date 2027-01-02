# front（Nuxt 4 SPA）

## Build Setup

```bash
# install dependencies
$ pnpm install

# serve with hot reload at localhost:3000
$ pnpm dev

# build for production and launch server
$ pnpm build
$ pnpm start

# generate static project
$ pnpm generate
```

`API_URL`（例: `http://localhost:33000`）でバックエンドの接続先を指定する。設定例はルートの README を参照。

## ディレクトリ

ソースは Nuxt 4 既定の `app/` ではなく `front/` 直下に置く。

- `public/`: 静的ファイル。`public/favicon.ico` は `/favicon.ico` で配信される
- `stores/`: Pinia ストア（[stores/README.md](stores/README.md)）

その他の構成と規約は [CLAUDE.md](CLAUDE.md) を参照。
