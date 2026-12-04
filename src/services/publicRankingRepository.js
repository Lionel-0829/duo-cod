import { getSupabase } from './supabase.js'

function ensure (data, error, message) {
  if (error) throw new Error(message, { cause: error })
  return data
}

export async function getPublicRanking (eventId) {
  const client = getSupabase()
  const [{ data: ranking, error: rankingError }, { data: event, error: eventError }] = await Promise.all([
    client.rpc('get_public_expo_ranking', { p_event_id: eventId }),
    client.from('expo_events').select('id,title,description,starts_at,ends_at,participation_status')
      .eq('id', eventId).eq('publication_status', 'published').maybeSingle()
  ])
  ensure(ranking, rankingError, 'No pudimos consultar el ranking público.')
  ensure(event, eventError, 'No pudimos consultar el evento.')
  return { event, ranking: ranking || [] }
}

export function subscribePublicRanking (eventId, { onChange, onStatus } = {}) {
  const client = getSupabase()
  const channel = client.channel(`expo-ranking:${eventId}`)
    .on('postgres_changes', {
      event: '*', schema: 'public', table: 'expo_public_ranking', filter: `event_id=eq.${eventId}`
    }, payload => onChange?.(payload))
    .subscribe(status => onStatus?.(status))

  return () => client.removeChannel(channel)
}
