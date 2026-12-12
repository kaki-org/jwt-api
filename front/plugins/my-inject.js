class MyInject {
  constructor(i18n) {
    this.i18n = i18n
  }

  // i18nページタイトル変換
  pageTitle(routeName) {
    // routeName => 'account-settings'
    const jsonPath = `pages.${routeName.replace(/-/g, '.')}`
    const title = this.i18n.t(jsonPath)
    return title
  }

  // 日付のフォーマット変換
  dateFormat(dateStr) {
    const dateTimeFormat = new Intl.DateTimeFormat('ja', {
      dateStyle: 'medium',
      timeStyle: 'short',
    })
    return dateTimeFormat.format(new Date(dateStr))
  }

  // プロジェクトのリンクを生成する
  projectLinkTo(id, name = 'project-id-dashboard') {
    return { name, params: { id } }
  }

  // apiエラーハンドラー
  apiErrorHandler(response) {
    // ネットワークエラーの場合はresponseが存在しないので500を代入
    const statusCode = response ? response.status : 500
    const message = response ? response.statusText : 'Network Error'
    return showError({ statusCode, message })
  }
}

// 'my' => $my として提供する (Nuxt 2 の (context, inject) 形式は Nuxt 4 では動かない)
export default defineNuxtPlugin((nuxtApp) => {
  return {
    provide: {
      my: new MyInject(nuxtApp.$i18n),
    },
  }
})
