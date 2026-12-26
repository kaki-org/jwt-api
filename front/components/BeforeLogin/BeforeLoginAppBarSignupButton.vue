<template>
  <v-btn
    outlined
    class="ml-2 font-weight-bold"
    color="appblue"
    to="/signup"
  >
    {{ pageTitle('signup') }}
  </v-btn>
</template>

<script>
export default {
  setup() {
    const { pageTitle } = useMy()
    return { pageTitle }
  },
}
</script>
