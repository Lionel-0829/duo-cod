
import { supabase } from '../services/supabase.js'

export default function ({ app }) {
  app.provide('supabase', supabase)
}
