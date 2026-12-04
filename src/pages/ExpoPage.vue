<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import { isAuthenticated, publicHandle } from '../stores/auth.js'
import { EXPO_CHALLENGE_ID, bestValidGame, canUseAttempt, createGameId, formatDuration, gameLabel } from '../domain/expo.js'
import { getExpoRanking, getMyExpoGames, getPublishedExpo } from '../services/expoRepository.js'

const router = useRouter()
const loading = ref(true)
const error = ref('')
const events = ref([])
const challenges = ref([])
const games = ref([])
const ranking = ref([])

const challenge = computed(() => challenges.value.find(item => item.id === EXPO_CHALLENGE_ID) || challenges.value[0] || null)
const event = computed(() => events.value.find(item => item.id === challenge.value?.event_id) || events.value[0] || null)
const activeGame = computed(() => games.value.find(game => game.status === 'active') || null)
const bestGame = computed(() => bestValidGame(games.value))
const attemptsLeft = computed(() => challenge.value ? Math.max(0, challenge.value.max_attempts - games.value.length) : 0)
const canStart = computed(() => Boolean(challenge.value && canUseAttempt(games.value, challenge.value.max_attempts)))

async function loadPersonal () {
  games.value = []
  ranking.value = []
  if (!isAuthenticated.value || !challenge.value) return
  const [ownGames, board] = await Promise.all([
    getMyExpoGames(challenge.value.id),
    getExpoRanking(challenge.value.id)
  ])
  games.value = ownGames
  ranking.value = board
}

async function load () {
  loading.value = true
  error.value = ''
  try {
    const data = await getPublishedExpo()
    events.value = data.events
    challenges.value = data.challenges
    await loadPersonal()
  } catch (e) {
    error.value = e?.message || 'No pudimos cargar la Expo.'
  } finally {
    loading.value = false
  }
}

watch(isAuthenticated, () => { loadPersonal().catch(() => {}) })
onMounted(load)

function play () {
  if (!challenge.value) return
  if (!isAuthenticated.value) {
    router.push({ name: 'access', query: { redirect: '/expo' } })
    return
  }
  const gameId = activeGame.value?.id || (canStart.value ? createGameId() : null)
  if (!gameId) return
  router.push({ name: 'expo-game', params: { challengeId: challenge.value.id, gameId } })
}
</script>

