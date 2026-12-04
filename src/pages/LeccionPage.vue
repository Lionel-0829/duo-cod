<template>
  <main class="page page-narrow">
    <router-link to="/cursos" class="text-primary">← Volver a los cursos</router-link>
    <div v-if="cargando" class="empty q-mt-lg">Cargando lección...</div>
    <div v-else-if="error" class="status error q-mt-lg">{{ error }}</div>
    <template v-else>
      <span class="eyebrow">Desafío de programación</span>
      <h1 class="page-title">{{ titulo }}</h1>
      <p class="page-subtitle">{{ descripcion }}</p>
      <div v-if="!usuario" class="status info">
        Podés conocer las preguntas como invitado. Para responder y guardar puntos,
        <router-link to="/login" class="text-weight-bold">iniciá sesión</router-link>.
      </div>
      <div v-if="preguntas.length && !finalizada" class="card">
        <div class="row justify-between items-center q-mb-md">
          <strong>Pregunta {{ indice + 1 }} de {{ preguntas.length }}</strong
          ><span class="text-grey-7"
            >{{ Math.round(((indice + 1) / preguntas.length) * 100) }}%</span
          >
        </div>
        <div class="progress-track q-mb-lg">
          <div
            class="progress-fill"
            :style="{ width: ((indice + 1) / preguntas.length) * 100 + '%' }"
          ></div>
        </div>
        <h2 class="text-h5 text-weight-bold">{{ preguntaActual.enunciado }}</h2>
        <button
          v-for="opcion in preguntaActual.opciones"
          :key="opcion.id"
          class="quiz-option"
          :disabled="!usuario || !!resultado || enviando"
          @click="responder(opcion)"
        >
          {{ opcion.texto }}
        </button>
        <div v-if="resultado" class="quiz-feedback">
          <strong>{{
            resultado.correcto ? '¡Muy bien! Respuesta correcta.' : 'Esta vez no fue.'
          }}</strong>
          <p class="q-mb-sm">
            {{ resultado.explicacion || 'Seguí practicando para afianzar el tema.' }}
          </p>
          <p class="q-mb-md">
            {{
              resultado.puntos_otorgados
                ? `Ganaste ${resultado.puntos_otorgados} puntos.`
                : `Puntos obtenidos: ${resultado.puntos_otorgados || 0}.`
            }}
          </p>
          <q-btn
            unelevated
            color="primary"
            :label="indice + 1 === preguntas.length ? 'Finalizar lección' : 'Siguiente pregunta'"
            @click="continuar"
          />
        </div>
      </div>
      <div v-else-if="finalizada" class="card text-center">
        <div class="course-icon q-mx-auto">🎉</div>
        <h2>¡Lección completada!</h2>
        <p>Terminaste todas las preguntas de esta lección.</p>
        <div class="text-h4 text-primary text-weight-bold q-my-md">+{{ puntosLeccion }} puntos</div>
        <p>Tu progreso quedó guardado en tu cuenta.</p>
        <q-btn color="primary" unelevated label="Volver a los cursos" to="/cursos" />
      </div>
      <div v-else class="empty">Esta lección todavía no tiene preguntas cargadas.</div>
    </template>
  </main>
</template>
<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import { supabase } from '@/services/supabase.js'
import { obtenerPreguntas, responderPregunta, completarLeccion } from '@/services/duocod.js'
const route = useRoute()
const preguntas = ref([]),
  indice = ref(0),
  titulo = ref('Lección'),
  descripcion = ref(''),
  cargando = ref(true),
  error = ref(''),
  usuario = ref(null),
  resultado = ref(null),
  enviando = ref(false),
  finalizada = ref(false),
  puntosLeccion = ref(0)
const preguntaActual = computed(
  () => preguntas.value[indice.value] || { enunciado: '', opciones: [] },
)
onMounted(async () => {
  try {
    const {
      data: { user },
    } = await supabase.auth.getUser()
    usuario.value = user
    const { data, error: e } = await supabase
      .from('lecciones')
      .select('id,titulo,descripcion')
      .eq('id', route.params.id)
      .single()
    if (e) throw e
    titulo.value = data.titulo
    descripcion.value = data.descripcion || ''
    preguntas.value = await obtenerPreguntas(data.id)
  } catch (e) {
    error.value = e.message
  } finally {
    cargando.value = false
  }
})
async function responder(opcion) {
  if (!usuario.value || resultado.value || enviando.value) return
  enviando.value = true
  try {
    resultado.value = await responderPregunta(preguntaActual.value.id, opcion.id)
  } catch (e) {
    error.value = e.message
  } finally {
    enviando.value = false
  }
}
async function continuar() {
  resultado.value = null
  if (indice.value + 1 < preguntas.value.length) {
    indice.value++
    return
  }
  try {
    const data = await completarLeccion(route.params.id)
    puntosLeccion.value = Number(data?.puntos_leccion || 0)
    finalizada.value = true
  } catch (e) {
    error.value = e.message
  }
}
</script>
