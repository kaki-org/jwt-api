<template>
  <v-container>
    <NuxtPage />
  </v-container>
</template>

<script setup>
definePageMeta({
  layout: 'project',
  middleware: ['authentication', 'get-project-list', 'get-project-current'],
  // id なしの /project を 404 にする。validate はミドルウェアより先に走るため、
  // プロジェクトが存在するかの判定は get-project-current ミドルウェアで行う
  validate: (route) => route.name !== 'project',
})
</script>
