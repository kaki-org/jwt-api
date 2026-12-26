/**
 * #1387 の回帰テスト: useApi は ApiError を throw し、suppressErrorToast で共通トーストを止められる。
 * #1386 の回帰テスト: 401 では 1 回だけ refresh して元リクエストを再試行し、
 * refresh に失敗したらログアウトしてログイン画面へ遷移する。
 * useApi が使う Nuxt の自動 import と $fetch はグローバルに差し替える。
 */

import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { ApiError, useApi } from '../composables/useApi'

type ResponseErrorHook = (context: {
  request: string
  response: { status: number; statusText: string; _data: unknown }
}) => void

const callOnResponseError = (
  status: number,
  options: Parameters<ReturnType<typeof useApi>['createFetchOptions']>[0] = {}
) => {
  const { createFetchOptions } = useApi()
  const hook = createFetchOptions(options)
    ?.onResponseError as unknown as ResponseErrorHook
  return () =>
    hook({
      request: '/test',
      response: { status, statusText: '', _data: null },
    })
}

const unauthorized = { statusCode: 401, statusMessage: 'Unauthorized' }

describe('useApi の onResponseError', () => {
  const showError = vi.fn()
  const refreshToken = vi.fn()

  beforeEach(() => {
    refreshToken.mockResolvedValue({})
    vi.stubGlobal('useAuthStore', () => ({ token: null, refreshToken }))
    vi.stubGlobal('useToastStore', () => ({ showError }))
    vi.stubGlobal('useNuxtApp', () => ({ $config: { public: { apiUrl: '' } } }))
  })

  afterEach(() => {
    vi.unstubAllGlobals()
    vi.clearAllMocks()
  })

  it('statusCode を持つ ApiError を throw し、共通トーストを出す', () => {
    const run = callOnResponseError(404)

    expect(run).toThrow(
      expect.objectContaining({ name: 'ApiError', statusCode: 404 })
    )
    expect(showError).toHaveBeenCalledWith(
      '要求されたリソースが見つかりません。'
    )
  })

  it('suppressErrorToast: true なら共通トーストを出さずに throw する', () => {
    const run = callOnResponseError(404, { suppressErrorToast: true })

    expect(run).toThrow(ApiError)
    expect(showError).not.toHaveBeenCalled()
  })

  it('401 では共通トーストも refresh もせず ApiError を throw する', () => {
    const run = callOnResponseError(401, { suppressErrorToast: true })

    expect(run).toThrow(ApiError)
    expect(showError).not.toHaveBeenCalled()
    expect(refreshToken).not.toHaveBeenCalled()
  })

  it('API が別オリジンでも Cookie を送受信できるよう credentials を付ける', () => {
    expect(useApi().createFetchOptions()).toMatchObject({
      credentials: 'include',
    })
  })

  it('suppressErrorToast は $fetch に渡すオプションに残さない', () => {
    const { createFetchOptions } = useApi()

    expect(createFetchOptions({ suppressErrorToast: true })).not.toHaveProperty(
      'suppressErrorToast'
    )
  })
})

describe('useApi の 401 処理', () => {
  const $fetch = vi.fn()
  const navigateTo = vi.fn()
  const authStore = {
    token: 'old-token',
    refreshToken: vi.fn(),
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

  it('suppressErrorToast でも 401 なら refresh して再試行する', async () => {
    $fetch.mockRejectedValueOnce(unauthorized).mockResolvedValueOnce('ok')
    authStore.refreshToken.mockResolvedValue({})

    await expect(
      useApi().get('/api/v1/projects', { suppressErrorToast: true })
    ).resolves.toBe('ok')

    expect(authStore.refreshToken).toHaveBeenCalledTimes(1)
    expect($fetch).toHaveBeenCalledTimes(2)
  })

  it('再試行も 401 なら refresh をくり返さずにエラーを投げる', async () => {
    $fetch.mockRejectedValue(unauthorized)
    authStore.refreshToken.mockResolvedValue({})

    await expect(useApi().get('/api/v1/projects')).rejects.toBe(unauthorized)

    expect(authStore.refreshToken).toHaveBeenCalledTimes(1)
    expect($fetch).toHaveBeenCalledTimes(2)
  })

  it('refresh に失敗したらログイン画面へ遷移してからエラーを投げる', async () => {
    $fetch.mockRejectedValue(unauthorized)
    authStore.refreshToken.mockRejectedValue(new Error('refresh failed'))

    await expect(useApi().get('/api/v1/projects')).rejects.toBe(unauthorized)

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
