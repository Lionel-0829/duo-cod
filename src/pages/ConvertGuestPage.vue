<script setup>
import { computed, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { authLoading, convertGuestEmail, convertGuestPassword, isAnonymousUser, publicHandle, refreshOwnProfile } from '../stores/auth.js'

const route = useRoute()
const router = useRouter()
const email = ref('')
const password = ref('')
const confirmPassword = ref('')
const message = ref('')
const error = ref('')
const passwordStep = computed(() => route.query.step === 'password' || (!isAnonymousUser.value && localStorage.getItem('codepath.pending-conversion') === 'password'))

async function sendEmail () {
  error.value = ''; message.value = ''
  try {
    localStorage.setItem('codepath.pending-conversion', 'email')
    await convertGuestEmail(email.value)
    message.value = 'Te enviamos un correo de verificación. Abrilo en este dispositivo para continuar y conservar la misma identidad.'
  } catch (e) { error.value = e?.message || 'No se pudo enviar la verificación.' }
}
async function savePassword () {
  error.value = ''
  if (password.value.length < 8) { error.value = 'Usá una contraseña de al menos 8 caracteres.'; return }
  if (password.value !== confirmPassword.value) { error.value = 'Las contraseñas no coinciden.'; return }
  try {
    await convertGuestPassword(password.value)
    localStorage.removeItem('codepath.pending-conversion')
    await refreshOwnProfile().catch(() => {})
    await router.replace('/perfil')
  } catch (e) { error.value = e?.message || 'No se pudo establecer la contraseña.' }
}
</script>

<template>
  <q-page tabindex="-1" class="page-bg auth-page">
    <main class="container auth-container auth-container--narrow">
      <span class="eyebrow section-kicker">CONSERVÁ TU HISTORIAL</span>
      <h1>Convertir invitado</h1>
      <q-card flat bordered class="auth-card">
        <template v-if="passwordStep">
          <h2>Último paso: creá una contraseña</h2>
          <p>El correo ya fue vinculado. Tu UUID y el historial de <strong>{{ publicHandle }}</strong> siguen siendo los mismos.</p>
          <form class="auth-form" @submit.prevent="savePassword">
            <q-input v-model="password" outlined type="password" label="Nueva contraseña" autocomplete="new-password" />
            <q-input v-model="confirmPassword" outlined type="password" label="Repetir contraseña" autocomplete="new-password" />
            <q-btn type="submit" unelevated no-caps color="primary" label="Finalizar conversión" :loading="authLoading" />
          </form>
        </template>
        <template v-else-if="isAnonymousUser">
          <h2>{{ publicHandle }}</h2>
          <p>Vinculá un correo a esta misma sesión. Después de verificarlo podrás establecer una contraseña.</p>
          <form class="auth-form" @submit.prevent="sendEmail">
            <q-input v-model="email" outlined type="email" label="Correo electrónico" autocomplete="email" />
            <q-btn type="submit" unelevated no-caps color="primary" label="Enviar verificación" :loading="authLoading" />
          </form>
        </template>
        <template v-else>
          <h2>Esta sesión ya es permanente</h2>
          <p>Tu cuenta ya tiene una identidad recuperable.</p>
          <q-btn unelevated no-caps color="primary" label="Volver a mi perfil" to="/perfil" />
        </template>
        <p v-if="message" class="auth-success" role="status">{{ message }}</p>
        <p v-if="error" class="auth-error" role="alert">{{ error }}</p>
      </q-card>
    </main>
  </q-page>
</template>
