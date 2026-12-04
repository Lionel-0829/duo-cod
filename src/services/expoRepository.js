import { getSupabase } from './supabase.js'

function requireData (data, error, message) {
  if (error) throw new Error(message, { cause: error })
  return data
}

export function createExpoRepository (getClient = getSupabase) {
  const client = () => getClient()
  return {
    async getPublishedExpo () {
      const { data: events, error: eventError } = await client().from('expo_events').select('*')
        .eq('publication_status', 'published').order('starts_at')
      requireData(events, eventError, 'No pudimos consultar la Expo.')
      const { data: challenges, error: challengeError } = await client().from('expo_challenges').select('*')
        .eq('publication_status', 'published').order('created_at')
      requireData(challenges, challengeError, 'No pudimos consultar los desafíos de la Expo.')
      return { events: events || [], challenges: challenges || [] }
    },

    async getMyExpoGames (challengeId) {
      const { data, error } = await client().from('expo_games').select('*')
        .eq('challenge_id', challengeId).order('started_at', { ascending: false })
      return requireData(data || [], error, 'No pudimos recuperar tus partidas.')
    },

    async startExpoGame (gameId, challengeId) {
      const { data, error } = await client().rpc('start_expo_game', {
        p_game_id: gameId,
        p_challenge_id: challengeId
      })
      return requireData(data, error, 'No se pudo iniciar la partida.')
    },

    async getExpoGameState (gameId) {
      const { data, error } = await client().rpc('get_expo_game_state', { p_game_id: gameId })
      return requireData(data, error, 'No se pudo recuperar la partida.')
    },

    async answerExpoQuestion (gameId, questionId, optionId) {
      const { data, error } = await client().rpc('answer_expo_question', {
        p_game_id: gameId,
        p_question_id: questionId,
        p_option_id: optionId
      })
      return requireData(data, error, 'No se pudo confirmar la respuesta.')
    },

    async finishExpoGame (gameId, incomplete = false) {
      const { data, error } = await client().rpc('finish_expo_game', {
        p_game_id: gameId,
        p_incomplete: incomplete
      })
      return requireData(data, error, 'No se pudo cerrar la partida.')
    },

    async getExpoRanking (challengeId) {
      const { data, error } = await client().rpc('get_expo_ranking', { p_challenge_id: challengeId })
      return requireData(data || [], error, 'No se pudo consultar el ranking.')
    }
  }
}

export const expoRepository = createExpoRepository()
export const { getPublishedExpo, getMyExpoGames, startExpoGame, getExpoGameState,
  answerExpoQuestion, finishExpoGame, getExpoRanking } = expoRepository
