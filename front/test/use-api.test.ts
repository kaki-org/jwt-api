/**
 * #1387 の回帰テスト: useApi は ApiError を throw し、suppressErrorToast で共通トーストを止められる。
 * useApi が使うストア・useNuxtApp は Nuxt の自動 import のため、グローバルに差し替える。
 */

import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { ApiError, useApi } from '../composables/useApi'

type ResponseErrorHook = (context: {
  request: string
  response: { status: number; statusText: string; _data: unknown }
}) => void

const callOnResponseError = (
  options: Parameters<ReturnType<typeof useApi>['createFetchOptions']>[0],
  status: number,
  statusText: string
) => {
  const { createFetchOptions } = useApi()
  const hook = createFetchOptions(options)
    ?.onResponseError as unknown as ResponseErrorHook
  return () =>
    hook({ request: '/test', response: { status, statusText, _data: null } })
}

describe('useApi の onResponseError', () => {
  const showError = vi.fn()
  const checkAndRefreshToken = vi.fn()

  beforeEach(() => {
    checkAndRefreshToken.mockResolvedValue(true)
    vi.stubGlobal('useAuthStore', () => ({ token: null, checkAndRefreshToken }))
    vi.stubGlobal('useToastStore', () => ({ showError }))
    vi.stubGlobal('useNuxtApp', () => ({ $config: { public: { apiUrl: '' } } }))
  })

  afterEach(() => {
    vi.unstubAllGlobals()
    vi.clearAllMocks()
  })

  it('statusCode を持つ ApiError を throw し、共通トーストを出す', () => {
    const run = callOnResponseError({}, 404, 'Not Found')

    expect(run).toThrow(ApiError)
    expect(run).toThrow(expect.objectContaining({ statusCode: 404 }))
    expect(showError).toHaveBeenCalledWith(
      '要求されたリソースが見つかりません。'
    )
  })

  it('suppressErrorToast: true なら共通トーストを出さずに throw する', () => {
    const run = callOnResponseError(
      { suppressErrorToast: true },
      404,
      'Not Found'
    )

    expect(run).toThrow(ApiError)
    expect(showError).not.toHaveBeenCalled()
  })

  it('suppressErrorToast: true でも 401 はトークンリフレッシュを試みる', () => {
    const run = callOnResponseError(
      { suppressErrorToast: true },
      401,
      'Unauthorized'
    )

    expect(run).toThrow(ApiError)
    expect(checkAndRefreshToken).toHaveBeenCalled()
  })

  it('suppressErrorToast は $fetch に渡すオプションに残さない', () => {
    const { createFetchOptions } = useApi()

    expect(createFetchOptions({ suppressErrorToast: true })).not.toHaveProperty(
      'suppressErrorToast'
    )
  })
})
