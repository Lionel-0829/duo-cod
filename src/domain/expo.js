export const EXPO_CHALLENGE_ID = 'expo-web-2026'

export function formatDuration (milliseconds) {
  const totalSeconds = Math.max(0, Math.round(Number(milliseconds || 0) / 1000))
  const minutes = Math.floor(totalSeconds / 60)
  const seconds = totalSeconds % 60
  return `${minutes}:${String(seconds).padStart(2, '0')}`
}

export function formatCountdown (seconds) {
  const safe = Math.max(0, Math.ceil(Number(seconds || 0)))
  const minutes = Math.floor(safe / 60)
  const rest = safe % 60
  return `${String(minutes).padStart(2, '0')}:${String(rest).padStart(2, '0')}`
}

export function gameLabel (status) {
  return ({ active: 'En curso', completed: 'Finalizada', incomplete: 'Incompleta', expired: 'Vencida' })[status] || status
}

export function canUseAttempt (games, maxAttempts) {
  return games.length < maxAttempts
}

export function bestValidGame (games = []) {
  return games.filter(game => game.valid_for_ranking).sort((a, b) =>
    b.score_points - a.score_points || a.duration_ms - b.duration_ms ||
    new Date(a.finished_at).getTime() - new Date(b.finished_at).getTime())[0] || null
}


export function createGameId (cryptoObject = globalThis.crypto) {
  if (cryptoObject?.randomUUID) return cryptoObject.randomUUID()
  if (!cryptoObject?.getRandomValues) throw new Error('Este dispositivo no puede generar un identificador seguro para la partida.')
  const bytes = new Uint8Array(16)
  cryptoObject.getRandomValues(bytes)
  bytes[6] = (bytes[6] & 0x0f) | 0x40
  bytes[8] = (bytes[8] & 0x3f) | 0x80
  const hex = [...bytes].map(value => value.toString(16).padStart(2, '0'))
  return `${hex.slice(0,4).join('')}-${hex.slice(4,6).join('')}-${hex.slice(6,8).join('')}-${hex.slice(8,10).join('')}-${hex.slice(10).join('')}`
}
