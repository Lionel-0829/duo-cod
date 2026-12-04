<template>
  <div class="contenedor">
    <h1>Prueba de Supabase</h1>

    <p>{{ mensaje }}</p>

    <div v-if="cursos.length">
      <h2>Cursos encontrados:</h2>

      <div v-for="curso in cursos" :key="curso.id">
        {{ curso.nombre }}
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { supabase } from '../services/supabase.js'

const mensaje = ref('Conectando con Supabase...')
const cursos = ref([])

onMounted(async () => {
  const { data, error } = await supabase.from('cursos').select('*').order('id')

  if (error) {
    mensaje.value = 'Error de conexión: ' + error.message
    return
  }

  cursos.value = data
  mensaje.value = '¡Conexión exitosa con Supabase!'
})
</script>

<style scoped>
.contenedor {
  padding: 30px;
  color: #071d49;
}
</style>
