/**
 * #1384 の回帰テスト: login は API 仕様 (AuthRequest) どおり { auth: { email, password } } を送る。
 * useApi は Nuxt の自動 import のため、グローバルに差し替えて post の引数を検証する。
 */

import { createPinia, setActivePinia } from 'pinia'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { useAuthStore } from '../stores/auth'

describe('useAuthStore().login', () => {
  const post = vi.fn()

  beforeEach(() => {
    setActivePinia(createPinia())
    // token を空にして setAuth の jwtDecode を通さない
    post.mockResolvedValue({ token: '', expires: 1, user: null })
    vi.stubGlobal('useApi', () => ({ post }))
  })

  afterEach(() => {
    vi.unstubAllGlobals()
  })

  it('認証情報を auth で包んで POST する', async () => {
    const credentials = { email: 'user0@example.com', password: 'password' }

    await useAuthStore().login(credentials)

    expect(post).toHaveBeenCalledWith(
      '/api/v1/auth_token',
      { auth: credentials },
      { suppressErrorToast: true }
    )
  })
})

// #1386 の回帰テスト: 同時に呼ばれた refresh は 1 回だけ送る
describe('useAuthStore().refreshToken', () => {
  const post = vi.fn()

  beforeEach(() => {
    setActivePinia(createPinia())
    post.mockReset()
    vi.stubGlobal('useApi', () => ({ post }))
  })

  afterEach(() => {
    vi.unstubAllGlobals()
  })

  it('実行中の refresh があれば同じ Promise を返す', async () => {
    post.mockResolvedValue({ token: '', expires: 1, user: null })
    const store = useAuthStore()

    await Promise.all([store.refreshToken(), store.refreshToken()])

    expect(post).toHaveBeenCalledTimes(1)
  })

  it('完了後の呼び出しでは新しく refresh を送る', async () => {
    post.mockResolvedValue({ token: '', expires: 1, user: null })
    const store = useAuthStore()

    await store.refreshToken()
    await store.refreshToken()

    expect(post).toHaveBeenCalledTimes(2)
  })
})
