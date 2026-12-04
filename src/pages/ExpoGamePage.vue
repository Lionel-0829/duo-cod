<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { answerExpoQuestion, finishExpoGame, getExpoGameState, startExpoGame } from '../services/expoRepository.js'
import { formatCountdown, formatDuration, gameLabel } from '../domain/expo.js'

const props = defineProps({ challengeId: { type: String, required: true }, gameId: { type: String, required: true } })
const router = useRouter()
const resolvedGameId = ref(props.gameId)
const loading = ref(true)
const error = ref('')
const state = ref(null)
const selected = ref(null)
const sending = ref(false)
const saveState = ref('idle')
const saveMessage = ref('')
const remaining = ref(0)
const abandoning = ref(false)
let timer = null

const game = computed(() => state.value?.game || null)
const challenge = computed(() => state.value?.challenge || null)
const questions = computed(() => state.value?.questions || [])
const answers = computed(() => state.value?.answers || [])
const answeredMap = computed(() => Object.fromEntries(answers.value.map(answer => [answer.question_id, answer.selected_option_id])))
const currentIndex = computed(() => {
  const missing = questions.value.findIndex(question => !answeredMap.value[question.id])
  return missing === -1 ? Math.max(0, questions.value.length - 1) : missing
})
const current = computed(() => questions.value[currentIndex.value] || null)
const isActive = computed(() => game.value?.status === 'active')
const isFinished = computed(() => Boolean(game.value && game.value.status !== 'active'))
const answeredCount = computed(() => answers.value.length)
const canSubmit = computed(() => isActive.value && current.value && selected.value && !answeredMap.value[current.value.id] && !sending.value)
const resultTitle = computed(() => game.value?.status === 'completed' ? 'Partida finalizada' : game.value?.status === 'expired' ? 'Tiempo terminado' : 'Partida incompleta')

function clearTimer () { if (timer) clearInterval(timer); timer = null }
function startTimer () {
  clearTimer()
  if (!isActive.value) return
  timer = setInterval(async () => {
    remaining.value = Math.max(0, remaining.value - 1)
    if (remaining.value === 0) {
      clearTimer()
      await refreshState()
    }
  }, 1000)
}

async function refreshState () {
  try {
    const next = await getExpoGameState(resolvedGameId.value)
    state.value = next
    remaining.value = next.remaining_seconds || 0
    const existing = current.value ? answeredMap.value[current.value.id] : null
    selected.value = existing || null
    startTimer()
  } catch (e) {
    error.value = e?.message || 'No se pudo actualizar la partida.'
  }
}

async function load () {
  loading.value = true
  error.value = ''
  try {
    const started = await startExpoGame(props.gameId, props.challengeId)
    resolvedGameId.value = started.id
    if (started.id !== props.gameId) {
      await router.replace({ name: 'expo-game', params: { challengeId: props.challengeId, gameId: started.id } })
    }
    await refreshState()
  } catch (e) {
    error.value = e?.message || 'No se pudo abrir la partida.'
  } finally {
    loading.value = false
  }
}

async function submitAnswer () {
  if (!canSubmit.value) return
  sending.value = true
  saveState.value = 'pending'
  saveMessage.value = 'Confirmando respuesta con el servidor...'
  try {
    const response = await answerExpoQuestion(resolvedGameId.value, current.value.id, selected.value)
    if (!response?.saved) {
      saveState.value = 'error'
      saveMessage.value = response?.status === 'expired' ? 'El servidor indicó que la partida ya venció.' : 'La respuesta no fue confirmada.'
      await refreshState()
      return
    }
    saveState.value = 'synced'
    saveMessage.value = response.repeated ? 'La respuesta ya estaba confirmada. No se volvió a sumar.' : 'Respuesta confirmada por el servidor.'
    await refreshState()
    if (answers.value.length === questions.value.length && isActive.value) await closeCompletedGame()
  } catch (e) {
    saveState.value = 'error'
    saveMessage.value = 'No se confirmó la respuesta. Podés reintentar la misma opción cuando vuelva la conexión.'
  } finally {
    sending.value = false
  }
}

async function closeCompletedGame () {
  saveState.value = 'pending'
  saveMessage.value = 'Calculando resultado oficial...'
  try {
    await finishExpoGame(resolvedGameId.value, false)
    await refreshState()
    saveState.value = 'synced'
    saveMessage.value = 'Resultado confirmado por el servidor.'
  } catch {
    saveState.value = 'error'
    saveMessage.value = 'El resultado todavía no fue confirmado. Reintentá cuando tengas conexión.'
  }
}

async function abandon () {
  abandoning.value = true
  saveState.value = 'pending'
  saveMessage.value = 'Cerrando la partida...'
  try {
    await finishExpoGame(resolvedGameId.value, true)
    await refreshState()
    saveState.value = 'synced'
    saveMessage.value = 'La partida quedó registrada como incompleta y no participa del ranking.'
  } catch {
    saveState.value = 'error'
    saveMessage.value = 'No pudimos confirmar el cierre. Si salís ahora, la partida seguirá activa hasta que el servidor la venza.'
  } finally { abandoning.value = false }
}

