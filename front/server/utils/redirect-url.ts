type RequestInfo = {
  host?: string
  // Heroku のルーターが付ける x-forwarded-proto の値
  protocol?: string
  // クエリ文字列を含むパス
  path: string
}

/**
 * HTTP または herokuapp.com へのアクセスを転送する先の URL を返す
 * 転送が不要なら null を返す
 */
export const getRedirectUrl = (
  baseUrl: string | undefined,
  { host = '', protocol, path }: RequestInfo
): string | null => {
  if (!baseUrl) return null

  const base = new URL(baseUrl)
  // BASE_URL 自体への転送を繰り返さないよう、転送先と同じ条件は対象外にする
  const isInsecure = protocol === 'http' && base.protocol === 'https:'
  const isHerokuHost = host.includes('herokuapp.com') && host !== base.host

  return isInsecure || isHerokuHost ? base.origin + path : null
}
