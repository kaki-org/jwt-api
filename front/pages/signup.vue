<template>
  <user-form-card>
    <template #user-form-card-content>
      <v-form
        ref="form"
        v-model="isValid"
        @submit.prevent="signup"
      >
        <user-form-name v-model:name="params.user.name" />
        <user-form-email
          v-model:email="params.user.email"
          placeholder
        />
        <user-form-password
          v-model:password="params.user.password"
          set-validation
        />
        <v-btn
          type="submit"
          :disabled="!isValid || loading"
          :loading="loading"
          block
          color="appblue"
          class="white--text"
        >
          登録する
        </v-btn>
      </v-form>
    </template>
  </user-form-card>
</template>

<script setup>
definePageMeta({
  layout: 'before-login',
  middleware: ['logged-in-redirect'],
})
</script>

<script>
export default {
  data() {
    return {
      isValid: false,
      loading: false,
      params: { user: { name: '', email: '', password: '' } },
    }
  },
  methods: {
    signup() {
      this.loading = true
      setTimeout(() => {
        this.formReset()
        this.loading = false
      }, 1500)
    },
    formReset() {
      this.$refs.form.reset()
      for (const key in this.params.user) {
        this.params.user[key] = ''
      }
    },
  },
}
</script>
