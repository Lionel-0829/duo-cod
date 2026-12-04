<template>
  <main class="page">
    <router-link :to="`/cursos/${cursoSlug}`" class="text-primary">← Volver al curso</router-link>
    <div v-if="cargando" class="empty q-mt-lg">Cargando unidades...</div>
    <div v-else-if="error" class="status error q-mt-lg">{{ error }}</div>
    <template v-else>
      <div v-if="bloqueado" class="status info q-mt-lg">
        Este nivel está bloqueado. Necesitás {{ nivel?.puntos_requeridos }} puntos para acceder.
      </div>
      <template v-else>
        <span class="eyebrow">Contenido del nivel</span>
        <h1 class="page-title">{{ nivel?.nombre }}</h1>
        <p class="page-subtitle">Elegí una unidad para ver sus lecciones.</p>
        <div v-if="!unidades.length" class="empty">
          No hay unidades disponibles para este nivel.
        </div>
        <div v-else class="grid-cards">
          <article v-for="unidad in unidades" :key="unidad.id" class="card">
            <span class="level-number">{{ String(unidad.orden).padStart(2, '0') }}</span>
            <h3>{{ unidad.titulo }}</h3>
            <p>{{ unidad.descripcion }}</p>
            <div class="q-mt-md">
              <strong>{{ leccionesPorUnidad[unidad.id]?.length || 0 }}</strong> lecciones
            </div>
            <div class="q-mt-md" v-if="leccionesPorUnidad[unidad.id]?.length">
              <router-link
                v-for="leccion in leccionesPorUnidad[unidad.id]"
                :key="leccion.id"
                :to="`/lecciones/${leccion.id}`"
                class="lesson-link"
                >{{ leccion.orden }}. {{ leccion.titulo }} →</router-link
              >
            </div>
          </article>
        </div>
      </template>
    </template>
  </main>
</template>
<script setup>
import { ref, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import { supabase } from '@/services/supabase.js'
import { obtenerUnidades, obtenerLecciones, obtenerPuntos } from '@/services/duocod.js'
const route = useRoute()
const nivel = ref(null),
  unidades = ref([]),
  leccionesPorUnidad = ref({}),
  cursoSlug = ref('qbasic'),
  cargando = ref(true),
  error = ref(''),
  bloqueado = ref(false)
onMounted(async () => {
  try {
    const { data: n, error: e } = await supabase
      .from('niveles')
      .select('id,nombre,curso_id,puntos_requeridos')
      .eq('id', route.params.id)
      .single()
    if (e) throw e
    nivel.value = n
    const { data: curso, error: errorCurso } = await supabase
      .from('cursos')
      .select('slug')
      .eq('id', n.curso_id)
      .single()
    if (errorCurso) throw errorCurso
    cursoSlug.value = curso.slug
    const {
      data: { user },
    } = await supabase.auth.getUser()
    if (user) {
      const { data: perfil } = await supabase
        .from('perfiles')
        .select('rol')
        .eq('id', user.id)
        .maybeSingle()
      const puntos = perfil?.rol === 'admin' ? Number.MAX_SAFE_INTEGER : await obtenerPuntos()
      bloqueado.value = Number(n.puntos_requeridos || 0) > puntos
    } else {
      bloqueado.value = Number(n.puntos_requeridos || 0) > 0
    }
    if (bloqueado.value) return
    unidades.value = await obtenerUnidades(n.id)
    for (const unidad of unidades.value)
      leccionesPorUnidad.value[unidad.id] = await obtenerLecciones(unidad.id)
  } catch (e) {
    error.value = e.message
  } finally {
    cargando.value = false
  }
})
</script>
<style scoped>
.lesson-link {
  display: block;
  padding: 10px 0;
  border-top: 1px solid #edf1f6;
  color: #2868ce;
  font-weight: 650;
}
</style>