function backToExpo () { router.push('/expo') }

onMounted(load)
onBeforeUnmount(clearTimer)
</script>

<template>
  <q-page tabindex="-1" class="page-bg expo-game-page">
    <section class="container expo-game-container">
      <div class="expo-game-header">
        <div><span class="eyebrow section-kicker">{{ challenge?.event_title || 'EXPO' }}</span><h1>{{ challenge?.title || 'Desafío' }}</h1></div>
        <div class="expo-timer" :class="{ 'expo-timer--warning': remaining <= 60 && isActive }"><q-icon name="timer" /><strong>{{ formatCountdown(remaining) }}</strong><span>tiempo indicado desde el servidor</span></div>
      </div>

      <q-banner v-if="error" rounded class="auth-warning" role="alert">{{ error }} <template #action><q-btn flat no-caps color="primary" label="Reintentar" @click="load" /><q-btn flat no-caps label="Volver" @click="backToExpo" /></template></q-banner>
      <div v-if="loading" class="content-state"><q-spinner color="primary" size="42px" /><p>Preparando partida...</p></div>

      <template v-else-if="game && challenge">
        <div class="expo-game-meta"><span>Intento {{ game.attempt_number }} de {{ challenge.max_attempts }}</span><span>{{ challenge.points_per_correct }} pts por acierto</span><span>{{ answeredCount }}/{{ game.question_count }} respondidas</span></div>

        <q-card v-if="isFinished" flat bordered class="expo-result-card">
          <q-icon :name="game.valid_for_ranking ? 'emoji_events' : 'info_outline'" size="46px" color="primary" />
          <h2>{{ resultTitle }}</h2>
          <p class="expo-final-score">{{ game.score_points }} <span>puntos</span></p>
          <div class="expo-result-grid">
            <div><strong>{{ game.correct_count }}</strong><span>Aciertos</span></div>
            <div><strong>{{ game.incorrect_count }}</strong><span>Errores</span></div>
            <div><strong>{{ game.unanswered_count }}</strong><span>Sin responder</span></div>
            <div><strong>{{ formatDuration(game.duration_ms) }}</strong><span>Tiempo servidor</span></div>
          </div>
          <q-banner rounded :class="game.valid_for_ranking ? 'expo-valid-banner' : 'auth-warning'">
            {{ game.valid_for_ranking ? 'Este intento es válido para el ranking. Si repetís, solo contará tu mejor intento válido.' : 'Esta partida se conserva en tu historial, pero no entra al ranking.' }}
          </q-banner>
          <p class="session-note">Estado: {{ gameLabel(game.status) }}. Las soluciones del desafío no se muestran durante la competencia.</p>
          <div class="practice-buttons"><q-btn unelevated no-caps color="primary" label="Ver ranking y mis intentos" @click="backToExpo" /></div>
        </q-card>

        <template v-else-if="current">
          <q-linear-progress :value="answeredCount / game.question_count" color="primary" track-color="grey-3" rounded size="8px" :aria-label="answeredCount + ' de ' + game.question_count + ' preguntas confirmadas'" />
          <q-card flat bordered class="expo-question-card">
            <div class="expo-question-number"><span>Pregunta {{ currentIndex + 1 }} de {{ questions.length }}</span><strong>{{ current.points }} pts</strong></div>
            <h2>{{ current.prompt }}</h2>
            <q-option-group v-model="selected" :options="current.options.map(option => ({ label: option.label, value: option.id }))" type="radio" color="primary" :disable="sending || Boolean(answeredMap[current.id])" class="answer-options expo-answer-options" />
            <div class="expo-question-actions">
              <p class="session-note">La app envía únicamente los identificadores de partida, pregunta y opción. El puntaje se calcula en Supabase.</p>
              <q-btn unelevated no-caps color="primary" label="Confirmar respuesta" :disable="!canSubmit" :loading="sending" @click="submitAnswer" />
            </div>
          </q-card>

          <q-banner v-if="saveMessage" rounded class="expo-save-banner" :class="'expo-save-banner--' + saveState" role="status">
            <q-icon :name="saveState === 'synced' ? 'cloud_done' : saveState === 'error' ? 'cloud_off' : 'sync'" /> {{ saveMessage }}
          </q-banner>

          <div class="expo-leave-row">
            <p>Si cerrás la app, la partida puede reanudarse mientras siga vigente. El tiempo continúa en el servidor. Hay {{ challenge.reconnect_grace_seconds }} segundos de gracia para volver y consultar el cierre, pero la gracia <strong>no extiende el tiempo para responder</strong>.</p>
            <q-btn outline no-caps color="negative" label="Finalizar como incompleta" :loading="abandoning" @click="abandon" />
          </div>
        </template>
      </template>
    </section>
  </q-page>
</template>
