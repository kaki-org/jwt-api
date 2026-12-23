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
})

const { pageTitle, projectLinkTo } = useMy()
</script>

<script>
export default {
  // falseを返すページのアクセスを制限する
  validate({ route }) {
    // account-password
    // account-settings
    return route.name !== 'account'
  },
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
