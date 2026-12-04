
import { createClient } from '@supabase/supabase-js'

const url = import.meta.env.VITE_SUPABASE_URL
const key = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY

if (!url || !key) {
  throw new Error('Falta configurar Supabase en el archivo .env.')
}

if (!key.startsWith('sb_publishable_')) {
  throw new Error('La clave de Supabase no es válida.')
}

const commonOptions = (persistSession) => ({
  db: { schema: 'public' },
  auth: {
    persistSession,
    autoRefreshToken: persistSession,
    detectSessionInUrl: persistSession,
    flowType: 'pkce'
  }
})

export const supabase = createClient(
  url,
  key,
  commonOptions(true)
)

export function getSupabase () {
  return supabase
}

export function createTransientSupabase () {
  return createClient(url, key, commonOptions(false))
}

export function getAuthRedirectUrl (kind = 'callback') {
  const route = kind === 'reset'
    ? 'auth/restablecer'
    : 'auth/callback'

  return `${window.location.origin}/#/${route}`
}
