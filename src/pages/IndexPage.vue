<template>
  <main class="page">
    <section class="hero">
      <span class="eyebrow">Aprendé haciendo</span>
      <h1>Programar puede ser un juego.</h1>
      <p>
        Explorá QBasic y JavaScript con lecciones cortas, desafíos y un progreso que acompaña tu
        aprendizaje.
      </p>
      <div class="row q-gutter-sm q-mt-lg">
        <q-btn unelevated color="primary" label="Explorar cursos" to="/cursos" />
        <q-btn v-if="!usuario" outline color="white" label="Crear cuenta gratis" to="/registro" />
        <q-btn v-else outline color="white" label="Ir a mi panel" to="/panel" />
      </div>
    </section>

    <section class="q-mt-xl">
      <div class="row items-end justify-between q-mb-md">
        <div>
          <span class="eyebrow">Tu próximo paso</span>
          <h2 class="page-title">Elegí un curso</h2>
        </div>
        <router-link to="/cursos" class="text-primary text-weight-bold">Ver todos →</router-link>
      </div>
      <div v-if="cargando" class="empty">Cargando cursos...</div>
      <div v-else-if="error" class="status error">{{ error }}</div>
      <div v-else-if="!cursos.length" class="empty">Todavía no hay cursos publicados.</div>
      <div v-else class="grid-cards">
        <article v-for="curso in cursos" :key="curso.id" class="card">
          <div class="course-icon">{{ curso.slug === 'javascript' ? '🟨' : '💻' }}</div>
          <h3>{{ curso.nombre }}</h3>
          <p>{{ curso.descripcion }}</p>
          <router-link :to="`/cursos/${curso.slug}`" class="btn-primary">Conocer curso</router-link>
        </article>
      </div>
    </section>

    <section class="grid-cards q-mt-xl">
      <article class="card">
        <div class="course-icon">⭐</div>
        <h3>Sumá puntos</h3>
        <p>Respondé ejercicios y guardá tus avances en tu cuenta.</p>
      </article>
      <article class="card">
        <div class="course-icon">🔓</div>
        <h3>Desbloqueá niveles</h3>
        <p>Alcanzá los puntos necesarios para seguir avanzando.</p>
      </article>
      <article class="card">
        <div class="course-icon">🏆</div>
        <h3>Subí en la clasificación</h3>
        <p>Compará tus resultados con la comunidad de Duo Cod.</p>
      </article>
    </section>
  </main>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { supabase } from '@/services/supabase.js'
import { obtenerCursos } from '@/services/duocod.js'

const cursos = ref([])
const cargando = ref(true)
const error = ref('')
const usuario = ref(null)

onMounted(async () => {
  const {
    data: { session },
  } = await supabase.auth.getSession()
  usuario.value = session?.user || null
  try {
    cursos.value = await obtenerCursos()
  } catch (e) {
    error.value = e.message
  }
  cargando.value = false
})
</script>
