<script setup>
import { computed, nextTick, onBeforeUnmount, onMounted, ref } from 'vue'
import { isAuthenticated, publicHandle } from '../stores/auth.js'
import { getPublicRanking, subscribePublicRanking } from '../services/publicRankingRepository.js'

const props = defineProps({ eventId: { type: String, required: true } })
const loading = ref(true)
const refreshing = ref(false)
const error = ref('')
const event = ref(null)
const ranking = ref([])
const connection = ref('connecting')
const lastUpdated = ref(null)
const changedAliases = ref(new Set())
let stopRealtime
let pollTimer
let highlightTimer

const grouped = computed(() => {
  const groups = new Map()
  for (const row of ranking.value) {
    if (!groups.has(row.challenge_id)) groups.set(row.challenge_id, { id: row.challenge_id, title: row.challenge, rows: [] })
    groups.get(row.challenge_id).rows.push(row)
  }
  return [...groups.values()]
})

const connectionLabel = computed(() => ({
  SUBSCRIBED: 'En vivo', CHANNEL_ERROR: 'Sin conexión', TIMED_OUT: 'Sin conexión', CLOSED: 'Desconectado', connecting: 'Conectando…'
}[connection.value] || 'Conectando…'))

function timeLabel (value) {
  if (!value) return 'Todavía sin actualizar'
  return new Intl.DateTimeFormat('es-AR', { hour: '2-digit', minute: '2-digit', second: '2-digit' }).format(value)
}

async function load ({ manual = false, markChanges = false } = {}) {
  if (manual) refreshing.value = true
  error.value = ''
  try {
    const previous = new Map(ranking.value.map(row => [`${row.challenge_id}:${row.alias}`, `${row.position}:${row.score}`]))
    const data = await getPublicRanking(props.eventId)
    event.value = data.event
    if (markChanges && previous.size) {
      const changed = new Set()
      for (const row of data.ranking) {
        const key = `${row.challenge_id}:${row.alias}`
        if (previous.get(key) !== `${row.position}:${row.score}`) changed.add(row.alias)
      }
      changedAliases.value = changed
      clearTimeout(highlightTimer)
      highlightTimer = setTimeout(() => { changedAliases.value = new Set() }, 9000)
    }
    ranking.value = data.ranking
    lastUpdated.value = new Date()
  } catch (e) {
    error.value = e?.message || 'No pudimos actualizar el ranking.'
  } finally {
    loading.value = false
    refreshing.value = false
  }
}

function connectRealtime () {
  stopRealtime?.()
  connection.value = 'connecting'
  stopRealtime = subscribePublicRanking(props.eventId, {
    onChange: () => load({ markChanges: true }),
    onStatus: status => {
      connection.value = status
      if (status === 'SUBSCRIBED') load({ markChanges: true }).catch(() => {})
    }
  })
}

async function locateMe () {
  await nextTick()
  document.querySelector('.expo-score-row--mine')?.scrollIntoView({ behavior: 'smooth', block: 'center' })
}

onMounted(async () => {
  await load()
  connectRealtime()
  pollTimer = setInterval(() => load({ markChanges: true }).catch(() => {}), 30000)
})

onBeforeUnmount(() => {
  stopRealtime?.()
  clearInterval(pollTimer)
  clearTimeout(highlightTimer)
})
</script>

<template>
  <q-page tabindex="-1" class="scoreboard-page">
    <main class="scoreboard-shell">
      <header class="scoreboard-header">
        <div>
          <span class="scoreboard-kicker">RANKING EN VIVO · DUO COD</span>
          <h1>{{ event?.title || 'Expo Duo Cod' }}</h1>
          <p>{{ event?.description || 'Resultados oficiales de los desafíos.' }}</p>
        </div>
        <div class="scoreboard-status" :class="{ 'scoreboard-status--offline': connection !== 'SUBSCRIBED' }">
          <q-icon :name="connection === 'SUBSCRIBED' ? 'wifi' : 'wifi_off'" />
          <div><strong>{{ connectionLabel }}</strong><span>Última actualización: {{ timeLabel(lastUpdated) }}</span></div>
        </div>
      </header>

      <q-banner v-if="error" rounded class="scoreboard-alert" role="alert">
        {{ error }} La pantalla conserva el último ranking confirmado.
        <template #action><q-btn flat no-caps label="Actualizar ahora" :loading="refreshing" @click="load({ manual: true })" /></template>
      </q-banner>

      <div class="scoreboard-toolbar">
        <q-btn outline no-caps icon="refresh" label="Actualizar" :loading="refreshing" @click="load({ manual: true, markChanges: true })" />
        <q-btn v-if="isAuthenticated" outline no-caps icon="my_location" :label="`Buscar ${publicHandle}`" @click="locateMe" />
        <span>Refresco automático de respaldo cada 30 segundos.</span>
      </div>

      <div v-if="loading" class="scoreboard-loading"><q-spinner size="56px" color="primary" /><p>Cargando clasificación oficial…</p></div>

      <template v-else>
        <section v-for="group in grouped" :key="group.id" class="scoreboard-challenge">
          <div class="scoreboard-section-title"><span>DESAFÍO</span><h2>{{ group.title }}</h2></div>

          <div v-if="group.rows.length" class="scoreboard-podium" aria-label="Primeros tres puestos">
            <article v-for="row in group.rows.slice(0, 3)" :key="row.alias" :class="['scoreboard-podium-card', `scoreboard-podium-card--${row.position}`]">
              <span class="scoreboard-position">#{{ row.position }}</span>
              <strong>{{ row.alias }}</strong>
              <span>{{ row.score }} pts</span>
            </article>
          </div>

          <div v-if="!group.rows.length" class="scoreboard-empty">Todavía no hay partidas válidas.</div>
          <ol v-else class="scoreboard-list">
            <li v-for="row in group.rows" :key="`${group.id}-${row.alias}`"
              :class="['expo-score-row', { 'expo-score-row--changed': changedAliases.has(row.alias), 'expo-score-row--mine': isAuthenticated && row.alias === publicHandle }]">
              <span class="scoreboard-rank">{{ row.position }}</span>
              <strong>{{ row.alias }}</strong>
              <span class="scoreboard-points">{{ row.score }} pts</span>
              <span v-if="isAuthenticated && row.alias === publicHandle" class="scoreboard-you">Tu resultado</span>
            </li>
          </ol>
        </section>

        <section v-if="!grouped.length" class="scoreboard-empty scoreboard-empty--large">
          <q-icon name="leaderboard" />
          <h2>El ranking todavía está vacío</h2>
          <p>Los resultados aparecerán después de la primera partida válida.</p>
        </section>
      </template>

      <footer class="scoreboard-footer">
        <span>Solo se muestran alias públicos, puntaje, posición y desafío.</span>
        <span>Evento: {{ props.eventId }}</span>
      </footer>
    </main>
  </q-page>
</template>
