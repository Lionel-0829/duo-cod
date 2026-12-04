import test from 'node:test'
import assert from 'node:assert/strict'
import { formatPublicHandle, normalizeAlias, validateAlias } from '../src/domain/auth.js'

test('alias: normaliza y acepta solo 3 a 20 letras, números o guion bajo', () => {
  assert.equal(normalizeAlias('  Joaco_08  '), 'Joaco_08')
  assert.equal(validateAlias('Joaco_08'), 'Joaco_08')
  for (const invalid of ['ab', 'con espacio', 'álias', 'a'.repeat(21), '']) {
    assert.throws(() => validateAlias(invalid), /alias/i)
  }
})

test('handle público diferencia alias repetidos sin exponer el UUID', () => {
  assert.equal(formatPublicHandle('Joaquin', 42), 'Joaquin#0042')
  assert.equal(formatPublicHandle('Joaquin', 1187), 'Joaquin#1187')
  assert.equal(formatPublicHandle('Aprendiz', null), 'Aprendiz')
})
