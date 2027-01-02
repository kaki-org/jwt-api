/**
 * ミドルウェア用キャッシュユーティリティ
 */

import type { Project } from '~/types/middleware'

/**
 * 有効期限 (TTL) 付きのメモリキャッシュ
 */
class TtlCache<T> {
  private readonly cache = new Map<string, { data: T; timestamp: number }>()

  constructor(private readonly ttl: number) {}

  set(key: string, data: T): void {
    this.cache.set(key, {
      data,
      timestamp: Date.now(),
    })
  }

  get(key: string): T | null {
    const cached = this.cache.get(key)
    if (!cached) {
      return null
    }

    // TTLチェック
    if (Date.now() - cached.timestamp > this.ttl) {
      this.cache.delete(key)
      return null
    }

    return cached.data
  }

  clear(): void {
    this.cache.clear()
  }

  has(key: string): boolean {
    return this.get(key) !== null
  }
}

// プロジェクト一覧のキャッシュ (5分間)
export const projectListCache = new TtlCache<Project[]>(5 * 60 * 1000)

// プロジェクト詳細のキャッシュ (2分間)
export const projectDetailCache = new TtlCache<Project>(2 * 60 * 1000)
