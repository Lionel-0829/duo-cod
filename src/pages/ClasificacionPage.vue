<template>
  <main class="page">
    <span class="eyebrow">Comunidad Duo Cod</span>
    <h1 class="page-title">Clasificación</h1>
    <p class="page-subtitle">Los estudiantes con más puntos aparecen en los primeros puestos.</p>
    <div v-if="cargando" class="empty">Cargando clasificación...</div>
    <div v-else-if="error" class="status error">{{ error }}</div>
    <div v-else-if="!usuarios.length" class="empty">Todavía no hay puntajes para mostrar.</div>
    <div v-else class="card table-wrap">
      <table class="data-table">
        <thead>
          <tr>
            <th>Puesto</th>
            <th>Usuario</th>
            <th>Puntos</th>
            <th>Lecciones</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="(u, i) in usuarios" :key="u.id">
            <td>
              <span class="rank" :class="['gold', 'silver', 'bronze'][i]">{{ i + 1 }}</span>
            </td>
            <td>
              <router-link :to="`/usuarios/${u.id}`" class="row items-center no-wrap q-gutter-sm"
                ><img v-if="u.avatar_url" :src="u.avatar_url" class="avatar" alt="Avatar" /><span
                  v-else
                  class="avatar"
                  >👤</span
                ><strong>{{ u.nombre_usuario }}</strong></router-link
              >
            </td>
            <td class="text-weight-bold">{{ u.puntos }}</td>
            <td>{{ u.lecciones_completadas }}</td>
          </tr>
        </tbody>
      </table>
    </div>
  </main>
</template>
<script setup>
import { ref, onMounted, onUnmounted } from 'vue'
import { obtenerClasificacion } from '@/services/duocod.js'
import { supabase } from '@/services/supabase.js'
const usuarios = ref([]),
  cargando = ref(true),
  error = ref('')
let canal
async function cargar() {
  try {
    usuarios.value = await obtenerClasificacion()
    error.value = ''
  } catch (e) {
    error.value = e.message
  } finally {
    cargando.value = false
  }
}
onMounted(async () => {
  await cargar()
  canal = supabase
    .channel('clasificacion-en-vivo')
    .on('postgres_changes', { event: '*', schema: 'public', table: 'puntos' }, cargar)
    .subscribe()
})
onUnmounted(() => {
  if (canal) supabase.removeChannel(canal)
})
</script>
