import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'node:fs'

const sql004 = fs.readFileSync(new URL('../supabase/migrations/202611110004_public_ranking_admin.sql', import.meta.url), 'utf8')
const sql005 = fs.readFileSync(new URL('../supabase/migrations/202611110005_admin_workflow_hardening.sql', import.meta.url), 'utf8')
const page = fs.readFileSync(new URL('../src/pages/AdminPage.vue', import.meta.url), 'utf8')
const repo = fs.readFileSync(new URL('../src/services/adminRepository.js', import.meta.url), 'utf8')
const backup = fs.readFileSync(new URL('../docs/supabase/backup-recuperacion.md', import.meta.url), 'utf8')
const authSql = fs.readFileSync(new URL('../supabase/migrations/202611110001_auth_profiles_progress.sql', import.meta.url), 'utf8')

const combined = `${sql004}\n${sql005}`

test('el rol admin no depende del perfil editable', () => {
  assert.match(combined, /private\.admin_members/i)
  assert.match(combined, /private\.is_admin\(\)/i)
  const profileStart = authSql.indexOf('create table public.profiles')
  const profileEnd = authSql.indexOf(');', profileStart)
  assert.doesNotMatch(authSql.slice(profileStart, profileEnd), /role|admin/i)
  assert.match(combined, /if not private\.is_admin\(\) then/i)
})

test('panel permite alta edición filtros orden despublicación archivado y borrado confirmado', () => {
  assert.match(page, /label="Nuevo"/)
  assert.match(page, /label="Buscar"/)
  assert.match(page, /label="Estado"/)
  assert.match(page, /position/)
  assert.match(page, /Despublicar/)
  assert.match(page, /Archivar/)
  assert.match(page, /window\.confirm/)
  assert.match(repo, /archiveContentEntity/)
})

test('publicación valida opciones y solución privada', () => {
  assert.match(combined, /al menos dos opciones/i)
  assert.match(combined, /exactamente una respuesta correcta/i)
  assert.match(combined, /La lección necesita al menos una pregunta publicada/i)
  assert.match(combined, /private\.solutions/i)
  assert.doesNotMatch(combined, /grant\s+select\s+on\s+private\.solutions\s+to\s+(anon|authenticated)/i)
})

test('estado de evento y desafío se cambia mediante funciones del servidor', () => {
  assert.match(sql005, /admin_set_event_participation/i)
  assert.match(sql005, /admin_set_challenge_participation/i)
  assert.match(sql005, /El evento debe estar publicado y abierto/i)
  assert.match(sql005, /El banco no alcanza la cantidad de preguntas configurada/i)
  assert.match(repo, /admin_set_event_participation/)
  assert.match(repo, /admin_set_challenge_participation/)
})

test('desafíos congelados se versionan sin alterar resultados anteriores', () => {
  assert.match(sql004, /frozen_at/i)
  assert.match(sql004, /Creá una nueva versión/i)
  assert.match(sql005, /admin_clone_expo_challenge/i)
  assert.match(sql005, /publication_status[\s\S]*'draft'/i)
  assert.match(sql005, /participation_enabled[\s\S]*false/i)
  assert.match(page, /Nueva versión/)
})

test('eliminación con historial se rechaza y se prioriza despublicar', () => {
  assert.match(sql004, /tiene historial y no puede eliminarse/i)
  assert.match(page, /Se recomienda despublicar/i)
  assert.match(page, /Contenido archivado/i)
})

test('el manual de respaldo excluye secretos y documenta recuperación', () => {
  assert.match(backup, /service_role/i)
  assert.match(backup, /contraseñas/i)
  assert.match(backup, /tokens/i)
  assert.match(backup, /Recuperación/i)
  assert.match(backup, /migraciones/i)
  assert.match(backup, /RLS/i)
})
