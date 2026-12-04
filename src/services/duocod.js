import { supabase } from './supabase.js'

export async function obtenerPerfil(usuarioId) {
  const { data, error } = await supabase
    .from('perfiles')
    .select('id, nombre_usuario, avatar_url, rol, creado_en')
    .eq('id', usuarioId)
    .maybeSingle()
  if (error) throw error
  return data
}

export async function obtenerCursos() {
  const { data, error } = await supabase
    .from('cursos')
    .select('id, nombre, descripcion, slug, activo')
    .eq('activo', true)
    .order('nombre')
  if (error) throw error
  return data || []
}

export async function obtenerCurso(slug) {
  const { data, error } = await supabase
    .from('cursos')
    .select('id, nombre, descripcion, slug, activo')
    .eq('slug', slug)
    .eq('activo', true)
    .single()
  if (error) throw error
  return data
}

export async function obtenerNiveles(cursoId) {
  const { data, error } = await supabase
    .from('niveles')
    .select('id, nombre, curso_id, slug, orden, titulo_corto, puntos_requeridos, activo')
    .eq('curso_id', cursoId)
    .eq('activo', true)
    .order('orden')
  if (error) throw error
  return data || []
}

export async function obtenerUnidades(nivelId) {
  const { data, error } = await supabase
    .from('unidades')
    .select('id, curso_id, nivel_id, titulo, descripcion, orden, activo')
    .eq('nivel_id', nivelId)
    .eq('activo', true)
    .order('orden')
  if (error) throw error
  return data || []
}

export async function obtenerLecciones(unidadId) {
  const { data, error } = await supabase
    .from('lecciones')
    .select('id, unidad_id, titulo, descripcion, orden')
    .eq('unidad_id', unidadId)
    .order('orden')
  if (error) throw error
  return data || []
}

export async function obtenerPreguntas(leccionId) {
  const { data, error } = await supabase.rpc('obtener_preguntas_leccion', {
    p_leccion_id: leccionId,
  })
  if (error) throw error
  return Array.isArray(data) ? data : []
}

export async function responderPregunta(preguntaId, opcionId) {
  const { data, error } = await supabase.rpc('responder_pregunta', {
    p_pregunta_id: preguntaId,
    p_opcion_id: opcionId,
  })
  if (error) throw error
  return data
}

export async function completarLeccion(leccionId) {
  const { data, error } = await supabase.rpc('completar_leccion', { p_leccion_id: leccionId })
  if (error) throw error
  return data
}

export async function obtenerPuntos() {
  const { data, error } = await supabase.rpc('obtener_mis_puntos')
  if (error) throw error
  return Number(data || 0)
}

export async function obtenerClasificacion() {
  const { data, error } = await supabase.rpc('obtener_clasificacion')
  if (error) throw error
  return Array.isArray(data) ? data : []
}

export async function obtenerPerfilPublico(usuarioId) {
  const { data, error } = await supabase.rpc('obtener_perfil_publico', { p_usuario_id: usuarioId })
  if (error) throw error
  return data || {}
}

export function mensajeError(error) {
  const mensajes = {
    'Invalid login credentials': 'El correo o la contraseña son incorrectos.',
    'Email not confirmed': 'Tenés que confirmar tu correo antes de iniciar sesión.',
    'User already registered': 'Ya existe una cuenta con ese correo.',
  }
  return mensajes[error?.message] || error?.message || 'Ocurrió un error inesperado.'
}
