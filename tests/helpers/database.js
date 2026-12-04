import { readFile, readdir } from 'node:fs/promises'
import { PGlite } from '@electric-sql/pglite'

export async function createDatabase ({ allMigrations = false } = {}) {
  const db = new PGlite()
  await db.exec(`
    create role anon;
    create role authenticated;
    create schema auth;
    create table auth.users (
      id uuid primary key,
      raw_user_meta_data jsonb not null default '{}'::jsonb
    );
    create function auth.uid() returns uuid
    language sql stable
    as $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
    grant usage on schema auth to authenticated;
    grant execute on function auth.uid() to authenticated;
  `)
  const migrationDirectory = new URL('../../supabase/migrations/', import.meta.url)
  const migrations = allMigrations
    ? (await readdir(migrationDirectory)).filter(name => name.endsWith('.sql')).sort()
    : ['202610150001_content.sql', '202611110001_auth_profiles_progress.sql']
  for (const migration of migrations) {
    await db.exec(await readFile(new URL(migration, migrationDirectory), 'utf8'))
  }
  await db.exec(await readFile(new URL('../../supabase/seed.sql', import.meta.url), 'utf8'))
  return db
}
export const asVisitor = (db, sql, params = [], role = 'anon') => db.transaction(async tx => {
  if (!['anon', 'authenticated'].includes(role)) throw new Error('Rol inválido')
  await tx.exec(`set local role ${role}`)
  return tx.query(sql, params)
})
export const asParticipant = (db, userId, sql, params = []) => db.transaction(async tx => {
  await tx.query("select set_config('request.jwt.claim.sub', $1, true)", [userId])
  await tx.exec('set local role authenticated')
  return tx.query(sql, params)
})
