<script setup>
import { computed, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import {
  authError,
  authLoading,
  isAnonymousUser,
  isAuthenticated,
  loginAccount,
  publicHandle,
  enterAsGuest,
  registerAccount,
  switchGuestAccount
} from '../stores/auth.js'

const route = useRoute()
const router = useRouter()
const mode = ref(route.query.mode === 'registro' ? 'register' : route.query.mode === 'invitado' ? 'guest' : 'login')
const message = ref('')
const localError = ref('')
const guestAlias = ref('Aprendiz')
const registerAlias = ref('Aprendiz')
const registerEmail = ref('')
const registerPassword = ref('')
const loginEmail = ref('')
const loginPassword = ref('')
const acknowledgeSwitch = ref(false)
const redirectTarget = computed(() => typeof route.query.redirect === 'string' ? route.query.redirect : '/perfil')

function errorText (error) {
  const text = String(error?.message || '')
  if (error?.status === 429 || /rate limit|too many/i.test(text)) return 'Se alcanzó temporalmente el límite de accesos. Esperá antes de volver a intentarlo.'
  if (/already|registered|exists/i.test(text)) return 'Ese correo ya está registrado. Probá iniciar sesión o recuperar el acceso.'
  if (/password/i.test(text)) return 'La contraseña no cumple los requisitos o no es correcta.'
  return text || 'No pudimos completar la operación.'
}

async function guest () {
  localError.value = ''; message.value = ''
  try {
    await enterAsGuest(guestAlias.value)
    await router.replace(redirectTarget.value)
  } catch (error) { localError.value = errorText(error) }
}

async function register () {
  localError.value = ''; message.value = ''
  try {
    const result = await registerAccount({ alias: registerAlias.value, email: registerEmail.value, password: registerPassword.value })
    if (result.session) await router.replace(redirectTarget.value)
    else message.value = 'Revisá tu correo para confirmar la cuenta. Después volvé a Duo Cod e iniciá sesión.'
  } catch (error) { localError.value = errorText(error) }
}

async function login () {
  localError.value = ''; message.value = ''
  try {
    if (isAnonymousUser.value) {
      if (!acknowledgeSwitch.value) {
        localError.value = 'Confirmá que entendés que los historiales no se fusionarán automáticamente.'
        return
      }
      await switchGuestAccount({ email: loginEmail.value, password: loginPassword.value })
    } else {
      await loginAccount({ email: loginEmail.value, password: loginPassword.value })
    }
    await router.replace(redirectTarget.value)
  } catch (error) { localError.value = errorText(error) }
}
</script>

<template>
  <q-page tabindex="-1" class="page-bg auth-page">
    <main class="container auth-container">
      <span class="eyebrow section-kicker">TU IDENTIDAD EN DUO COD</span>
      <h1>Entrá a aprender a tu manera</h1>
      <p class="lead">Podés empezar como invitado o crear una cuenta. Cada invitado recibe una identidad propia: nunca compartimos una cuenta anónima entre participantes.</p>

      <q-banner v-if="isAuthenticated" rounded class="auth-current-session">
        <q-icon name="verified_user" /> Sesión actual: <strong>{{ publicHandle }}</strong>
        <template v-if="isAnonymousUser"> · Invitado autenticado</template>
        <template v-else> · Cuenta permanente</template>
      </q-banner>

      <q-tabs v-model="mode" dense no-caps align="left" active-color="primary" indicator-color="primary" class="auth-tabs">
        <q-tab name="guest" label="Invitado" :disable="isAuthenticated" />
        <q-tab name="register" :label="isAnonymousUser ? 'Convertir cuenta' : 'Crear cuenta'" />
        <q-tab name="login" :label="isAnonymousUser ? 'Entrar a otra cuenta' : 'Iniciar sesión'" />
      </q-tabs>

      <q-card flat bordered class="auth-card">
        <section v-if="mode === 'guest'">
          <h2>Continuar como invitado</h2>
          <p>Supabase creará una sesión anónima autenticada y un identificador único para vos.</p>
          <form class="auth-form" @submit.prevent="guest">
            <q-input v-model="guestAlias" outlined label="Alias visible" maxlength="20" hint="3 a 20 caracteres: letras, números o _" />
            <q-btn type="submit" unelevated no-caps color="primary" label="Entrar como invitado" :loading="authLoading" />
          </form>
          <q-banner rounded class="auth-warning q-mt-md"><q-icon name="warning_amber" /> Si cerrás sesión, borrás los datos de la app o cambiás de dispositivo, podrías perder el acceso a esta identidad y a su historial. Convertí la sesión en una cuenta para poder recuperarla.</q-banner>
        </section>

        <section v-else-if="mode === 'register'">
          <template v-if="isAnonymousUser">
            <h2>Convertí tu invitado en una cuenta</h2>
            <p>Tu UUID y tu historial se conservan. No se crea otra cuenta ni se copian resultados desde el cliente.</p>
            <q-btn unelevated no-caps color="primary" label="Continuar conversión" to="/auth/convertir" />
          </template>
          <template v-else-if="isAuthenticated">
            <h2>Ya tenés una cuenta activa</h2>
            <p>Podés continuar con tu perfil actual.</p>
            <q-btn unelevated no-caps color="primary" label="Ir a mi perfil" to="/perfil" />
          </template>
          <template v-else>
            <h2>Crear cuenta</h2>
            <form class="auth-form" @submit.prevent="register">
              <q-input v-model="registerAlias" outlined label="Alias visible" maxlength="20" hint="3 a 20 caracteres: letras, números o _" />
              <q-input v-model="registerEmail" outlined type="email" label="Correo electrónico" autocomplete="email" />
              <q-input v-model="registerPassword" outlined type="password" label="Contraseña" autocomplete="new-password" />
              <q-btn type="submit" unelevated no-caps color="primary" label="Crear cuenta" :loading="authLoading" />
            </form>
          </template>
        </section>

        <section v-else>
          <h2>{{ isAnonymousUser ? 'Entrar a una cuenta existente' : 'Iniciar sesión' }}</h2>
          <q-banner v-if="isAnonymousUser" rounded class="auth-warning q-mb-md">
            El historial de <strong>{{ publicHandle }}</strong> no se fusionará automáticamente con la cuenta existente. Si las credenciales fallan, tu sesión de invitado se conserva.
          </q-banner>
          <form class="auth-form" @submit.prevent="login">
            <q-input v-model="loginEmail" outlined type="email" label="Correo electrónico" autocomplete="email" />
            <q-input v-model="loginPassword" outlined type="password" label="Contraseña" autocomplete="current-password" />
            <q-checkbox v-if="isAnonymousUser" v-model="acknowledgeSwitch" label="Entiendo que los historiales no se fusionan automáticamente." />
            <q-btn type="submit" unelevated no-caps color="primary" label="Iniciar sesión" :loading="authLoading" />
            <q-btn v-if="!isAnonymousUser" flat no-caps color="primary" label="Olvidé mi contraseña" to="/auth/recuperar" />
          </form>
        </section>

        <p v-if="message" class="auth-success" role="status">{{ message }}</p>
        <p v-if="localError || authError" class="auth-error" role="alert">{{ localError || authError }}</p>
      </q-card>

      <section class="auth-privacy">
        <h2>Qué se guarda y qué se muestra</h2>
        <div class="auth-privacy-grid">
          <div><q-icon name="visibility" /><strong>Visible</strong><p>Tu alias y un código público que distingue personas con alias iguales, por ejemplo <b>Aprendiz#1042</b>.</p></div>
          <div><q-icon name="lock" /><strong>Privado</strong><p>Correo, UUID de Auth, sesión y progreso. Cada participante solo puede consultar y modificar sus propios datos permitidos.</p></div>
          <div><q-icon name="password" /><strong>Contraseña</strong><p>No se guarda en tablas de Duo Cod. La administra exclusivamente Supabase Auth.</p></div>
        </div>
      </section>
    </main>
  </q-page>
</template>
