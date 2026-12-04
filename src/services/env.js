// Environment variables re-export
// This file re-exports VITE_ prefixed environment variables
// This file makes VITE_ variables available via import.meta.env
// VITE_ variables are automatically available in Vite via .env files

const VITE_SUPABASE_URL = import.meta.env.VITE_SUPABASE_URL
const VITE_SUPABASE_PUBLISHABLE_KEY = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY

export { VITE_SUPABASE_URL as supabaseUrl, VITE_SUPABASE_PUBLISHABLE_KEY as supabaseKey }
