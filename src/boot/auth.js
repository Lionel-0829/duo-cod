import { defineBoot } from '#q-app/wrappers'
import { completeAuthRedirect } from '../services/authService.js'
import { getSupabase } from '../services/supabase.js'
import { initializeAuth } from '../stores/auth.js'

export default defineBoot(async ({ router }) => {
  await initializeAuth()

  // Integración opcional para el futuro APK Capacitor. No agrega una cuenta
  // compartida ni requiere claves privadas. Si el plugin App no existe (SPA),
  // simplemente no se registra ningún listener móvil.
  const appPlugin = globalThis?.Capacitor?.Plugins?.App
  if (!appPlugin?.addListener) return

  appPlugin.addListener('appUrlOpen', ({ url }) => {
    setTimeout(async () => {
      try {
        await completeAuthRedirect(url)
        const parsed = new URL(url)
        if (parsed.pathname.includes('reset') || parsed.host === 'reset') {
          await router.replace('/auth/restablecer')
        } else {
          await router.replace('/auth/callback')
        }
      } catch {
        await router.replace({ name: 'access', query: { authError: 'callback' } })
      }
    }, 0)
  })

  appPlugin.addListener('appStateChange', ({ isActive }) => {
    const auth = getSupabase().auth
    if (isActive) auth.startAutoRefresh()
    else auth.stopAutoRefresh()
  })
})
