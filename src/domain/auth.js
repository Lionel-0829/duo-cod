export const ALIAS_PATTERN = /^[A-Za-z0-9_]{3,20}$/

export function normalizeAlias (value) {
  return String(value ?? '').trim()
}

export function validateAlias (value) {
  const alias = normalizeAlias(value)
  if (!ALIAS_PATTERN.test(alias)) {
    throw new Error('El alias debe tener entre 3 y 20 caracteres y usar solo letras, números o guion bajo.')
  }
  return alias
}

export function formatPublicHandle (alias, code) {
  const safeAlias = normalizeAlias(alias) || 'Aprendiz'
  return code ? `${safeAlias}#${String(code).padStart(4, '0')}` : safeAlias
}
