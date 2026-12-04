import { getSupabase } from './supabase.js'

function requireData (data, error, message) {
  if (error) throw new Error(message, { cause: error })
  return data
}

export async function checkAdminAccess () {
  const { data, error } = await getSupabase().rpc('is_codepath_admin')
  if (error) return false
  return data === true
}

export async function getAdminSnapshot () {
  const client = getSupabase()
  const requests = await Promise.all([
    client.from('courses').select('*').order('position'),
    client.from('units').select('*').order('course_id').order('position'),
    client.from('lessons').select('*').order('unit_id').order('position'),
    client.from('questions').select('*').order('position'),
    client.from('answer_options').select('*').order('question_id').order('position'),
    client.rpc('admin_get_practice_solutions'),
    client.from('expo_events').select('*').order('starts_at', { ascending: false }),
    client.from('expo_challenges').select('*').order('event_id').order('version'),
    client.rpc('admin_list_members')
  ])
  const names = ['courses', 'units', 'lessons', 'questions', 'options', 'solutions', 'events', 'challenges', 'admins']
  return Object.fromEntries(requests.map((response, index) => [names[index], requireData(response.data || [], response.error, `No se pudo consultar ${names[index]}.`)]))
}

const TABLE_BY_ENTITY = {
  course: 'courses', unit: 'units', lesson: 'lessons', question: 'questions', option: 'answer_options'
}

export async function saveContentEntity (entity, payload) {
  const table = TABLE_BY_ENTITY[entity]
  if (!table) throw new Error('Entidad de contenido inválida.')
  const { data, error } = await getSupabase().from(table).upsert(payload).select().single()
  return requireData(data, error, 'No se pudo guardar el contenido.')
}

export async function unpublishContentEntity (entity, id) {
  if (entity === 'option') throw new Error('Las opciones se despublican a través de su pregunta.')
  const table = TABLE_BY_ENTITY[entity]
  const { data, error } = await getSupabase().from(table).update({ publication_status: 'draft' }).eq('id', id).select().single()
  return requireData(data, error, 'No se pudo despublicar el contenido.')
}

export async function deleteContentEntity (entity, id) {
  const { error } = await getSupabase().rpc('admin_delete_content', { p_entity: entity, p_id: id })
  if (error) throw new Error(error.message || 'No se pudo eliminar el contenido.', { cause: error })
}

export async function setPracticeSolution (questionId, optionId, explanation) {
  const { error } = await getSupabase().rpc('admin_set_practice_solution', {
    p_question_id: questionId, p_option_id: optionId, p_explanation: explanation
  })
  if (error) throw new Error(error.message || 'No se pudo guardar la solución.', { cause: error })
}

export async function saveExpoEvent (payload) {
  const { data, error } = await getSupabase().from('expo_events').upsert(payload).select().single()
  return requireData(data, error, 'No se pudo guardar el evento.')
}

export async function saveExpoChallenge (payload) {
  const { data, error } = await getSupabase().from('expo_challenges').upsert(payload).select().single()
  return requireData(data, error, 'No se pudo guardar el desafío.')
}

export async function getExpoBank (challengeId) {
  const { data, error } = await getSupabase().rpc('admin_get_expo_bank', { p_challenge_id: challengeId })
  return requireData(data || [], error, 'No se pudo consultar el banco del desafío.')
}

export async function saveExpoQuestion ({ challengeId, id, prompt, position, options, correctOptionId }) {
  const { error } = await getSupabase().rpc('admin_upsert_expo_question', {
    p_challenge_id: challengeId,
    p_question_id: id,
    p_prompt: prompt,
    p_position: Number(position),
    p_options: options,
    p_correct_option_id: correctOptionId
  })
  if (error) throw new Error(error.message || 'No se pudo guardar la pregunta competitiva.', { cause: error })
}

export async function deleteExpoQuestion (questionId) {
  const { error } = await getSupabase().rpc('admin_delete_expo_question', { p_question_id: questionId })
  if (error) throw new Error(error.message || 'No se pudo eliminar la pregunta competitiva.', { cause: error })
}

export async function setAdminMember (userId, enabled) {
  const { error } = await getSupabase().rpc('admin_set_member', { p_user_id: userId, p_enabled: enabled })
  if (error) throw new Error(error.message || 'No se pudo modificar el permiso.', { cause: error })
}


export async function archiveContentEntity (entity, id) {
  if (entity === 'option') throw new Error('Las opciones se archivan a través de su pregunta.')
  const table = TABLE_BY_ENTITY[entity]
  if (!table) throw new Error('Entidad de contenido inválida.')
  const { data, error } = await getSupabase().from(table).update({ publication_status: 'archived' }).eq('id', id).select().single()
  return requireData(data, error, 'No se pudo archivar el contenido.')
}

export async function setEventParticipation (eventId, status) {
  const { data, error } = await getSupabase().rpc('admin_set_event_participation', { p_event_id: eventId, p_status: status })
  return requireData(data, error, 'No se pudo cambiar el estado del evento.')
}

export async function setChallengeParticipation (challengeId, enabled) {
  const { data, error } = await getSupabase().rpc('admin_set_challenge_participation', { p_challenge_id: challengeId, p_enabled: enabled })
  return requireData(data, error, 'No se pudo cambiar la participación del desafío.')
}

export async function cloneExpoChallenge (sourceChallengeId, newChallengeId) {
  const { data, error } = await getSupabase().rpc('admin_clone_expo_challenge', {
    p_source_challenge_id: sourceChallengeId, p_new_challenge_id: newChallengeId
  })
  return requireData(data, error, 'No se pudo crear la nueva versión del desafío.')
}
