<template>
  <main class="page page-narrow">
    <router-link to="/clasificacion" class="text-primary">← Clasificación</router-link>
    <div v-if="cargando" class="empty q-mt-lg">Cargando perfil...</div>
    <div v-else-if="error" class="status error">{{ error }}</div>
    <template v-else-if="perfil"
      ><section class="card text-center q-mt-lg">
        <img
          v-if="perfil.avatar_url"
          :src="perfil.avatar_url"
          class="avatar q-mx-auto"
          style="width: 90px; height: 90px"
          alt="Avatar"
        />
        <div v-else class="avatar q-mx-auto" style="width: 90px; height: 90px; font-size: 30px">
          👤
        </div>
        <h1 class="page-title">{{ perfil.nombre_usuario }}</h1>
        <p>Miembro desde {{ new Date(perfil.creado_en).toLocaleDateString('es-AR') }}</p>
      </section>
      <div class="grid-cards q-mt-lg">
        <article class="card">
          <span class="eyebrow">Puntos</span>
          <div class="text-h4 text-primary text-weight-bold">{{ perfil.puntos }}</div>
        </article>
        <article class="card">
          <span class="eyebrow">Puesto</span>
          <div class="text-h4 text-primary text-weight-bold">
            {{ perfil.posicion ? `#${perfil.posicion}` : '—' }}
          </div>
        </article>
        <article class="card">
          <span class="eyebrow">Lecciones</span>
          <div class="text-h4 text-primary text-weight-bold">
            {{ perfil.lecciones_completadas }}
          </div>
        </article>
      </div>
      <section class="q-mt-xl">
        <h2 class="page-title text-h5">
          Progreso general · {{ perfil.porcentaje_progreso || 0 }}%
        </h2>
        <div class="progress-track">
          <div
            class="progress-fill"
            :style="{ width: (perfil.porcentaje_progreso || 0) + '%' }"
          ></div>
        </div>
      </section>
      <section class="q-mt-xl">
        <h2 class="page-title text-h5">Cursos y niveles</h2>
        <div class="grid-cards">
          <article v-for="curso in perfil.cursos || []" :key="curso.id" class="card">
            {{ curso.nombre }}
          </article>
          <article v-for="nivel in perfil.niveles_desbloqueados || []" :key="nivel.id" class="card">
            {{ nivel.curso }} · {{ nivel.nombre }}
          </article>
        </div>
      </section></template
    >
  </main>
</template>
<script setup>
import { ref, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import { obtenerPerfilPublico } from '@/services/duocod.js'
const route = useRoute(),
  perfil = ref(null),
  cargando = ref(true),
  error = ref('')
onMounted(async () => {
  try {
    perfil.value = await obtenerPerfilPublico(route.params.id)
  } catch (e) {
    error.value = e.message
  } finally {
    cargando.value = false
  }
})
</script>
