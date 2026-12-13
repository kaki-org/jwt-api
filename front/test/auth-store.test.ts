/**
 * auth ストアの login が API 仕様どおりのリクエストボディを送ることの回帰テスト (#1384)。
 *
 * auth_token API は params.require(:auth) で { auth: { email, password } } を要求する
 * (apidoc/openapi.yaml の AuthRequest)。中身だけを送るとログインできない。
 * useApi は Nuxt の自動 import のため、グローバルに差し替えて post の引数を検証する。
 */

import { createPinia, setActivePinia } from 'pinia'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { useAuthStore } from '../stores/auth'

// jwtDecode が読めるよう、ペイロードだけ意味を持つ未署名の JWT を作る
const encode = (value: object) =>
  Buffer.from(JSON.stringify(value)).toString('base64url')
const token = `${encode({ alg: 'none' })}.${encode({ sub: '1', exp: 0, iat: 0 })}.`

describe('useAuthStore().login', () => {
  const post = vi.fn()

  beforeEach(() => {
    setActivePinia(createPinia())
    post.mockResolvedValue({ token, expires: 1, user: null })
    vi.stubGlobal('useApi', () => ({ post }))
  })

  afterEach(() => {
    vi.unstubAllGlobals()
    vi.clearAllMocks()
  })

  it('認証情報を auth で包んで POST する', async () => {
    const credentials = { email: 'user0@example.com', password: 'password' }

    await useAuthStore().login(credentials)

    expect(post).toHaveBeenCalledWith('/api/v1/auth_token', {
      auth: credentials,
    })
  })
})
