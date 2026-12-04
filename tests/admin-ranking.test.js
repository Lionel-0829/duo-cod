import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'node:fs'

const sql = fs.readFileSync(new URL('../supabase/migrations/202611110004_public_ranking_admin.sql', import.meta.url), 'utf8')
const rankingRepo = fs.readFileSync(new URL('../src/services/publicRankingRepository.js', import.meta.url), 'utf8')
const adminRepo = fs.readFileSync(new URL('../src/services/adminRepository.js', import.meta.url), 'utf8')
const router = fs.readFileSync(new URL('../src/router/index.js', import.meta.url), 'utf8')

test('ranking público usa una tabla mínima y no expone datos privados', () => {
  const start = sql.indexOf('create table public.expo_public_ranking')
  const end = sql.indexOf(');', start)
  const block = sql.slice(start, end)
  assert.match(block, /position integer/i)
  assert.match(block, /alias text/i)
  assert.match(block, /score integer/i)
  assert.match(block, /challenge text/i)
  assert.doesNotMatch(block, /user_id|email|password|selected_option|game_id|answer/i)
})

test('Realtime escucha la tabla pública y ante cambios vuelve a consultar', () => {
  assert.match(rankingRepo, /table:\s*'expo_public_ranking'/)
  assert.match(rankingRepo, /event_id=eq\.\$\{eventId\}/)
  assert.match(rankingRepo, /get_public_expo_ranking/)
  assert.doesNotMatch(rankingRepo, /expo_games/)
  assert.match(sql, /alter publication supabase_realtime add table public\.expo_public_ranking/i)
})

test('ranking conserva mejor intento y desempate del servidor', () => {
  assert.match(sql, /partition by g\.user_id[\s\S]+g\.score_points desc,g\.duration_ms asc,g\.finished_at asc/i)
  assert.match(sql, /row_number\(\) over\(order by b\.score_points desc,b\.duration_ms asc,b\.finished_at asc/i)
})

test('rol administrador vive fuera del perfil y las RPC validan servidor', () => {
  assert.match(sql, /create table if not exists private\.admin_members/i)
  assert.match(sql, /create or replace function private\.is_admin\(\)/i)
  assert.match(sql, /if not private\.is_admin\(\) then/i)
  assert.doesNotMatch(sql, /profiles[\s\S]{0,120}role/i)
  assert.match(adminRepo, /rpc\('is_codepath_admin'\)/)
})

test('contenido incompleto y desafío congelado tienen guardas en base', () => {
  assert.match(sql, /La pregunta necesita al menos dos opciones/i)
  assert.match(sql, /La pregunta necesita exactamente una respuesta correcta/i)
  assert.match(sql, /La lección necesita al menos una pregunta publicada/i)
  assert.match(sql, /frozen_at/i)
  assert.match(sql, /Creá una nueva versión/i)
})

test('las soluciones privadas se administran por RPC sin abrir lectura pública', () => {
  assert.match(sql, /private\.admin_set_practice_solution_impl/i)
  assert.match(sql, /private\.admin_get_practice_solutions_impl/i)
  assert.doesNotMatch(sql, /grant\s+select\s+on\s+private\.solutions\s+to\s+(anon|authenticated)/i)
})

test('ruta administrativa exige auth y admin y ranking es pública', () => {
  assert.match(router, /path: 'admin'[\s\S]+requiresAuth: true, requiresAdmin: true/)
  assert.match(router, /path: 'expo\/ranking\/:eventId'/)
  assert.match(router, /to\.meta\.requiresAdmin && !isAdminUser\.value/)
})
