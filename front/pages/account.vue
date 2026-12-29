<template>
  <v-container>
    <v-btn
      v-if="!!currentProject"
      small
      plain
      color="primary"
      :to="projectLinkTo(currentProject.id, dashboardPath)"
    >
      <v-icon left> mdi-chevron-double-left </v-icon>
      {{ pageTitle(dashboardPath) }}に戻る
    </v-btn>
    <NuxtPage />
  </v-container>
</template>

<script setup>
definePageMeta({
  layout: 'logged-in',
  middleware: ['authentication'],
  // 子ページ (account-settings / account-password) 以外の /account を 404 にする
  validate: (route) => route.name !== 'account',
})

const { pageTitle, projectLinkTo } = useMy()
</script>

<script>
export default {
  data() {
    return {
      dashboardPath: 'project-id-dashboard',
    }
  },
  computed: {
    currentProject() {
      return useProjectStore().current
    },
  },
}
</script>
