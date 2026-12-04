import { computed, readonly, ref } from 'vue'
import { formatPublicHandle } from '../domain/auth.js'
import {
  beginAnonymousConversion,
  finishAnonymousConversion,
  getCurrentSession,
  onAuthChange,
  requestPasswordReset,
  signInWithPassword,
  signOutCurrentSession,
  signUpWithPassword,
  startAnonymousSession,
  switchAnonymousToExistingAccount,
  updatePassword as updateAuthPassword
} from '../services/authService.js'
import { getOwnProfileSnapshot } from '../services/profileRepository.js'
import { checkAdminAccess } from '../services/adminRepository.js'
import { bindProfileToUser, clearBoundUserProfile } from './userProfile.js'

const sessionState = ref(null)
const profileState = ref(null)
const initializedState = ref(false)
const loadingState = ref(false)
const errorState = ref('')
const adminState = ref(false)
let subscription
let pendingAdoptLegacy = false

export const authSession = readonly(sessionState)
export const authProfile = readonly(profileState)
export const authInitialized = readonly(initializedState)
export const authLoading = readonly(loadingState)
export const authError = readonly(errorState)
export const isAdminUser = readonly(adminState)
export const authUser = computed(() => sessionState.value?.user || null)
export const isAuthenticated = computed(() => Boolean(authUser.value))
export const isAnonymousUser = computed(() => Boolean(authUser.value?.is_anonymous))
export const accountEmail = computed(() => authUser.value?.email || '')
export const publicHandle = computed(() => {
  const alias = profileState.value?.alias || authUser.value?.user_metadata?.alias || 'Aprendiz'
  const code = profileState.value?.public_code
  return formatPublicHandle(alias, code)
})

async function hydrate (session, adoptLegacy = false) {
  sessionState.value = session
  if (!session?.user) {
    profileState.value = null
    adminState.value = false
    clearBoundUserProfile()
    return
  }
  let snapshot = null
  try {
    snapshot = await getOwnProfileSnapshot(session.user.id)
  } catch {
    // La sesión sigue siendo válida aunque la sincronización esté temporalmente sin red.
  }
  profileState.value = snapshot?.profile || {
    user_id: session.user.id,
    alias: session.user.user_metadata?.alias || 'Aprendiz',
    public_code: null,
    avatar: 'code'
  }
  try { adminState.value = await checkAdminAccess() } catch { adminState.value = false }
  await bindProfileToUser(session.user.id, snapshot, { adoptLegacy })
}

export async function initializeAuth () {
  if (initializedState.value) return sessionState.value
  loadingState.value = true
  errorState.value = ''
  try {
    const session = await getCurrentSession()
    await hydrate(session)
    if (!subscription) {
      const { data } = onAuthChange((event, nextSession) => {
        const adopt = pendingAdoptLegacy && event === 'SIGNED_IN'
        if (adopt) pendingAdoptLegacy = false
        // No hacemos llamadas async a Supabase dentro del callback: supabase-js
        // puede bloquearse si se reingresa al mismo cliente desde onAuthStateChange.
        setTimeout(() => { hydrate(nextSession, adopt).catch(() => {}) }, 0)
      })
      subscription = data.subscription
    }
  } catch (error) {
    errorState.value = error?.message || 'No se pudo restaurar la sesión.'
  } finally {
    initializedState.value = true
    loadingState.value = false
  }
  return sessionState.value
}

async function run (action, { adoptLegacy = false } = {}) {
  loadingState.value = true
  errorState.value = ''
  if (adoptLegacy) pendingAdoptLegacy = true
  try {
    const result = await action()
    if (result?.session) await hydrate(result.session, adoptLegacy)
    else if (adoptLegacy) pendingAdoptLegacy = false
    return result
  } catch (error) {
    if (adoptLegacy) pendingAdoptLegacy = false
    errorState.value = error?.message || 'No se pudo completar la operación.'
    throw error
  } finally {
    loadingState.value = false
  }
}

export const enterAsGuest = alias => run(() => startAnonymousSession(alias), { adoptLegacy: true })
export const registerAccount = values => run(() => signUpWithPassword(values), { adoptLegacy: true })
export const loginAccount = values => run(() => signInWithPassword(values))
export const convertGuestEmail = email => run(() => beginAnonymousConversion(email))
export const convertGuestPassword = password => run(() => finishAnonymousConversion(password))
export const switchGuestAccount = values => run(() => switchAnonymousToExistingAccount(values))
export const sendPasswordRecovery = email => run(() => requestPasswordReset(email))
export const setRecoveredPassword = password => run(() => updateAuthPassword(password))

export async function logoutAccount () {
  return run(async () => {
    await signOutCurrentSession()
    await hydrate(null)
    return { session: null }
  })
}

export async function refreshOwnProfile () {
  if (!authUser.value) return null
  const snapshot = await getOwnProfileSnapshot(authUser.value.id)
  profileState.value = snapshot.profile
  return snapshot.profile
}
