<script setup>
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { authLoading, isAuthenticated, setRecoveredPassword } from '../stores/auth.js'
const router = useRouter()
const password = ref('')
const confirmPassword = ref('')
const error = ref('')
async function save () {
  error.value = ''
  if (!isAuthenticated.value) { error.value = 'Abrí nuevamente el enlace de recuperación recibido por correo.'; return }
  if (password.value.length < 8) { error.value = 'Usá una contraseña de al menos 8 caracteres.'; return }
  if (password.value !== confirmPassword.value) { error.value = 'Las contraseñas no coinciden.'; return }
  try { await setRecoveredPassword(password.value); await router.replace('/perfil') } catch (e) { error.value = e?.message || 'No se pudo cambiar la contraseña.' }
}
</script>
<template><q-page tabindex="-1" class="page-bg auth-page"><main class="container auth-container auth-container--narrow">
  <span class="eyebrow section-kicker">NUEVA CONTRASEÑA</span><h1>Recuperá tu cuenta</h1>
  <q-card flat bordered class="auth-card"><form class="auth-form" @submit.prevent="save">
    <q-input v-model="password" outlined type="password" label="Nueva contraseña" autocomplete="new-password" />
    <q-input v-model="confirmPassword" outlined type="password" label="Repetir contraseña" autocomplete="new-password" />
    <q-btn type="submit" unelevated no-caps color="primary" label="Guardar contraseña" :loading="authLoading" />
  </form><p v-if="error" class="auth-error" role="alert">{{ error }}</p></q-card>
</main></q-page></template>
