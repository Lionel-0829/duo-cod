
<template>
  <main class="page page-narrow">
    <section class="form-card">
      <div class="text-center q-mb-lg">
        <span class="eyebrow">DUO COD</span>
        <h1 class="page-title">{{ titulo }}</h1>
        <p class="page-subtitle">{{ subtitulo }}</p>
      </div>

      <form v-if="modo === 'login' || modo === 'registro'" @submit.prevent="enviarAuth">
        <div v-if="modo === 'registro'" class="form-field">
          <label>Nombre de usuario</label>
          <input
            v-model.trim="nombre"
            required
            minlength="3"
            maxlength="24"
            autocomplete="username"
            placeholder="Tu nombre"
          />
        </div>

        <div class="form-field">
          <label>Correo electrónico</label>
          <input
            v-model.trim="email"
            type="email"
            required
            autocomplete="email"
            placeholder="nombre@correo.com"
          />
        </div>

        <div class="form-field">
          <label>Contraseña</label>
          <input
            v-model="password"
            type="password"
            required
            minlength="6"
            autocomplete="current-password"
            placeholder="Mínimo 6 caracteres"
          />
        </div>

        <div v-if="mensaje" class="status" :class="tipoMensaje">
          {{ mensaje }}
        </div>

        <button class="btn-primary full-width" type="submit" :disabled="cargando">
          {{ cargando ? 'Procesando...' : modo === 'login' ? 'Iniciar sesión' : 'Crear cuenta' }}
        </button>
      </form>

      <form v-else-if="modo === 'recuperar'" @submit.prevent="recuperar">
        <div class="form-field">
          <label>Correo electrónico</label>
          <input
            v-model.trim="email"
            type="email"
            required
            placeholder="nombre@correo.com"
          />
        </div>

        <div v-if="mensaje" class="status" :class="tipoMensaje">
          {{ mensaje }}
        </div>

        <button class="btn-primary full-width" :disabled="cargando">
          Enviar enlace de recuperación
        </button>
      </form>

      <form v-else @submit.prevent="cambiarPassword">
        <div class="form-field">
          <label>Nueva contraseña</label>
          <input
            v-model="password"
            type="password"
            required
            minlength="6"
            autocomplete="new-password"
          />
        </div>

        <div class="form-field">
          <label>Repetir contraseña</label>
          <input
            v-model="confirmarPassword"
            type="password"
            required
            minlength="6"
            autocomplete="new-password"
          />
        </div>

        <div v-if="mensaje" class="status" :class="tipoMensaje">
          {{ mensaje }}
        </div>

        <button class="btn-primary full-width" :disabled="cargando">
          Guardar nueva contraseña
        </button>
      </form>

      <div v-if="modo === 'login'" class="row justify-between q-mt-md">
        <router-link to="/recuperar" class="text-primary">
          ¿Olvidaste tu contraseña?
        </router-link>
        <router-link to="/registro" class="text-primary">
          Crear cuenta
        </router-link>
      </div>

      <div v-else-if="modo === 'registro'" class="text-center q-mt-md">
        ¿Ya tenés cuenta?
        <router-link to="/login" class="text-primary text-weight-bold">
          Ingresá
        </router-link>
      </div>

      <div v-else class="text-center q-mt-md">
        <router-link to="/login" class="text-primary">
          Volver al inicio de sesión
        </router-link>
      </div>
    </section>
  </main>
</template>

<script setup>
import { ref, computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { supabase } from '@/services/supabase.js'
import { mensajeError } from '@/services/duocod.js'

const route = useRoute()
const router = useRouter()

const modo = computed(() => route.meta.mode || 'login')

const titulo = computed(
  () =>
    ({
      login: '¡Qué bueno verte!',
      registro: 'Creá tu cuenta',
      recuperar: 'Recuperar contraseña',
      restablecer: 'Elegí una contraseña nueva',
    })[modo.value],
)

const subtitulo = computed(
  () =>
    ({
      login: 'Ingresá y seguí aprendiendo.',
      registro: 'Guardá tus puntos y tu progreso.',
      recuperar: 'Te enviaremos un enlace a tu correo.',
      restablecer: 'Usá una contraseña que puedas recordar.',
    })[modo.value],
)

const nombre = ref('')
const email = ref('')
const password = ref('')
const confirmarPassword = ref('')
const cargando = ref(false)
const mensaje = ref('')
const tipoMensaje = ref('error')

async function enviarAuth() {
  cargando.value = true
  mensaje.value = ''

  try {
    if (modo.value === 'registro') {
      const { data, error } = await supabase.auth.signUp({
        email: email.value,
        password: password.value,
        options: {
          data: {
            nombre_usuario: nombre.value,
          },
          emailRedirectTo: `${window.location.origin}/#/auth/callback`,
        },
      })

      if (error) throw error

      if (data.session) {
        await router.push('/panel')
      } else {
        tipoMensaje.value = 'success'
        mensaje.value = 'Cuenta creada. Revisá tu correo para confirmar el registro.'
      }
    } else {
      const { error } = await supabase.auth.signInWithPassword({
        email: email.value,
        password: password.value,
      })

      if (error) throw error

      await router.push(String(route.query.redirect || '/panel'))
    }
  } catch (e) {
    mensaje.value = mensajeError(e)
    tipoMensaje.value = 'error'
  } finally {
    cargando.value = false
  }
}

async function recuperar() {
  cargando.value = true
  mensaje.value = ''

  try {
    const { error } = await supabase.auth.resetPasswordForEmail(email.value, {
      redirectTo: `${window.location.origin}/#/restablecer`,
    })

    if (error) throw error

    tipoMensaje.value = 'success'
    mensaje.value =
      'Si el correo está registrado, vas a recibir un enlace para restablecer la contraseña.'
  } catch (e) {
    tipoMensaje.value = 'error'
    mensaje.value = mensajeError(e)
  } finally {
    cargando.value = false
  }
}

async function cambiarPassword() {
  if (password.value !== confirmarPassword.value) {
    mensaje.value = 'Las contraseñas no coinciden.'
    tipoMensaje.value = 'error'
    return
  }

  cargando.value = true
  mensaje.value = ''

  try {
    const { error } = await supabase.auth.updateUser({
      password: password.value,
    })

    if (error) throw error

    tipoMensaje.value = 'success'
    mensaje.value = 'Contraseña actualizada correctamente.'

    setTimeout(() => router.push('/panel'), 800)
  } catch (e) {
    tipoMensaje.value = 'error'
    mensaje.value = mensajeError(e)
  } finally {
    cargando.value = false
  }
}
</script>
