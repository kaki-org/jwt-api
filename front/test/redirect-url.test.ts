import { describe, expect, it } from 'vitest'
import { getRedirectUrl } from '../server/utils/redirect-url'

const BASE_URL = 'https://u.example.com'
const HEROKU_URL = 'https://front.herokuapp.com'

describe('getRedirectUrl', () => {
  it('HTTP のアクセスはパスとクエリを保って BASE_URL へ転送する', () => {
    expect(
      getRedirectUrl(BASE_URL, {
        host: 'u.example.com',
        protocol: 'http',
        path: '/login?a=1',
      })
    ).toBe('https://u.example.com/login?a=1')
  })

  it('herokuapp.com へのアクセスは HTTPS でも転送する', () => {
    expect(
      getRedirectUrl(BASE_URL, {
        host: 'front.herokuapp.com',
        protocol: 'https',
        path: '/',
      })
    ).toBe('https://u.example.com/')
  })

  it('BASE_URL と同じホストへの HTTPS アクセスは転送しない', () => {
    const request = { protocol: 'https', path: '/' }
    expect(
      getRedirectUrl(BASE_URL, { ...request, host: 'u.example.com' })
    ).toBeNull()
    expect(
      getRedirectUrl(HEROKU_URL, { ...request, host: 'front.herokuapp.com' })
    ).toBeNull()
  })

  it('BASE_URL が無ければ転送しない', () => {
    expect(
      getRedirectUrl(undefined, {
        host: 'front.herokuapp.com',
        protocol: 'http',
        path: '/',
      })
    ).toBeNull()
  })
})
