import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'node:fs'
import { bestValidGame, canUseAttempt, createGameId, formatCountdown, formatDuration } from '../src/domain/expo.js'

test('ranking local de presentación usa mejor intento válido, no suma intentos', () => {
  const games = [
    { id: 'a', valid_for_ranking: true, score_points: 700, duration_ms: 200000, finished_at: '2026-11-11T12:00:00Z' },
    { id: 'b', valid_for_ranking: true, score_points: 800, duration_ms: 260000, finished_at: '2026-11-11T12:05:00Z' },
    { id: 'c', valid_for_ranking: false, score_points: 1000, duration_ms: 100000, finished_at: '2026-11-11T12:06:00Z' }
  ]
  assert.equal(bestValidGame(games).id, 'b')
  assert.equal(canUseAttempt(games.slice(0, 1), 2), true)
  assert.equal(canUseAttempt(games.slice(0, 2), 2), false)
})

test('formatos de tiempo no dependen de Date del celular', () => {
  assert.equal(formatDuration(125000), '2:05')
  assert.equal(formatCountdown(480), '08:00')
  assert.equal(formatCountdown(-1), '00:00')
})

test('UUID de partida cumple formato v4 con fuente criptográfica', () => {
  const fakeCrypto = { getRandomValues (bytes) { for (let i = 0; i < bytes.length; i++) bytes[i] = i + 1; return bytes } }
  assert.match(createGameId(fakeCrypto), /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/)
})

test('cliente competitivo solo envía identificadores y nunca puntaje oficial', () => {
  const source = fs.readFileSync(new URL('../src/services/expoRepository.js', import.meta.url), 'utf8')
  const answerStart = source.indexOf('async answerExpoQuestion')
  const answerEnd = source.indexOf('async finishExpoGame', answerStart)
  const answerBody = source.slice(answerStart, answerEnd)
  assert.match(answerBody, /p_game_id:\s*gameId/)
  assert.match(answerBody, /p_question_id:\s*questionId/)
  assert.match(answerBody, /p_option_id:\s*optionId/)
  for (const forbidden of ['score_points', 'correct_count', 'duration_ms', 'points_awarded', 'is_correct']) {
    assert.equal(answerBody.includes(forbidden), false)
  }
})

test('migración separa práctica y competencia y protege duplicados', () => {
  const sql = fs.readFileSync(new URL('../supabase/migrations/202611110003_expo_competition.sql', import.meta.url), 'utf8')
  assert.match(sql, /create table private\.expo_questions/i)
  assert.match(sql, /create table private\.expo_solutions/i)
  assert.match(sql, /primary key \(game_id, question_id\)/i)
  assert.match(sql, /unique \(user_id, challenge_id, attempt_number\)/i)
  assert.match(sql, /valid_for_ranking/i)
  assert.match(sql, /pg_advisory_xact_lock/i)
  assert.match(sql, /security definer[\s\S]+set search_path = ''/i)
  assert.match(sql, /create or replace function public\.answer_expo_question[\s\S]+security invoker/i)
  assert.doesNotMatch(sql, /from\s+private\.solutions/i)
  assert.doesNotMatch(sql, /from\s+public\.questions/i)
})
