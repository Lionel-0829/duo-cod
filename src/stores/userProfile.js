import { computed, readonly, ref } from 'vue'
import { PROFILE_KEY, emptyProfile, restoreProfile, profileStats, addAttemptAnswer, finishAttempt } from '../domain/profile.js'

const storageAvailable = ref(true)
const syncState = ref('local')
const activeUserId = ref(null)
let syncTimer

function readStorage (key) {
  try { return localStorage.getItem(key) } catch { storageAvailable.value = false; return null }
}
function writeStorage (key, value) {
  try { localStorage.setItem(key, value); storageAvailable.value = true } catch { storageAvailable.value = false }
}
function userKey (userId) { return `codepath.profile.v2.${userId}` }

let initial
try { initial = restoreProfile(readStorage(PROFILE_KEY)) } catch { initial = emptyProfile(); storageAvailable.value = false }
const state = ref(initial)
export const userProfile = readonly(state)
export const canSaveProfile = readonly(storageAvailable)
export const profileSyncState = readonly(syncState)
export const boundUserId = readonly(activeUserId)
export const userStats = computed(() => profileStats(state.value.attempts))

function persist () {
  const key = activeUserId.value ? userKey(activeUserId.value) : PROFILE_KEY
  writeStorage(key, JSON.stringify(state.value))
  scheduleRemoteSync()
}

function scheduleRemoteSync () {
  if (!activeUserId.value) return
  syncState.value = 'pending'
  clearTimeout(syncTimer)
  syncTimer = setTimeout(async () => {
    try {
      const { saveOwnProfileSnapshot } = await import('../services/profileRepository.js')
      await saveOwnProfileSnapshot(activeUserId.value, state.value)
      syncState.value = 'synced'
    } catch {
      syncState.value = 'error'
    }
  }, 120)
}

export async function synchronizeProfile () {
  if (!activeUserId.value) return false
  try {
    const { saveOwnProfileSnapshot } = await import('../services/profileRepository.js')
    await saveOwnProfileSnapshot(activeUserId.value, state.value)
    syncState.value = 'synced'
    return true
  } catch {
    syncState.value = 'error'
    return false
  }
}

function remoteDomain (snapshot) {
  if (!snapshot) return emptyProfile()
  return {
    ...emptyProfile(),
    name: snapshot.profile?.alias || 'Aprendiz',
    avatar: snapshot.profile?.avatar || 'code',
    attempts: snapshot.attempts || [],
    passedLessons: snapshot.passedLessons || [],
    completedLessons: snapshot.completedLessons || [],
    lessonScores: snapshot.lessonScores || {}
  }
}

function mergeProfiles (localProfile, remoteProfile) {
  const attempts = new Map(remoteProfile.attempts.map(item => [item.id, item]))
  for (const attempt of localProfile.attempts) if (!attempts.has(attempt.id)) attempts.set(attempt.id, attempt)
  const completedLessons = [...new Set([...remoteProfile.completedLessons, ...localProfile.completedLessons])]
  const lessonScores = { ...remoteProfile.lessonScores }
  for (const [lessonId, score] of Object.entries(localProfile.lessonScores)) {
    lessonScores[lessonId] = Math.max(Number(lessonScores[lessonId] || 0), Number(score))
  }
  const passedLessons = [...new Set([
    ...remoteProfile.passedLessons,
    ...localProfile.passedLessons,
    ...Object.entries(lessonScores).filter(([, score]) => Number(score) >= 100).map(([id]) => id)
  ])]
  return {
    ...emptyProfile(),
    name: remoteProfile.name !== 'Aprendiz' ? remoteProfile.name : localProfile.name,
    avatar: remoteProfile.avatar || localProfile.avatar,
    attempts: [...attempts.values()],
    passedLessons,
    completedLessons,
    lessonScores
  }
}

