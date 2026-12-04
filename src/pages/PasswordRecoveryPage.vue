<script setup>
import { ref } from 'vue'
import { sendPasswordRecovery, authLoading } from '../stores/auth.js'
const email = ref('')
const message = ref('')
const error = ref('')
async function send () {
  message.value = ''; error.value = ''
  try {
    await sendPasswordRecovery(email.value)
    message.value = 'Si el correo corresponde a una cuenta, vas a recibir un enlace para recuperar el acceso.'
  } catch (e) { error.value = e?.message || 'No se pudo solicitar la recuperación.' }
}
</script>
<template>
  <q-page tabindex="-1" class="page-bg auth-page"><main class="container auth-container auth-container--narrow">
    <span class="eyebrow section-kicker">RECUPERACIÓN DE ACCESO</span><h1>Restablecer contraseña</h1>
    <q-card flat bordered class="auth-card"><p>Ingresá el correo de tu cuenta permanente.</p><form class="auth-form" @submit.prevent="send">
      <q-input v-model="email" outlined type="email" label="Correo electrónico" autocomplete="email" />
      <q-btn type="submit" unelevated no-caps color="primary" label="Enviar enlace" :loading="authLoading" />
    </form><p v-if="message" class="auth-success" role="status">{{ message }}</p><p v-if="error" class="auth-error" role="alert">{{ error }}</p></q-card>
  </main></q-page>
</template>
