import { getSupabase } from './supabase.js'

async function rpc (name, args) {
  const { data, error } = await getSupabase().rpc(name, args)
  if (error) throw new Error(error.message || 'No se pudo guardar el intento.', { cause: error })
  return Array.isArray(data) ? data[0] : data
}

export function createVerifiedAttempt ({ id, courseId, lessonId = null }) {
  return rpc('start_verified_attempt', { p_id: id, p_course_id: courseId, p_lesson_id: lessonId })
}
export function submitVerifiedAnswer ({ attemptId, questionId, optionId }) {
  return rpc('answer_verified_attempt', { p_attempt_id: attemptId, p_question_id: questionId, p_option_id: optionId })
}
export function finalizeVerifiedAttempt (attemptId, abandon = false) {
  return rpc('finish_verified_attempt', { p_attempt_id: attemptId, p_abandon: abandon })
}
