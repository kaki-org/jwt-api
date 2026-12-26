<template>
  <v-toolbar-title>
    {{ appName }}
  </v-toolbar-title>
</template>

<script>
export default {
  data({ $config }) {
    return {
      appName: $config.public.appName,
    }
  },
}
</script>
