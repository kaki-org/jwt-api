import type { RouteLocationRaw } from 'vue-router'

const dateTimeFormat = new Intl.DateTimeFormat('ja', {
  dateStyle: 'medium',
  timeStyle: 'short',
})

/**
 * 旧 $my プラグインの置き換え。ページタイトル・日付表示・プロジェクトへのリンクを提供する
 */
export const useMy = () => {
  const { t } = useI18n()

  // ルート名 'account-settings' => 翻訳キー 'pages.account.settings'
  const pageTitle = (routeName: string): string =>
    t(`pages.${routeName.replace(/-/g, '.')}`)

  const dateFormat = (dateStr: string): string =>
    dateTimeFormat.format(new Date(dateStr))

  const projectLinkTo = (
    id: string | number,
    name = 'project-id-dashboard'
  ): RouteLocationRaw => ({ name, params: { id } })

  return { pageTitle, dateFormat, projectLinkTo }
}
