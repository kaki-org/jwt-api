import type { $Fetch } from 'nitropack'

/**
 * useApi が API のエラーレスポンス時に throw するエラー。
 * 呼び出し側は `error instanceof ApiError` で絞り込み、statusCode で判定する。
 */
export class ApiError extends Error {
  readonly statusCode: number
  readonly statusMessage: string
  readonly data?: unknown

  constructor(statusCode: number, statusMessage: string, data?: unknown) {
    super(`API Error ${statusCode}: ${statusMessage}`)
    this.name = 'ApiError'
    this.statusCode = statusCode
    this.statusMessage = statusMessage
    this.data = data
  }
}

type ApiRequestOptions = Parameters<$Fetch>[1] & {
  /** true にすると 401 以外のエラートーストを出さない (呼び出し側で表示する場合に使う) */
  suppressErrorToast?: boolean
}
type ApiRequestBody = Record<string, unknown> | BodyInit | null | undefined

/**
 * $fetchベースのHTTPクライアントコンポーザブル
 * 認証ヘッダーの自動付与、エラーハンドリングを含む
 */
export const useApi = () => {
  const authStore = useAuthStore()
  const toastStore = useToastStore()
  const { $config } = useNuxtApp()

  // APIのベースURL
  const baseURL = $config.public.apiUrl || '/api'

  /**
   * 共通のfetchオプションを作成
   * @param options カスタムオプション
   * @returns マージされたfetchオプション
   */
  const createFetchOptions = ({
    suppressErrorToast = false,
    ...options
  }: ApiRequestOptions = {}): ApiRequestOptions => {
    const defaultOptions: ApiRequestOptions = {
      baseURL,
      headers: {
        'Content-Type': 'application/json',
        'X-Requested-With': 'XMLHttpRequest',
        ...options.headers,
      },
      // 認証ヘッダーの自動付与
      onRequest({ request, options }) {
        // 認証トークンが存在する場合、Authorizationヘッダーを追加
        if (authStore.token) {
          options.headers = new Headers({
            ...Object.fromEntries(new Headers(options.headers).entries()),
            Authorization: `Bearer ${authStore.token}`,
          })
        }

        // 開発環境でのリクエストログ
        if (import.meta.dev) {
          console.log('[API Request]', request, options)
        }
      },
      // レスポンス処理
      onResponse({ response }) {
        // 開発環境でのレスポンスログ
        if (import.meta.dev) {
          console.log('[API Response]', response.status, response._data)
        }
      },
      // エラーハンドリング
      onResponseError({ request, response }) {
        const error = new ApiError(
          response.status,
          response.statusText,
          response._data
        )

        // 開発環境でのエラーログ
        if (import.meta.dev) {
          console.error('[API Error]', request, error)
        }

        // 401エラー（認証エラー）の処理
        if (response.status === 401) {
          handleUnauthorizedError()
        }
        // 呼び出し側がトーストを出す場合は共通トーストを出さない
        else if (!suppressErrorToast) {
          showErrorToast(error)
        }

        // エラーを再スローして呼び出し元で処理できるようにする
        throw error
      },
    }

    // カスタムオプションとマージ
    return {
      ...defaultOptions,
      ...options,
      headers: {
        ...defaultOptions.headers,
        ...options.headers,
      },
    }
  }

  /**
   * 401エラー（認証エラー）の処理
   */
  const handleUnauthorizedError = async () => {
    // トークンリフレッシュを試行
    const refreshed = await authStore.checkAndRefreshToken()

    if (!refreshed) {
      // リフレッシュに失敗した場合は認証状態をクリアしてログインページにリダイレクト
      authStore.resetAuth()
      toastStore.showError(
        '認証の有効期限が切れました。再度ログインしてください。'
      )
      await navigateTo('/login')
    }
  }

  /**
   * 401 以外のエラーをステータスに応じたトーストで通知する
   * @param error エラー情報
   */
  const showErrorToast = (error: ApiError) => {
    if (error.statusCode === 403) {
      handleForbiddenError()
    } else if (error.statusCode === 404) {
      handleNotFoundError()
    } else if (error.statusCode === 422) {
      handleValidationError(error.data)
    } else if (error.statusCode >= 500) {
      handleServerError()
    } else {
      handleGenericError(error)
    }
  }

  /**
   * 403エラー（認可エラー）の処理
   */
  const handleForbiddenError = () => {
    toastStore.showError('このリソースにアクセスする権限がありません。')
  }

  /**
   * 404エラー（リソースが見つからない）の処理
   */
  const handleNotFoundError = () => {
    toastStore.showError('要求されたリソースが見つかりません。')
  }

  /**
   * 422エラー（バリデーションエラー）の処理
   * @param data エラーデータ
   */
  const handleValidationError = (data: unknown) => {
    if (data && typeof data === 'object' && 'errors' in data) {
      const errors = data.errors as Record<string, string[]>
      const errorMessages = Object.values(errors).flat()
      toastStore.showError(`入力エラー: ${errorMessages.join(', ')}`)
    } else {
      toastStore.showError('入力内容に問題があります。')
    }
  }

  /**
   * 500エラー（サーバーエラー）の処理
   */
  const handleServerError = () => {
    toastStore.showError(
      'サーバーでエラーが発生しました。しばらく時間をおいて再度お試しください。'
    )
  }

  /**
   * その他のエラーの処理
   * @param error エラー情報
   */
  const handleGenericError = (error: ApiError) => {
    toastStore.showError(
      `エラーが発生しました (${error.statusCode}): ${error.statusMessage}`
    )
  }

  /**
   * GETリクエスト
   * @param url リクエストURL
   * @param options fetchオプション
   * @returns レスポンスデータ
   */
  const get = async <T = unknown>(
    url: string,
    options: ApiRequestOptions = {}
  ): Promise<T> => {
    const fetchOptions = createFetchOptions({
      ...options,
      method: 'GET' as const,
    })
    return await $fetch<T>(url, fetchOptions)
  }

  /**
   * POSTリクエスト
   * @param url リクエストURL
   * @param body リクエストボディ
   * @param options fetchオプション
   * @returns レスポンスデータ
   */
  const post = async <T = unknown>(
    url: string,
    body?: ApiRequestBody,
    options: ApiRequestOptions = {}
  ): Promise<T> => {
    const fetchOptions = createFetchOptions({
      ...options,
      method: 'POST' as const,
      body,
    })
    return await $fetch<T>(url, fetchOptions)
  }

  /**
   * PUTリクエスト
   * @param url リクエストURL
   * @param body リクエストボディ
   * @param options fetchオプション
   * @returns レスポンスデータ
   */
  const put = async <T = unknown>(
    url: string,
    body?: ApiRequestBody,
    options: ApiRequestOptions = {}
  ): Promise<T> => {
    const fetchOptions = createFetchOptions({
      ...options,
      method: 'PUT' as const,
      body,
    })
    return await $fetch<T>(url, fetchOptions)
  }

  /**
   * PATCHリクエスト
   * @param url リクエストURL
   * @param body リクエストボディ
   * @param options fetchオプション
   * @returns レスポンスデータ
   */
  const patch = async <T = unknown>(
    url: string,
    body?: ApiRequestBody,
    options: ApiRequestOptions = {}
  ): Promise<T> => {
    const fetchOptions = createFetchOptions({
      ...options,
      method: 'PATCH' as const,
      body,
    })
    return await $fetch<T>(url, fetchOptions)
  }

  /**
   * DELETEリクエスト
   * @param url リクエストURL
   * @param options fetchオプション
   * @returns レスポンスデータ
   */
  const del = async <T = unknown>(
    url: string,
    options: ApiRequestOptions = {}
  ): Promise<T> => {
    const fetchOptions = createFetchOptions({
      ...options,
      method: 'DELETE' as const,
    })
    return await $fetch<T>(url, fetchOptions)
  }

  /**
   * カスタムfetchリクエスト
   * @param url リクエストURL
   * @param options fetchオプション
   * @returns レスポンスデータ
   */
  const fetch = async <T = unknown>(
    url: string,
    options: ApiRequestOptions = {}
  ): Promise<T> => {
    const fetchOptions = createFetchOptions(options)
    return await $fetch<T>(url, fetchOptions)
  }

  return {
    // HTTPメソッド
    get,
    post,
    put,
    patch,
    delete: del,
    fetch,

    // ユーティリティ
    createFetchOptions,
  }
}
