import test from 'node:test'
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { createDatabase, asVisitor } from './helpers/database.js'

test('base nueva: todas las migraciones y seed respetan las guardas de publicación', async () => {
  const db = await createDatabase({ allMigrations: true })
  try {
    assert.equal((await asVisitor(db, 'select * from public.courses')).rows.length, 2)
    assert.equal((await asVisitor(db, 'select * from public.lessons')).rows.length, 15)
    assert.equal((await asVisitor(db, "select * from public.units where course_id = 'qbasic'")).rows.length, 3)
    assert.equal((await asVisitor(db, 'select * from public.questions')).rows.length, 58)
    const answer = await asVisitor(db, "select * from public.check_practice_answer('js-let', 'js-let-op-2')")
    assert.equal(answer.rows[0].is_correct, true)
    assert.deepEqual((await asVisitor(db, "select * from public.get_public_expo_ranking('expo-tecnica-2026')")).rows, [])

    await db.exec(`
      update public.courses set name = 'Título editado' where id = 'javascript';
      update public.lessons set publication_status = 'draft' where id = 'guardar-valores';
      update public.questions set publication_status = 'draft' where id = 'js-let';
    `)
    await db.exec(await readFile(new URL('../supabase/seed.sql', import.meta.url), 'utf8'))
    const course = await db.query("select name from public.courses where id = 'javascript'")
    assert.equal(course.rows[0].name, 'Título editado')
    for (const [table, id] of [['lessons', 'guardar-valores'], ['questions', 'js-let']]) {
      const result = await db.query(`select publication_status from public.${table} where id = $1`, [id])
      assert.equal(result.rows[0].publication_status, 'draft')
    }
    assert.equal((await db.query('select count(*)::int as count from public.questions')).rows[0].count, 58)
  } finally {
    await db.close()
  }
})