export async function bindProfileToUser (userId, remoteSnapshot = null, { adoptLegacy = false } = {}) {
  if (!userId) return
  const cachedRaw = readStorage(userKey(userId))
  const cached = cachedRaw ? restoreProfile(cachedRaw) : null
  const legacyRaw = adoptLegacy ? readStorage(PROFILE_KEY) : null
  const legacy = legacyRaw ? restoreProfile(legacyRaw) : emptyProfile()
  const local = cached || (adoptLegacy ? legacy : emptyProfile())
  const remote = remoteDomain(remoteSnapshot)
  activeUserId.value = userId
  state.value = remoteSnapshot ? remote : { ...emptyProfile(), name: local.name, avatar: local.avatar }
  // El alias/ícono del perfil remoto son la fuente de verdad cuando existen.
  if (remoteSnapshot?.profile?.alias) state.value.name = remoteSnapshot.profile.alias
  if (remoteSnapshot?.profile?.avatar) state.value.avatar = remoteSnapshot.profile.avatar
  writeStorage(userKey(userId), JSON.stringify(state.value))
  await synchronizeProfile()
}

export function clearBoundUserProfile () {
  clearTimeout(syncTimer)
  activeUserId.value = null
  state.value = emptyProfile()
  syncState.value = 'local'
}

// Marca como interrumpidos los intentos que quedaron abiertos al recargar.
writeStorage(PROFILE_KEY, JSON.stringify(state.value))

export function updateIdentity (name, avatar) {
  const alias = String(name ?? '').trim()
  state.value.name = /^[A-Za-z0-9_]{3,20}$/.test(alias) ? alias : state.value.name
  if (['code', 'rocket_launch', 'pets', 'psychology'].includes(avatar)) state.value.avatar = avatar
  persist()
}
export function startAttempt ({ courseId, title, total }) {
  const id = crypto.randomUUID()
  state.value.attempts.push({ id, courseId, title, total, status: 'active', answers: [] })
  persist()
  return id
}
export function recordAnswer (id, answer) {
  state.value.attempts = addAttemptAnswer(state.value.attempts, id, answer)
  persist()
}
export function endAttempt (id, abandon = false) {
  state.value.attempts = finishAttempt(state.value.attempts, id, abandon)
  persist()
}
export function saveLessonProgress (ids, completedIds, scores) {
  state.value.passedLessons = [...ids]
  state.value.completedLessons = [...completedIds]
  state.value.lessonScores = { ...scores }
  persist()
}

export function applyVerifiedAttempt (attempt, answer = null) {
  const idx = state.value.attempts.findIndex(a => a.id === attempt.id)
  if (idx < 0) state.value.attempts.push({
    id: attempt.id, courseId: attempt.course_id, lessonId: attempt.lesson_id,
    title: attempt.title, total: attempt.total, status: attempt.status,
    score: Number(attempt.score), verified: true, answers: []
  })
  else {
    const previous = state.value.attempts[idx]
    state.value.attempts[idx] = { ...previous, status: attempt.status, score: Number(attempt.score), verified: true }
  }
  if (answer) {
    const current = state.value.attempts.find(a => a.id === attempt.id)
    if (!current.answers.some(a => a.activityId === answer.activityId)) {
      current.answers.push({ activityId: answer.activityId, isCorrect: answer.isCorrect, answerId: answer.answerId })
    }
  }
  if (attempt.status === 'completed' && attempt.lesson_id) {
    state.value.completedLessons = [...new Set([...state.value.completedLessons, attempt.lesson_id])]
    state.value.lessonScores[attempt.lesson_id] = Math.max(
      Number(state.value.lessonScores[attempt.lesson_id] || 0), Number(attempt.score))
    if (Number(attempt.score) === 100) {
      state.value.passedLessons = [...new Set([...state.value.passedLessons, attempt.lesson_id])]
    }
  }
  const key = activeUserId.value ? userKey(activeUserId.value) : PROFILE_KEY
  writeStorage(key, JSON.stringify(state.value))
  syncState.value = 'synced'
}
export function setAttemptSyncStatus (value) { syncState.value = value }
