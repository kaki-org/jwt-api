<template>
  <v-container>
    {{ $store.state.project.current }}
    <nuxt-child />
  </v-container>
</template>

<script setup>
definePageMeta({
  layout: 'project',
  middleware: ['authentication', 'get-project-list', 'get-project-current'],
})
</script>

<script>
export default {
  // falseを返すページのアクセスを制限する
  validate({ store, route }) {
    return !!store.state.project.current && route.name !== 'project'
  },
}
</script>
