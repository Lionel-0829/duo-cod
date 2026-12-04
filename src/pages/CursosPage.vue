<template>
  <main class="page">
    <span class="eyebrow">Biblioteca</span>
    <h1 class="page-title">Cursos de programación</h1>
    <p class="page-subtitle">
      Elegí por dónde empezar. Cada curso tiene tres niveles y unidades para avanzar paso a paso.
    </p>
    <div v-if="cargando" class="empty">Cargando cursos...</div>
    <div v-else-if="error" class="status error">{{ error }}</div>
    <div v-else-if="!cursos.length" class="empty">No hay cursos disponibles.</div>
    <div v-else class="grid-cards">
      <article v-for="curso in cursos" :key="curso.id" class="card">
        <div class="course-icon">{{ curso.slug === 'javascript' ? '🟨' : '💻' }}</div>
        <h2>{{ curso.nombre }}</h2>
        <p>{{ curso.descripcion }}</p>
        <router-link :to="`/cursos/${curso.slug}`" class="btn-primary">Ver niveles</router-link>
      </article>
    </div>
  </main>
</template>
<script setup>
import { ref, onMounted } from 'vue'
import { obtenerCursos } from '@/services/duocod.js'
const cursos = ref([]),
  cargando = ref(true),
  error = ref('')
onMounted(async () => {
  try {
    cursos.value = await obtenerCursos()
  } catch (e) {
    error.value = e.message
  } finally {
    cargando.value = false
  }
})
</script>
