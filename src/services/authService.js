import { createTransientSupabase, getAuthRedirectUrl, getSupabase } from './supabase.js'
import { normalizeAlias, validateAlias } from '../domain/auth.js'

export async function getCurrentSession () {
  const { data, error } = await getSupabase().auth.getSession()
  if (error) throw error
  return data.session
}

export function onAuthChange (callback) {
  return getSupabase().auth.onAuthStateChange(callback)
}

export async function startAnonymousSession (alias) {
  const safeAlias = validateAlias(alias)
  const { data, error } = await getSupabase().auth.signInAnonymously({
    options: { data: { alias: safeAlias } }
  })
  if (error) throw error
  return data
}

export async function signUpWithPassword ({ alias, email, password }) {
  const safeAlias = validateAlias(alias)
  const { data, error } = await getSupabase().auth.signUp({
    email: String(email ?? '').trim(),
    password,
    options: {
      data: { alias: safeAlias },
      emailRedirectTo: getAuthRedirectUrl('callback')
    }
  })
  if (error) throw error
  return data
}

export async function signInWithPassword ({ email, password }) {
  const { data, error } = await getSupabase().auth.signInWithPassword({
    email: String(email ?? '').trim(),
    password
  })
  if (error) throw error
  return data
}

// El invitado mantiene su UUID. Primero se vincula el correo y, después de
// verificarlo, se configura la contraseña desde la pantalla de conversión.
export async function beginAnonymousConversion (email) {
  const { data, error } = await getSupabase().auth.updateUser({
    email: String(email ?? '').trim()
  }, {
    emailRedirectTo: getAuthRedirectUrl('callback')
  })
  if (error) throw error
  return data
}

export async function finishAnonymousConversion (password) {
  const { data, error } = await getSupabase().auth.updateUser({ password })
  if (error) throw error
  return data
}

// Valida la cuenta existente con un cliente efímero. Si falla, la sesión de
// invitado sigue intacta. Si funciona, recién entonces se reemplaza la sesión.
export async function switchAnonymousToExistingAccount ({ email, password }) {
  const probe = createTransientSupabase()
  const { data, error } = await probe.auth.signInWithPassword({
    email: String(email ?? '').trim(),
    password
  })
  if (error) throw error
  if (!data.session) throw new Error('No se pudo iniciar la sesión existente.')
  const { data: switched, error: switchError } = await getSupabase().auth.setSession({
    access_token: data.session.access_token,
    refresh_token: data.session.refresh_token
  })
  await probe.auth.signOut({ scope: 'local' }).catch(() => {})
  if (switchError) throw switchError
  return switched
}

export async function requestPasswordReset (email) {
  const { data, error } = await getSupabase().auth.resetPasswordForEmail(
    String(email ?? '').trim(),
    { redirectTo: getAuthRedirectUrl('reset') }
  )
  if (error) throw error
  return data
}

export async function updatePassword (password) {
  const { data, error } = await getSupabase().auth.updateUser({ password })
  if (error) throw error
  return data
}

export async function signOutCurrentSession () {
  const { error } = await getSupabase().auth.signOut({ scope: 'local' })
  if (error) throw error
}

export async function completeAuthRedirect (url) {
  const parsed = new URL(url)
  const query = parsed.searchParams
  const fragment = new URLSearchParams(parsed.hash.replace(/^#/, ''))
  const errorDescription = query.get('error_description') || fragment.get('error_description')
  if (errorDescription) throw new Error(errorDescription)

  const code = query.get('code') || fragment.get('code')
  if (code) {
    const { data, error } = await getSupabase().auth.exchangeCodeForSession(code)
    if (error) throw error
    return data.session
  }

  const accessToken = fragment.get('access_token') || query.get('access_token')
  const refreshToken = fragment.get('refresh_token') || query.get('refresh_token')
  if (accessToken && refreshToken) {
    const { data, error } = await getSupabase().auth.setSession({
      access_token: accessToken,
      refresh_token: refreshToken
    })
    if (error) throw error
    return data.session
  }
  return null
}
