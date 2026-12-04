<template>
  <main class="page page-narrow">
    <span class="eyebrow">Cuenta</span>
    <h1 class="page-title">Mi perfil</h1>
    <p class="page-subtitle">Administrá la información pública de tu cuenta.</p>
    <div v-if="cargando" class="empty">Cargando perfil...</div>
    <div v-else-if="error" class="status error">{{ error }}</div>
    <template v-else>
      <section class="card q-mb-lg text-center">
        <img
          v-if="avatarActual"
          :src="avatarActual"
          class="avatar"
          style="width: 90px; height: 90px"
          alt="Avatar"
        />
        <div v-else class="avatar q-mx-auto" style="width: 90px; height: 90px; font-size: 30px">
          👤
        </div>
        <h2>{{ nombre }}</h2>
        <p>{{ email }}</p>
        <p>Miembro desde {{ fecha }}</p>
      </section>
      <section class="form-card" style="margin: 0; max-width: none">
        <form @submit.prevent="guardar">
          <div class="form-field">
            <label>Nombre de usuario</label
            ><input v-model.trim="nombre" required minlength="3" maxlength="24" />
          </div>
          <div class="form-field">
            <label>Cambiar avatar</label
            ><input
              type="file"
              accept="image/png,image/jpeg,image/webp"
              @change="seleccionarAvatar"
            />
          </div>
          <div v-if="mensaje" class="status" :class="tipoMensaje">{{ mensaje }}</div>
          <button class="btn-primary full-width" :disabled="guardando">
            {{ guardando ? 'Guardando...' : 'Guardar cambios' }}
          </button>
        </form>
      </section>
      <section class="grid-cards q-mt-lg">
        <article class="card">
          <span class="eyebrow">Puntos</span>
          <div class="text-h4 text-primary text-weight-bold">{{ estadisticas.puntos || 0 }}</div>
        </article>
        <article class="card">
          <span class="eyebrow">Lecciones completas</span>
          <div class="text-h4 text-primary text-weight-bold">
            {{ estadisticas.lecciones_completadas || 0 }}
          </div>
        </article>
        <article class="card">
          <span class="eyebrow">Puesto</span>
          <div class="text-h4 text-primary text-weight-bold">
            {{ estadisticas.posicion ? `#${estadisticas.posicion}` : '—' }}
          </div>
        </article>
      </section>
      <section class="q-mt-xl">
        <h2 class="page-title text-h5">Niveles desbloqueados</h2>
        <div class="grid-cards">
          <article
            v-for="nivel in estadisticas.niveles_desbloqueados || []"
            :key="nivel.id"
            class="card"
          >
            <strong>{{ nivel.curso }} · {{ nivel.nombre }}</strong>
          </article>
        </div>
      </section>
      <section class="q-mt-xl">
        <h2 class="page-title text-h5">Cursos en los que participás</h2>
        <div v-if="!estadisticas.cursos?.length" class="empty">
          Todavía no completaste lecciones de ningún curso.
        </div>
        <div v-else class="grid-cards">
          <article v-for="curso in estadisticas.cursos" :key="curso.id" class="card">
            <strong>{{ curso.nombre }}</strong>
          </article>
        </div>
      </section>
      <section class="q-mt-xl">
        <h2 class="page-title text-h5">
          Progreso general · {{ estadisticas.porcentaje_progreso || 0 }}%
        </h2>
        <div class="progress-track">
          <div
            class="progress-fill"
            :style="{ width: (estadisticas.porcentaje_progreso || 0) + '%' }"
          ></div>
        </div>
      </section>
      <section class="q-mt-xl">
        <h2 class="page-title text-h5">Actividad reciente</h2>
        <div v-if="!estadisticas.actividad?.length" class="empty">
          Todavía no hay actividad registrada.
        </div>
        <div v-else class="card">
          <p v-for="item in estadisticas.actividad" :key="item.id">
            {{ item.leccion }} · {{ new Date(item.fecha).toLocaleDateString('es-AR') }}
          </p>
        </div>
      </section>
    </template>
  </main>
</template>
<script setup>
import { ref, onMounted } from 'vue'
import { supabase } from '@/services/supabase.js'
import { obtenerPerfilPublico } from '@/services/duocod.js'
const id = ref(''),
  nombre = ref(''),
  email = ref(''),
  fecha = ref(''),
  avatarActual = ref(''),
  archivo = ref(null),
  estadisticas = ref({}),
  cargando = ref(true),
  guardando = ref(false),
  error = ref(''),
  mensaje = ref(''),
  tipoMensaje = ref('success')
onMounted(async () => {
  try {
    const {
      data: { user },
    } = await supabase.auth.getUser()
    id.value = user.id
    email.value = user.email
    const { data, error: e } = await supabase
      .from('perfiles')
      .select('nombre_usuario,avatar_url,creado_en')
      .eq('id', user.id)
      .single()
    if (e) throw e
    nombre.value = data.nombre_usuario
    avatarActual.value = data.avatar_url || ''
    fecha.value = new Date(data.creado_en).toLocaleDateString('es-AR')
    estadisticas.value = await obtenerPerfilPublico(user.id)
  } catch (e) {
    error.value = e.message
  } finally {
    cargando.value = false
  }
})
function seleccionarAvatar(event) {
  archivo.value = event.target.files?.[0] || null
}
async function guardar() {
  guardando.value = true
  mensaje.value = ''
  try {
    let avatar_url = avatarActual.value
    if (archivo.value) {
      if (archivo.value.size > 2 * 1024 * 1024)
        throw new Error('El avatar no puede superar los 2 MB.')
      const extension = archivo.value.name.split('.').pop().toLowerCase()
      const ruta = `${id.value}/avatar.${extension}`
      const { error: uploadError } = await supabase.storage
        .from('avatars')
        .upload(ruta, archivo.value, { upsert: true, contentType: archivo.value.type })
      if (uploadError) throw uploadError
      const { data } = supabase.storage.from('avatars').getPublicUrl(ruta)
      avatar_url = data.publicUrl
    }
    const { error: updateError } = await supabase
      .from('perfiles')
      .update({ nombre_usuario: nombre.value, avatar_url })
      .eq('id', id.value)
    if (updateError) throw updateError
    avatarActual.value = avatar_url
    tipoMensaje.value = 'success'
    mensaje.value = 'Perfil actualizado correctamente.'
  } catch (e) {
    tipoMensaje.value = 'error'
    mensaje.value = e.message
  } finally {
    guardando.value = false
  }
}
</script>
