import { getSupabase } from './supabase.js'

function assertNoError (error, fallback) {
  if (error) throw new Error(fallback, { cause: error })
}

export async function getOwnProfileSnapshot (userId) {
  const client = getSupabase()
  const [profileResult, attemptsResult, answersResult, lessonsResult] = await Promise.all([
    client.from('profiles').select('user_id, alias, public_code, avatar').eq('user_id', userId).maybeSingle(),
    client.from('practice_attempts').select('id, course_id, lesson_id, title, total, status, created_at, finished_at, correct_count, incorrect_count, score, verified').eq('user_id', userId).eq('verified', true).order('created_at'),
    client.from('practice_answers').select('attempt_id, question_id, is_correct, answered_at, selected_option_id, verified').eq('user_id', userId).eq('verified', true).order('answered_at'),
    client.from('lesson_progress').select('lesson_id, completed, best_score').eq('user_id', userId)
  ])
  assertNoError(profileResult.error, 'No se pudo cargar el perfil.')
  assertNoError(attemptsResult.error, 'No se pudo cargar el historial de prácticas.')
  assertNoError(answersResult.error, 'No se pudieron cargar las respuestas guardadas.')
  assertNoError(lessonsResult.error, 'No se pudo cargar el progreso de lecciones.')

  const answersByAttempt = new Map()
  for (const answer of answersResult.data || []) {
    if (!answersByAttempt.has(answer.attempt_id)) answersByAttempt.set(answer.attempt_id, [])
    answersByAttempt.get(answer.attempt_id).push({
      activityId: answer.question_id,
      isCorrect: answer.is_correct, answerId: answer.selected_option_id
    })
  }
  const attempts = (attemptsResult.data || []).map(attempt => ({
    id: attempt.id,
    courseId: attempt.course_id,
    title: attempt.title,
    total: attempt.total,
    status: attempt.status,
    lessonId: attempt.lesson_id, score: Number(attempt.score), verified: attempt.verified,
    createdAt: attempt.created_at, finishedAt: attempt.finished_at,
    answers: answersByAttempt.get(attempt.id) || []
  }))
  const completedLessons = (lessonsResult.data || []).filter(row => row.completed).map(row => row.lesson_id)
  const lessonScores = Object.fromEntries((lessonsResult.data || []).map(row => [row.lesson_id, Number(row.best_score)]))
  const passedLessons = (lessonsResult.data || []).filter(row => Number(row.best_score) >= 100).map(row => row.lesson_id)

  return {
    profile: profileResult.data,
    attempts,
    completedLessons,
    passedLessons,
    lessonScores
  }
}

export async function saveOwnProfileSnapshot (userId, state) {
  const client = getSupabase()
  const { error: profileError } = await client.from('profiles').upsert({
    user_id: userId,
    alias: state.name,
    avatar: state.avatar
  }, { onConflict: 'user_id' })
  assertNoError(profileError, 'No se pudo sincronizar el perfil.')

  // Los resultados y el progreso solo se escriben desde las RPC de corrección.
}
