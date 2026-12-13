<template>
  <v-breadcrumbs
    :items="items"
    class="d-block text-truncate"
    aria-label="パンくずリスト"
  >
    <template #item="{ item }">
      <v-breadcrumbs-item>
        <div
          class="text-truncate"
          :style="{ maxWidth: '120px' }"
        >
          {{ item.text }}
        </div>
      </v-breadcrumbs-item>
    </template>
    <template #divider>
      <v-icon aria-hidden="true"> mdi-chevron-right </v-icon>
    </template>
  </v-breadcrumbs>
</template>

<script>
export default {
  setup() {
    const { pageTitle } = useMy()
    return { pageTitle }
  },
  computed: {
    items() {
      const currentRouteName = this.$route.name
      const items = [{ text: this.pageTitle(currentRouteName) }]
      const projectName = useProjectStore().currentProjectName
      if (
        projectName &&
        currentRouteName.match(/project/) &&
        !this.$vuetify.display.xs
      ) {
        // プロジェクト名を表示する
        items.unshift({ text: projectName })
      }
      return items
    },
  },
}
</script>
