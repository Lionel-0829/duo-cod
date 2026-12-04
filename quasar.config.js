import { defineConfig } from '#q-app/wrappers'

export default defineConfig(() => ({
  boot: ['auth'],
  css: ['app.scss'],
  extras: ['material-icons', 'roboto-font'],
  build: {
    vueRouterMode: 'hash',
    // Allowlist: no se inyecta accidentalmente el resto de .env en el frontend.
    envFilter: values => {
      const key = process.env.SUPABASE_PUBLISHABLE_KEY || values?.SUPABASE_PUBLISHABLE_KEY || ''
      if (key && !key.startsWith('sb_publishable_')) {
        throw new Error('El frontend solo admite una clave sb_publishable_. No se compilará con una clave secreta o JWT.')
      }
      return {
        SUPABASE_URL: process.env.SUPABASE_URL || values?.SUPABASE_URL || '',
        SUPABASE_PUBLISHABLE_KEY: key,
        AUTH_REDIRECT_URL: process.env.AUTH_REDIRECT_URL || values?.AUTH_REDIRECT_URL || '',
        AUTH_RESET_REDIRECT_URL: process.env.AUTH_RESET_REDIRECT_URL || values?.AUTH_RESET_REDIRECT_URL || ''
      }
    }
  },
  framework: {
    config: { brand: {
      primary: '#145DA0', secondary: '#B9DCFF', accent: '#2D8FE3',
      dark: '#102A43', positive: '#218739', negative: '#C62828',
      info: '#2D8FE3', warning: '#B9DCFF'
    } },
    plugins: []
  },
  devServer: { open: false }
}))
