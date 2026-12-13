/**
 * #1386 の回帰テスト: 401 では 1 回だけ refresh して元リクエストを再試行し、
 * refresh に失敗したらログアウトしてログイン画面へ遷移する。
 * useApi が使う Nuxt の自動 import と $fetch はグローバルに差し替える。
 */

import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { useApi } from '../composables/useApi'

const unauthorized = { statusCode: 401, statusMessage: 'Unauthorized' }

describe('useApi の 401 処理', () => {
  const $fetch = vi.fn()
  const navigateTo = vi.fn()
  const authStore = {
    token: 'old-token',
    refreshToken: vi.fn(),
    resetAuth: vi.fn(),
  }
  const toastStore = { showError: vi.fn() }

  beforeEach(() => {
    vi.resetAllMocks()
    vi.stubGlobal('$fetch', $fetch)
    vi.stubGlobal('navigateTo', navigateTo)
    vi.stubGlobal('useAuthStore', () => authStore)
    vi.stubGlobal('useToastStore', () => toastStore)
    vi.stubGlobal('useNuxtApp', () => ({ $config: { public: {} } }))
  })

  afterEach(() => {
    vi.unstubAllGlobals()
  })

  it('refresh に成功したら元のリクエストを再試行して結果を返す', async () => {
    $fetch.mockRejectedValueOnce(unauthorized).mockResolvedValueOnce('ok')
    authStore.refreshToken.mockResolvedValue({})

    await expect(useApi().get('/api/v1/projects')).resolves.toBe('ok')

    expect(authStore.refreshToken).toHaveBeenCalledTimes(1)
    expect($fetch).toHaveBeenCalledTimes(2)
    expect(navigateTo).not.toHaveBeenCalled()
  })

  it('再試行も 401 なら refresh をくり返さずにエラーを投げる', async () => {
    $fetch.mockRejectedValue(unauthorized)
    authStore.refreshToken.mockResolvedValue({})

    await expect(useApi().get('/api/v1/projects')).rejects.toBe(unauthorized)

    expect(authStore.refreshToken).toHaveBeenCalledTimes(1)
    expect($fetch).toHaveBeenCalledTimes(2)
  })

  it('refresh に失敗したら認証状態をクリアしてログイン画面へ遷移してからエラーを投げる', async () => {
    $fetch.mockRejectedValue(unauthorized)
    authStore.refreshToken.mockRejectedValue(new Error('refresh failed'))

    await expect(useApi().get('/api/v1/projects')).rejects.toBe(unauthorized)

    expect(authStore.resetAuth).toHaveBeenCalled()
    expect(navigateTo).toHaveBeenCalledWith('/login')
    expect($fetch).toHaveBeenCalledTimes(1)
  })

  it('auth_token 配下の 401 では refresh しない', async () => {
    $fetch.mockRejectedValue(unauthorized)

    await expect(useApi().post('/api/v1/auth_token/refresh')).rejects.toBe(
      unauthorized
    )

    expect(authStore.refreshToken).not.toHaveBeenCalled()
    expect(navigateTo).not.toHaveBeenCalled()
  })
})
