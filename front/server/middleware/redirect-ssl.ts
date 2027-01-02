import { getRedirectUrl } from '../utils/redirect-url'

// 本番で BASE_URL があるとき、HTTP と herokuapp.com へのアクセスを BASE_URL へ 301 で転送する
export default defineEventHandler((event) => {
  if (process.env.NODE_ENV !== 'production') return

  const url = getRedirectUrl(process.env.BASE_URL, {
    host: getRequestHeader(event, 'host'),
    protocol: getRequestHeader(event, 'x-forwarded-proto'),
    path: event.path,
  })
  if (url) return sendRedirect(event, url, 301)
})
