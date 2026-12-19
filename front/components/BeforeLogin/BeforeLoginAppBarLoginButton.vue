<template>
  <v-btn
    text
    class="ml-2 font-weight-bold"
    color="black"
    to="/login"
  >
    {{ pageTitle('login') }}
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
