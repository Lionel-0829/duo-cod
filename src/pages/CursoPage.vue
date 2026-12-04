<template>
  <main class="page">
    <router-link to="/cursos" class="text-primary">← Todos los cursos</router-link>
    <div v-if="cargando" class="empty q-mt-lg">Cargando curso...</div>
    <div v-else-if="error" class="status error q-mt-lg">{{ error }}</div>
    <template v-else-if="curso">
      <section class="hero q-mt-md">
        <span class="eyebrow">Curso Duo Cod</span>
        <h1>{{ curso.nombre }}</h1>
        <p>{{ curso.descripcion }}</p>
        <div class="row items-center q-gutter-md q-mt-md">
          <span>⭐ {{ puntos }} puntos</span><span>3 niveles de aprendizaje</span>
        </div>
      </section>
      <section class="q-mt-xl">
        <span class="eyebrow">Tu recorrido</span>
        <h2 class="page-title">Niveles</h2>
        <div v-if="!niveles.length" class="empty">
          Este curso todavía no tiene niveles publicados.
        </div>
        <div v-else class="grid-cards">
          <article
            v-for="nivel in niveles"
            :key="nivel.id"
            class="card level-card"
            :class="{ locked: !desbloqueado(nivel) }"
          >
            <div class="row items-center justify-between">
              <span class="level-number">0{{ nivel.orden }}</span
              ><q-icon
                :name="desbloqueado(nivel) ? 'lock_open' : 'lock'"
                size="24px"
                color="primary"
              />
            </div>
            <h3>{{ nivel.nombre }}</h3>
            <p>{{ nivel.descripcion || descripcionNivel(nivel.orden) }}</p>
            <p class="text-weight-bold">{{ nivel.puntos_requeridos || 0 }} puntos necesarios</p>
            <div class="progress-track">
              <div class="progress-fill" :style="{ width: progreso(nivel) + '%' }"></div>
            </div>
            <q-btn
              class="full-width q-mt-md"
              :color="desbloqueado(nivel) ? 'primary' : 'grey-6'"
              :outline="!desbloqueado(nivel)"
              :label="desbloqueado(nivel) ? 'Ver unidades' : 'Nivel bloqueado'"
              :disable="!desbloqueado(nivel)"
              @click="irNivel(nivel)"
            />
          </article>
        </div>
      </section>
    </template>
  </main>
</template>
<script setup>
import { ref, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { supabase } from '@/services/supabase.js'
import { obtenerCurso, obtenerNiveles, obtenerPuntos } from '@/services/duocod.js'
const route = useRoute(),
  router = useRouter()
const curso = ref(null),
  niveles = ref([]),
  puntos = ref(0),
  esAdmin = ref(false),
  cargando = ref(true),
  error = ref('')
function desbloqueado(n) {
  return esAdmin.value || Number(n.puntos_requeridos || 0) <= puntos.value
}
function progreso(n) {
  if (esAdmin.value) return 100
  const req = Number(n.puntos_requeridos || 0)
  return req === 0 ? 100 : Math.min(100, Math.round((puntos.value / req) * 100))
}
function descripcionNivel(orden) {
  return (
    [
      'Aprendé las bases y escribí tus primeros programas.',
      'Practicá estructuras y resolvé desafíos más completos.',
      'Aplicá lo aprendido en ejercicios avanzados.',
    ][Number(orden) - 1] || 'Seguí aprendiendo programación.'
  )
}
function irNivel(n) {
  router.push({ path: `/unidades/${n.id}` })
}
onMounted(async () => {
  try {
    curso.value = await obtenerCurso(route.params.slug)
    niveles.value = await obtenerNiveles(curso.value.id)
    const {
      data: { user },
    } = await supabase.auth.getUser()
    if (user) {
      const { data: perfil } = await supabase
        .from('perfiles')
        .select('rol')
        .eq('id', user.id)
        .maybeSingle()
      esAdmin.value = perfil?.rol === 'admin'
      if (!esAdmin.value) puntos.value = await obtenerPuntos()
    }
  } catch (e) {
    error.value = e.message
  } finally {
    cargando.value = false
  }
})
</script>
