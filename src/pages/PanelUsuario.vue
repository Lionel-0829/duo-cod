<template>
  <main class="page">
    <span class="eyebrow">Tu espacio de aprendizaje</span>
    <h1 class="page-title">¡Hola, {{ nombre }}!</h1>
    <p class="page-subtitle">Este es tu resumen en Duo Cod.</p>
    <div v-if="cargando" class="empty">Cargando tu progreso...</div>
    <div v-else-if="error" class="status error">{{ error }}</div>
    <template v-else>
      <div class="grid-cards q-mb-xl">
        <article class="card">
          <span class="eyebrow">Puntos totales</span>
          <div class="text-h3 text-weight-bolder text-primary q-mt-sm">{{ datos.puntos || 0 }}</div>
          <p>Seguí completando lecciones para sumar.</p>
        </article>
        <article class="card">
          <span class="eyebrow">Lecciones completadas</span>
          <div class="text-h3 text-weight-bolder text-primary q-mt-sm">
            {{ datos.lecciones_completadas || 0 }}
          </div>
          <p>Cada desafío te acerca a tu próxima meta.</p>
        </article>
        <article class="card">
          <span class="eyebrow">Puesto actual</span>
          <div class="text-h3 text-weight-bolder text-primary q-mt-sm">
            {{ datos.posicion ? `#${datos.posicion}` : '—' }}
          </div>
          <p>Tu lugar en la clasificación.</p>
        </article>
      </div>
      <div class="grid-cards">
        <article class="card">
          <div class="course-icon">📚</div>
          <h3>Explorar cursos</h3>
          <p>Elegí QBasic o JavaScript y continuá aprendiendo.</p>
          <q-btn color="primary" unelevated label="Ver cursos" to="/cursos" />
        </article>
        <article class="card">
          <div class="course-icon">🏆</div>
          <h3>Clasificación</h3>
          <p>Consultá tu posición y compará tus puntos.</p>
          <q-btn color="primary" unelevated label="Ver clasificación" to="/clasificacion" />
        </article>
        <article class="card">
          <div class="course-icon">👤</div>
          <h3>Mi perfil</h3>
          <p>Actualizá tu nombre y tu avatar.</p>
          <q-btn color="primary" unelevated label="Editar perfil" to="/perfil" />
        </article>
      </div>
      <section class="q-mt-xl">
        <h2 class="page-title text-h5">Niveles desbloqueados</h2>
        <div v-if="!datos.niveles_desbloqueados?.length" class="empty">
          Todavía no hay niveles desbloqueados.
        </div>
        <div v-else class="grid-cards">
          <article v-for="nivel in datos.niveles_desbloqueados" :key="nivel.id" class="card">
            <strong>{{ nivel.curso }} · {{ nivel.nombre }}</strong>
            <p>{{ nivel.puntos_requeridos }} puntos necesarios</p>
          </article>
        </div>
      </section>
    </template>
  </main>
</template>
<script setup>
import { ref, onMounted } from 'vue'
import { supabase } from '@/services/supabase.js'
import { obtenerPerfilPublico } from '@/services/duocod.js'
const datos = ref({}),
  nombre = ref(''),
  cargando = ref(true),
  error = ref('')
onMounted(async () => {
  try {
    const {
      data: { user },
    } = await supabase.auth.getUser()
    const { data: perfil } = await supabase
      .from('perfiles')
      .select('nombre_usuario')
      .eq('id', user.id)
      .single()
    nombre.value = perfil?.nombre_usuario || 'estudiante'
    datos.value = await obtenerPerfilPublico(user.id)
  } catch (e) {
    error.value = e.message
  } finally {
    cargando.value = false
  }
})
</script>
