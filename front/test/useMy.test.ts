import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { createI18n } from 'vue-i18n'
import { useMy } from '../composables/useMy'
import en from '../locales/en.json'
import ja from '../locales/ja.json'

describe('useMy', () => {
  beforeEach(() => {
    // useI18n は Nuxt の自動インポートなので、実際の ja ロケールを読んだ vue-i18n で置き換える
    const i18n = createI18n({
      legacy: false,
      locale: 'ja',
      messages: { ja, en },
    })
    vi.stubGlobal('useI18n', () => i18n.global)
  })

  afterEach(() => {
    vi.unstubAllGlobals()
  })

  describe('pageTitle', () => {
    it.each([
      ['login', 'pages.login'],
      ['account-settings', 'pages.account.settings'],
      ['project-id-dashboard', 'pages.project.id.dashboard'],
    ])('ルート名 %s を翻訳キー %s の文言に変換する', (routeName, key) => {
      const title = useMy().pageTitle(routeName)
      expect(title).not.toBe(key)
      expect(title).toBe(
        key
          .split('.')
          .reduce<unknown>((o, k) => (o as Record<string, unknown>)[k], ja)
      )
    })
  })

  describe('dateFormat', () => {
    it('日本語の日付と時刻の形式で返す', () => {
      expect(useMy().dateFormat('2026-01-02T03:04:00')).toBe('2026/01/02 3:04')
    })
  })

  describe('projectLinkTo', () => {
    it('既定ではプロジェクトのダッシュボードへのルートを返す', () => {
      expect(useMy().projectLinkTo(1)).toEqual({
        name: 'project-id-dashboard',
        params: { id: 1 },
      })
    })

    it('ルート名を指定できる', () => {
      expect(useMy().projectLinkTo('2', 'project-id-settings')).toEqual({
        name: 'project-id-settings',
        params: { id: '2' },
      })
    })
  })
})