<template>
  <q-page tabindex="-1" class="page-bg expo-page">
    <section class="container expo-container">
      <div class="expo-hero">
        <div>
          <span class="eyebrow section-kicker">COMPETENCIA · EXPO</span>
          <h1>{{ event?.title || 'Expo Duo Cod' }}</h1>
          <p class="lead">{{ event?.description || 'Un desafío competitivo separado de las prácticas normales.' }}</p>
          <q-btn v-if="event" outline no-caps color="primary" icon="leaderboard" label="Abrir ranking en vivo"
            :to="{ name: 'expo-ranking', params: { eventId: event.id } }" />
        </div>
        <q-icon name="emoji_events" class="expo-hero-icon" aria-hidden="true" />
      </div>

      <q-banner v-if="error" rounded class="auth-warning" role="alert">{{ error }} <template #action><q-btn flat no-caps color="primary" label="Reintentar" @click="load" /></template></q-banner>
      <div v-if="loading" class="content-state"><q-spinner color="primary" size="42px" /><p>Cargando desafío...</p></div>

      <template v-else-if="challenge">
        <q-card flat bordered class="expo-challenge-card">
          <div class="expo-challenge-copy">
            <div class="expo-challenge-title"><div><span class="eyebrow">DESAFÍO OFICIAL</span><h2>{{ challenge.title }}</h2></div><q-badge color="primary" :label="challenge.difficulty === 'medium' ? 'Dificultad media' : challenge.difficulty" /></div>
            <p>{{ challenge.description }}</p>
            <div class="expo-rules-grid" aria-label="Reglas del desafío">
              <div><q-icon name="quiz" /><strong>{{ challenge.question_count }}</strong><span>preguntas</span></div>
              <div><q-icon name="schedule" /><strong>{{ Math.round(challenge.duration_seconds / 60) }} min</strong><span>por partida</span></div>
              <div><q-icon name="add_circle_outline" /><strong>{{ challenge.points_per_correct }}</strong><span>puntos por acierto</span></div>
              <div><q-icon name="refresh" /><strong>{{ challenge.max_attempts }}</strong><span>intentos máximos</span></div>
            </div>
            <div class="expo-ranking-rule">
              <q-icon name="rule" />
              <p><strong>Ranking:</strong> cuenta únicamente tu mejor intento válido. Si dos participantes empatan en puntos, queda primero quien haya tardado menos según el reloj del servidor; si el tiempo también empata, quien haya finalizado antes.</p>
            </div>
            <p class="session-note"><strong>Partidas incompletas o vencidas:</strong> quedan registradas, pero no participan del ranking. Las respuestas del desafío no se corrigen mediante la práctica normal y no muestran las soluciones durante una partida activa.</p>
          </div>

          <aside class="expo-play-panel">
            <template v-if="isAuthenticated">
              <span class="expo-player">Jugador: <strong>{{ publicHandle }}</strong></span>
              <div v-if="bestGame" class="expo-best"><span>Tu mejor intento</span><strong>{{ bestGame.score_points }} pts</strong><small>{{ formatDuration(bestGame.duration_ms) }}</small></div>
              <p v-else>Todavía no tenés un intento válido en este desafío.</p>
              <p><strong>{{ attemptsLeft }}</strong> intento(s) disponible(s).</p>
              <q-btn v-if="activeGame" unelevated no-caps color="primary" icon-right="play_arrow" label="Reanudar partida" @click="play" />
              <q-btn v-else-if="canStart" unelevated no-caps color="primary" icon-right="arrow_forward" :label="games.length ? 'Usar siguiente intento' : 'Iniciar desafío'" @click="play" />
              <p v-else class="session-note">Ya utilizaste los intentos permitidos. Tu mejor partida válida queda en el ranking.</p>
            </template>
            <template v-else>
              <q-icon name="person_outline" size="34px" color="primary" />
              <h3>Entrá para competir</h3>
              <p>Podés participar con una cuenta registrada o como invitado autenticado. Cada participante recibe una identidad propia.</p>
              <q-btn unelevated no-caps color="primary" label="Ingresar o continuar como invitado" @click="play" />
            </template>
          </aside>
        </q-card>

        <section v-if="isAuthenticated" class="profile-panel expo-history-panel">
          <h2>Tus partidas</h2>
          <p v-if="!games.length">Todavía no jugaste este desafío.</p>
          <div v-else class="expo-games-list">
            <div v-for="game in games" :key="game.id" class="expo-game-row">
              <div><strong>Intento {{ game.attempt_number }}</strong><span>{{ gameLabel(game.status) }}</span></div>
              <div><strong>{{ game.score_points }} pts</strong><span>{{ game.duration_ms === null ? 'Tiempo pendiente' : formatDuration(game.duration_ms) }}</span></div>
              <q-badge :color="game.valid_for_ranking ? 'positive' : 'grey-7'" :label="game.valid_for_ranking ? 'Válido para ranking' : 'No rankea'" />
              <q-btn v-if="game.status === 'active'" flat no-caps color="primary" label="Continuar" :to="{ name: 'expo-game', params: { challengeId: challenge.id, gameId: game.id } }" />
            </div>
          </div>
        </section>

        <section v-if="isAuthenticated" class="profile-panel expo-ranking-panel">
          <div class="expo-section-title"><div><span class="eyebrow">MEJOR INTENTO VÁLIDO</span><h2>Ranking</h2></div><q-icon name="leaderboard" /></div>
          <p v-if="!ranking.length">El ranking todavía no tiene partidas válidas.</p>
          <ol v-else class="expo-ranking-list">
            <li v-for="entry in ranking" :key="entry.position + '-' + entry.display_name">
              <span class="expo-rank-number">{{ entry.position }}</span>
              <strong>{{ entry.display_name }}</strong>
              <span>{{ entry.score_points }} pts</span>
              <span>{{ formatDuration(entry.duration_ms) }}</span>
            </li>
          </ol>
        </section>
      </template>
    </section>
  </q-page>
</template>
