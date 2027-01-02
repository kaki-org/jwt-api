/**
 * #1117 の回帰テスト: user ストアの API 呼び出しは $fetch を直接使わず useApi を経由する。
 * useApi は Nuxt の自動 import のため、グローバルに差し替えて引数を検証する。
 */

import { createPinia, setActivePinia } from 'pinia'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { useUserStore } from '../stores/user'

const user = { sub: 'sub-1', email: 'user0@example.com', name: 'user0' }

describe('useUserStore の API 呼び出し', () => {
  const api = { get: vi.fn(), patch: vi.fn(), delete: vi.fn() }

  beforeEach(() => {
    vi.resetAllMocks()
    setActivePinia(createPinia())
    vi.stubGlobal('useApi', () => api)
  })

  afterEach(() => {
    vi.unstubAllGlobals()
  })

  it('fetchUserInfo は取得したユーザーをストアに設定する', async () => {
    api.get.mockResolvedValue(user)
    const store = useUserStore()

    await store.fetchUserInfo()

    expect(api.get).toHaveBeenCalledWith('/api/v1/user')
    expect(store.current).toEqual(user)
  })

  it('updateUserInfo は変更内容を PATCH し、応答でストアを置き換える', async () => {
    const updated = { ...user, name: 'renamed' }
    api.patch.mockResolvedValue(updated)
    const store = useUserStore()
    store.setCurrentUser(user)

    await store.updateUserInfo({ name: 'renamed' })

    expect(api.patch).toHaveBeenCalledWith('/api/v1/user', { name: 'renamed' })
    expect(store.current).toEqual(updated)
  })

  it('changePassword はパスワードを PATCH する', async () => {
    const passwords = { currentPassword: 'old', newPassword: 'new' }

    await useUserStore().changePassword(passwords)

    expect(api.patch).toHaveBeenCalledWith('/api/v1/user/password', passwords)
  })

  it('deleteAccount は成功したときだけユーザーをクリアする', async () => {
    const store = useUserStore()
    store.setCurrentUser(user)
    vi.spyOn(console, 'error').mockImplementation(() => {})

    api.delete.mockRejectedValueOnce(new Error('failed'))
    await expect(store.deleteAccount()).rejects.toThrow('failed')
    expect(store.current).toEqual(user)

    api.delete.mockResolvedValueOnce(undefined)
    await store.deleteAccount()
    expect(api.delete).toHaveBeenCalledWith('/api/v1/user')
    expect(store.current).toBeNull()
  })
})
