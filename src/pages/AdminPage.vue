<script setup>
import { computed, onMounted, ref } from 'vue'
import {
  archiveContentEntity, cloneExpoChallenge, deleteContentEntity, deleteExpoQuestion, getAdminSnapshot, getExpoBank,
  saveContentEntity, saveExpoChallenge, saveExpoEvent, saveExpoQuestion,
  setAdminMember, setChallengeParticipation, setEventParticipation, setPracticeSolution, unpublishContentEntity
} from '../services/adminRepository.js'

const loading = ref(true)
const saving = ref(false)
const error = ref('')
const message = ref('')
const data = ref({ courses: [], units: [], lessons: [], questions: [], options: [], solutions: [], events: [], challenges: [], admins: [] })
const tab = ref('content')
const entity = ref('course')
const search = ref('')
const statusFilter = ref('all')
const parentFilter = ref('all')
const editorOpen = ref(false)
const editor = ref({})
const solution = ref({ correct_option_id: '', explanation: '' })
const expoEditorOpen = ref(false)
const expoKind = ref('event')
const expoEditor = ref({})
const selectedChallengeId = ref('')
const expoBank = ref([])
const bankLoading = ref(false)
const bankEditorOpen = ref(false)
const bankEditor = ref({ options: [] })
const adminUserId = ref('')

const entityOptions = [
  { label: 'Cursos', value: 'course' }, { label: 'Unidades', value: 'unit' },
  { label: 'Lecciones', value: 'lesson' }, { label: 'Preguntas', value: 'question' },
  { label: 'Opciones', value: 'option' }
]
const statuses = [{ label: 'Todos', value: 'all' }, { label: 'Borrador', value: 'draft' }, { label: 'Publicado', value: 'published' }, { label: 'Archivado', value: 'archived' }]
const tableKey = { course: 'courses', unit: 'units', lesson: 'lessons', question: 'questions', option: 'options' }

const rows = computed(() => {
  let list = [...(data.value[tableKey[entity.value]] || [])]
  if (statusFilter.value !== 'all' && entity.value !== 'option') list = list.filter(row => row.publication_status === statusFilter.value)
  if (parentFilter.value !== 'all') {
    const field = { unit: 'course_id', lesson: 'unit_id', option: 'question_id' }[entity.value]
    if (field) list = list.filter(row => row[field] === parentFilter.value)
    if (entity.value === 'question') list = list.filter(row => row.lesson_id === parentFilter.value || row.intro_course_id === parentFilter.value)
  }
  const q = search.value.trim().toLowerCase()
  if (q) list = list.filter(row => JSON.stringify(row).toLowerCase().includes(q))
  return list.sort((a, b) => (a.position || 0) - (b.position || 0))
})

const parentOptions = computed(() => {
  if (entity.value === 'unit') return data.value.courses.map(x => ({ label: x.name, value: x.id }))
  if (entity.value === 'lesson') return data.value.units.map(x => ({ label: x.title, value: x.id }))
  if (entity.value === 'question') return [
    ...data.value.lessons.map(x => ({ label: `Lección · ${x.title}`, value: x.id })),
    ...data.value.courses.map(x => ({ label: `Intro · ${x.name}`, value: x.id }))
  ]
  if (entity.value === 'option') return data.value.questions.map(x => ({ label: x.prompt, value: x.id }))
  return []
})

const selectedChallenge = computed(() => data.value.challenges.find(x => x.id === selectedChallengeId.value) || null)

function titleOf (row) { return row.name || row.title || row.prompt || row.label || row.id }
function statusOf (row) { return row.publication_status || '—' }
function parentOf (row) {
  const id = row.course_id || row.unit_id || row.lesson_id || row.intro_course_id || row.question_id
  if (!id) return '—'
  const all = [...data.value.courses, ...data.value.units, ...data.value.lessons, ...data.value.questions]
  const parent = all.find(x => x.id === id)
  return parent ? titleOf(parent) : id
}

async function load () {
  loading.value = true; error.value = ''; message.value = ''
  try {
    data.value = await getAdminSnapshot()
    if (!selectedChallengeId.value && data.value.challenges.length) selectedChallengeId.value = data.value.challenges[0].id
    if (selectedChallengeId.value) await loadBank()
  } catch (e) { error.value = e?.message || 'No se pudo cargar el panel.' } finally { loading.value = false }
}

function blankEntity () {
  const common = { id: '', position: 1, publication_status: 'draft' }
  if (entity.value === 'course') return { ...common, name: '', description: '', category: '', visual_label: '', visual_caption: '' }
  if (entity.value === 'unit') return { ...common, course_id: data.value.courses[0]?.id || '', title: '', description: '', icon: 'auto_stories', is_available: false }
  if (entity.value === 'lesson') return { ...common, unit_id: data.value.units[0]?.id || '', title: '', description: '', content_text: '', code: '' }
  if (entity.value === 'question') return { ...common, parent_kind: 'lesson', parent_id: data.value.lessons[0]?.id || '', title: '', prompt: '', concept: '', code: '' }
  return { id: '', question_id: data.value.questions[0]?.id || '', label: '', position: 1 }
}

function openNew () { editor.value = blankEntity(); solution.value = { correct_option_id: '', explanation: '' }; editorOpen.value = true }
function openEdit (row) {
  editor.value = structuredClone(row)
  if (entity.value === 'lesson') editor.value.content_text = (row.content || []).join('\n')
  if (entity.value === 'question') {
    editor.value.parent_kind = row.lesson_id ? 'lesson' : 'intro'
    editor.value.parent_id = row.lesson_id || row.intro_course_id || ''
    const s = data.value.solutions.find(x => x.question_id === row.id)
    solution.value = { correct_option_id: s?.correct_option_id || '', explanation: s?.explanation || '' }
  }
  editorOpen.value = true
}

function requiredText (value, label) {
  if (!String(value ?? '').trim()) throw new Error(`${label} es obligatorio.`)
}

function validateEditor () {
  requiredText(editor.value.id, 'El identificador')
  if (!/^[a-z0-9][a-z0-9-]*$/.test(editor.value.id)) throw new Error('El ID solo puede contener minúsculas, números y guiones.')
  if (Number(editor.value.position) < 1) throw new Error('El orden debe ser mayor que cero.')
  if (entity.value === 'course') requiredText(editor.value.name, 'El nombre')
  if (entity.value === 'unit') { requiredText(editor.value.course_id, 'El curso'); requiredText(editor.value.title, 'El título') }
  if (entity.value === 'lesson') {
    requiredText(editor.value.unit_id, 'La unidad'); requiredText(editor.value.title, 'El título'); requiredText(editor.value.content_text, 'El contenido')
  }
  if (entity.value === 'question') {
    requiredText(editor.value.parent_id, 'La relación'); requiredText(editor.value.prompt, 'La pregunta')
    if (editor.value.publication_status === 'published') {
      const opts = data.value.options.filter(o => o.question_id === editor.value.id)
      if (opts.length < 2) throw new Error('Antes de publicar, la pregunta necesita al menos dos opciones.')
      if (!solution.value.correct_option_id || !solution.value.explanation.trim()) throw new Error('Antes de publicar, definí la respuesta correcta y su explicación.')
    }
  }
  if (entity.value === 'option') { requiredText(editor.value.question_id, 'La pregunta'); requiredText(editor.value.label, 'El texto de la opción') }
}

async function saveEditor () {
  saving.value = true; error.value = ''; message.value = ''
  try {
    validateEditor()
    const payload = structuredClone(editor.value)
    if (!payload.id?.trim()) throw new Error('El identificador es obligatorio.')
    if (entity.value === 'lesson') { payload.content = payload.content_text.split('\n').map(x => x.trim()).filter(Boolean); delete payload.content_text }
    if (entity.value === 'question') {
      payload.lesson_id = payload.parent_kind === 'lesson' ? payload.parent_id : null
      payload.intro_course_id = payload.parent_kind === 'intro' ? payload.parent_id : null
      delete payload.parent_kind; delete payload.parent_id
    }
    payload.position = Number(payload.position)
    const existing = data.value[tableKey[entity.value]]?.find(row => row.id === payload.id)
    const publishingQuestion = entity.value === 'question' && payload.publication_status === 'published' && existing?.publication_status !== 'published'
    if (publishingQuestion) {
      // La base valida la solución antes de permitir published. Guardamos primero
      // el contenido en borrador, luego la solución privada y recién después publicamos.
      await saveContentEntity(entity.value, { ...payload, publication_status: 'draft' })
      await setPracticeSolution(payload.id, solution.value.correct_option_id, solution.value.explanation)
      await saveContentEntity(entity.value, payload)
    } else {
      await saveContentEntity(entity.value, payload)
      if (entity.value === 'question' && solution.value.correct_option_id && solution.value.explanation.trim()) {
        await setPracticeSolution(payload.id, solution.value.correct_option_id, solution.value.explanation)
      }
    }
    editorOpen.value = false; message.value = 'Contenido guardado.'; await load()
  } catch (e) { error.value = e?.message || 'No se pudo guardar.' } finally { saving.value = false }
}

async function unpublish (row) {
  try { await unpublishContentEntity(entity.value, row.id); message.value = 'Contenido despublicado.'; await load() }
  catch (e) { error.value = e?.message || 'No se pudo despublicar.' }
}

async function archive (row) {
  if (!window.confirm(`¿Archivar “${titleOf(row)}”? Dejará de mostrarse públicamente pero conservará su historial.`)) return
  try { await archiveContentEntity(entity.value, row.id); message.value = 'Contenido archivado.'; await load() }
  catch (e) { error.value = e?.message || 'No se pudo archivar.' }
}

async function removeContent (row) {
  if (!window.confirm(`¿Eliminar definitivamente “${titleOf(row)}”? Se recomienda despublicar. Esta operación puede ser rechazada si existe historial.`)) return
  try { await deleteContentEntity(entity.value, row.id); message.value = 'Contenido eliminado.'; await load() }
  catch (e) { error.value = e?.message || 'No se pudo eliminar.' }
}

async function changeEventParticipation (row, status) {
  const action = status === 'open' ? 'abrir' : status === 'closed' ? 'cerrar' : 'pasar a preparación'
  if (!window.confirm(`¿Querés ${action} el evento “${row.title}”?`)) return
  try { await setEventParticipation(row.id, status); message.value = `Evento ${status}.`; await load() }
  catch (e) { error.value = e?.message || 'No se pudo cambiar el estado del evento.' }
}

async function changeChallengeParticipation (row, enabled) {
  try {
    await setChallengeParticipation(row.id, enabled)
    message.value = enabled ? 'Participación del desafío habilitada.' : 'Participación del desafío cerrada.'
    await load()
  } catch (e) { error.value = e?.message || 'No se pudo cambiar la participación.' }
}

async function cloneChallenge (row) {
  const suggested = `${row.id}-v${Number(row.version || 1) + 1}`
  const id = window.prompt('ID para la nueva versión del desafío:', suggested)
  if (!id) return
  try {
    await cloneExpoChallenge(row.id, id.trim())
    message.value = 'Nueva versión creada en borrador con una copia del banco de preguntas.'
    await load()
  } catch (e) { error.value = e?.message || 'No se pudo crear la nueva versión.' }
}

function openExpo (kind, row = null) {
  expoKind.value = kind
  if (row) expoEditor.value = structuredClone(row)
  else if (kind === 'event') expoEditor.value = { id: '', title: '', description: '', starts_at: '', ends_at: '', publication_status: 'draft', participation_status: 'preparing' }
  else expoEditor.value = { id: '', event_id: data.value.events[0]?.id || '', title: '', description: '', difficulty: 'medium', duration_seconds: 480, points_per_correct: 100, max_attempts: 2, question_count: 10, reconnect_grace_seconds: 90, publication_status: 'draft', participation_enabled: false, version: 1 }
  expoEditorOpen.value = true
}

async function saveExpo () {
  saving.value = true; error.value = ''
  try {
    requiredText(expoEditor.value.id, 'El ID')
    requiredText(expoEditor.value.title, 'El título')
    if (expoKind.value === 'event') { requiredText(expoEditor.value.starts_at, 'La fecha de inicio'); requiredText(expoEditor.value.ends_at, 'La fecha de cierre') }
    else { requiredText(expoEditor.value.event_id, 'El evento'); if (Number(expoEditor.value.question_count) < 1) throw new Error('La cantidad de preguntas debe ser mayor que cero.') }
    const payload = structuredClone(expoEditor.value)
    delete payload.frozen_at; delete payload.created_at
    if (expoKind.value === 'event') {
      // El estado operativo se cambia con admin_set_event_participation.
      if (data.value.events.some(e => e.id === payload.id)) delete payload.participation_status
      await saveExpoEvent(payload)
    } else {
      // Habilitar nuevas partidas se hace con admin_set_challenge_participation.
      if (data.value.challenges.some(c => c.id === payload.id)) delete payload.participation_enabled
      for (const key of ['duration_seconds', 'points_per_correct', 'max_attempts', 'question_count', 'reconnect_grace_seconds', 'version']) payload[key] = Number(payload[key])
      await saveExpoChallenge(payload)
    }
    expoEditorOpen.value = false; message.value = 'Configuración de Expo guardada.'; await load()
  } catch (e) { error.value = e?.message || 'No se pudo guardar la Expo.' } finally { saving.value = false }
}

async function loadBank () {
  if (!selectedChallengeId.value) { expoBank.value = []; return }
  bankLoading.value = true
  try { expoBank.value = await getExpoBank(selectedChallengeId.value) }
  catch (e) { error.value = e?.message || 'No se pudo cargar el banco.' } finally { bankLoading.value = false }
}

function openBankQuestion (row = null) {
  bankEditor.value = row ? structuredClone(row) : {
    id: '', prompt: '', position: expoBank.value.length + 1,
    options: [{ id: '', label: '', position: 1 }, { id: '', label: '', position: 2 }], correct_option_id: ''
  }
  bankEditorOpen.value = true
}
function addBankOption () { bankEditor.value.options.push({ id: '', label: '', position: bankEditor.value.options.length + 1 }) }
function removeBankOption (index) { if (bankEditor.value.options.length > 2) bankEditor.value.options.splice(index, 1) }
async function saveBankQuestion () {
  saving.value = true; error.value = ''
  try {
    const q = bankEditor.value
    requiredText(q.id, 'El ID de la pregunta')
    requiredText(q.prompt, 'La pregunta')
    if (!Array.isArray(q.options) || q.options.length < 2) throw new Error('El desafío necesita al menos dos opciones por pregunta.')
    const labels = q.options.map(o => String(o.label || '').trim().toLowerCase())
    if (labels.some(x => !x)) throw new Error('Todas las opciones deben tener texto.')
    if (new Set(labels).size !== labels.length) throw new Error('Las opciones deben ser distintas.')
    if (!q.correct_option_id || !q.options.some(o => o.id === q.correct_option_id)) throw new Error('Seleccioná exactamente una respuesta correcta.')
    await saveExpoQuestion({ challengeId: selectedChallengeId.value, id: q.id, prompt: q.prompt, position: q.position,
      options: q.options.map((o, i) => ({ id: o.id, label: o.label, position: i + 1 })), correctOptionId: q.correct_option_id })
    bankEditorOpen.value = false; message.value = 'Pregunta competitiva guardada.'; await loadBank()
  } catch (e) { error.value = e?.message || 'No se pudo guardar la pregunta.' } finally { saving.value = false }
}
async function removeBankQuestion (row) {
  if (!window.confirm('¿Eliminar esta pregunta del desafío?')) return
  try { await deleteExpoQuestion(row.id); await loadBank() } catch (e) { error.value = e?.message || 'No se pudo eliminar.' }
}

async function grantAdmin () {
  if (!adminUserId.value.trim()) return
  saving.value = true
  try { await setAdminMember(adminUserId.value.trim(), true); adminUserId.value = ''; message.value = 'Permiso administrativo otorgado.'; await load() }
  catch (e) { error.value = e?.message || 'No se pudo otorgar el permiso.' } finally { saving.value = false }
}
async function revokeAdmin (id) {
  if (!window.confirm('¿Revocar el permiso administrativo de este usuario?')) return
  try { await setAdminMember(id, false); await load() } catch (e) { error.value = e?.message || 'No se pudo revocar el permiso.' }
}

onMounted(load)
</script>

<template>
  <q-page tabindex="-1" class="page-bg admin-page">
    <main class="container admin-container">
      <header class="admin-heading"><div><span class="eyebrow">ADMINISTRACIÓN · DUO COD</span><h1>Panel de contenidos y Expo</h1><p>Los permisos se validan en Supabase además de esta interfaz.</p></div><q-icon name="admin_panel_settings" /></header>
      <q-banner v-if="error" rounded class="auth-warning" role="alert">{{ error }}</q-banner>
      <q-banner v-if="message" rounded class="admin-success">{{ message }}</q-banner>
      <div v-if="loading" class="content-state"><q-spinner color="primary" size="42px" /><p>Cargando administración…</p></div>

      <template v-else>
        <q-tabs v-model="tab" dense align="left" class="admin-tabs"><q-tab name="content" label="Contenidos" /><q-tab name="expo" label="Expo" /><q-tab name="permissions" label="Permisos" /><q-tab name="backup" label="Respaldo" /></q-tabs>

        <section v-if="tab === 'content'" class="admin-panel">
          <div class="admin-toolbar">
            <q-select v-model="entity" :options="entityOptions" emit-value map-options label="Tipo" outlined dense />
            <q-input v-model="search" outlined dense clearable label="Buscar" />
            <q-select v-if="entity !== 'option'" v-model="statusFilter" :options="statuses" emit-value map-options outlined dense label="Estado" />
            <q-select v-if="parentOptions.length" v-model="parentFilter" :options="[{ label:'Todos los padres', value:'all' }, ...parentOptions]" emit-value map-options outlined dense label="Relación" />
            <q-btn unelevated no-caps color="primary" icon="add" label="Nuevo" @click="openNew" />
          </div>
          <p class="admin-note">El orden se mantiene mediante <code>position</code>. Para contenido con historial, usá despublicar/archivar en lugar de eliminar.</p>
          <div class="admin-table-wrap"><table class="admin-table"><thead><tr><th>Orden</th><th>Contenido</th><th>Relación</th><th>Estado</th><th>Acciones</th></tr></thead><tbody>
            <tr v-for="row in rows" :key="row.id"><td>{{ row.position || '—' }}</td><td><strong>{{ titleOf(row) }}</strong><small>{{ row.id }}</small></td><td>{{ parentOf(row) }}</td><td><q-badge :color="statusOf(row)==='published'?'positive':statusOf(row)==='archived'?'grey-7':'warning'" :label="statusOf(row)" /></td><td class="admin-actions"><q-btn flat dense round icon="edit" aria-label="Editar" @click="openEdit(row)" /><q-btn v-if="entity!=='option' && row.publication_status==='published'" flat dense round icon="visibility_off" aria-label="Despublicar" @click="unpublish(row)" /><q-btn v-if="entity!=='option' && row.publication_status!=='archived'" flat dense round icon="archive" aria-label="Archivar" @click="archive(row)" /><q-btn flat dense round color="negative" icon="delete_outline" aria-label="Eliminar" @click="removeContent(row)" /></td></tr>
          </tbody></table></div>
        </section>

        <section v-if="tab === 'expo'" class="admin-panel">
          <div class="admin-section-heading"><div><h2>Eventos</h2><p>Prepará, abrí o cerrá la participación sin mezclar resultados entre exposiciones.</p></div><q-btn outline no-caps color="primary" icon="add" label="Nuevo evento" @click="openExpo('event')" /></div>
          <div class="admin-card-grid"><q-card v-for="row in data.events" :key="row.id" flat bordered class="admin-card"><span class="eyebrow">{{ row.participation_status }}</span><h3>{{ row.title }}</h3><p>{{ row.description }}</p><div><q-badge :label="row.publication_status" /><q-btn flat no-caps color="primary" label="Editar" @click="openExpo('event',row)" /><q-btn v-if="row.participation_status!=='open'" flat no-caps color="positive" label="Abrir participación" @click="changeEventParticipation(row,'open')" /><q-btn v-else flat no-caps color="negative" label="Cerrar evento" @click="changeEventParticipation(row,'closed')" /></div></q-card></div>

          <div class="admin-section-heading admin-section-heading--spaced"><div><h2>Desafíos</h2><p>Al comenzar la primera partida se congelan reglas y preguntas. Para modificarlas, creá una nueva versión.</p></div><q-btn outline no-caps color="primary" icon="add" label="Nuevo desafío" @click="openExpo('challenge')" /></div>
          <div class="admin-card-grid"><q-card v-for="row in data.challenges" :key="row.id" flat bordered class="admin-card"><span class="eyebrow">VERSIÓN {{ row.version }} · {{ row.participation_enabled ? 'PARTICIPACIÓN HABILITADA' : 'CERRADA' }}</span><h3>{{ row.title }}</h3><p>{{ row.question_count }} preguntas · {{ row.duration_seconds }} s · {{ row.points_per_correct }} pts</p><q-banner v-if="row.frozen_at" dense class="admin-frozen"><q-icon name="lock" /> Congelado por partidas existentes</q-banner><div class="admin-actions"><q-btn flat no-caps color="primary" label="Editar" @click="openExpo('challenge',row)" /><q-btn v-if="!row.participation_enabled" flat no-caps color="positive" label="Habilitar" @click="changeChallengeParticipation(row,true)" /><q-btn v-else flat no-caps color="negative" label="Cerrar" @click="changeChallengeParticipation(row,false)" /><q-btn v-if="row.frozen_at" flat no-caps icon="content_copy" label="Nueva versión" @click="cloneChallenge(row)" /></div></q-card></div>

          <div class="admin-section-heading admin-section-heading--spaced"><div><h2>Banco del desafío</h2><p>Las soluciones competitivas siguen en el esquema privado.</p></div><q-btn :disable="selectedChallenge?.frozen_at" outline no-caps color="primary" icon="add" label="Agregar pregunta" @click="openBankQuestion()" /></div>
          <q-select v-model="selectedChallengeId" :options="data.challenges.map(c=>({label:`${c.title} · v${c.version}`,value:c.id}))" emit-value map-options outlined label="Desafío" @update:model-value="loadBank" />
          <div v-if="bankLoading" class="content-state"><q-spinner color="primary" /></div>
          <div v-else class="admin-bank-list"><article v-for="q in expoBank" :key="q.id"><span>#{{ q.position }}</span><div><strong>{{ q.prompt }}</strong><small>{{ q.options.length }} opciones · solución configurada</small></div><q-btn flat dense round icon="edit" :disable="selectedChallenge?.frozen_at" @click="openBankQuestion(q)" /><q-btn flat dense round color="negative" icon="delete_outline" :disable="selectedChallenge?.frozen_at" @click="removeBankQuestion(q)" /></article></div>
        </section>

        <section v-if="tab === 'permissions'" class="admin-panel">
          <h2>Administradores autorizados</h2><p class="admin-note">El permiso no se almacena en el perfil editable. El primer administrador se carga desde SQL Editor; después solo otro administrador puede modificar esta lista.</p>
          <div class="admin-permission-form"><q-input v-model="adminUserId" outlined label="UUID de auth.users" /><q-btn unelevated no-caps color="primary" label="Otorgar permiso" :loading="saving" @click="grantAdmin" /></div>
          <div class="admin-admin-list"><div v-for="a in data.admins" :key="a.user_id"><code>{{ a.user_id }}</code><span>{{ new Date(a.granted_at).toLocaleString('es-AR') }}</span><q-btn flat no-caps color="negative" label="Revocar" @click="revokeAdmin(a.user_id)" /></div></div>
        </section>

        <section v-if="tab === 'backup'" class="admin-panel admin-backup">
          <h2>Respaldo y recuperación</h2><p>El procedimiento completo está en <code>docs/supabase/backup-recuperacion.md</code>.</p>
          <ol><li>Versionar código, migraciones y documentación en Git.</li><li>Exportar contenidos y configuración de Expo antes de cambios importantes.</li><li>No incluir claves privadas, service role, contraseñas ni tokens en el repositorio o la entrega.</li><li>Para recuperar, restaurar primero el esquema/migraciones y después los contenidos; validar RLS antes de habilitar usuarios.</li></ol>
        </section>
      </template>
    </main>

    <q-dialog v-model="editorOpen"><q-card class="admin-dialog"><q-card-section><h2>{{ editor.id ? 'Editar' : 'Crear' }} {{ entityOptions.find(x=>x.value===entity)?.label }}</h2></q-card-section><q-card-section class="admin-form">
      <q-input v-model="editor.id" outlined label="ID" :disable="Boolean(rows.find(x=>x.id===editor.id))" />
      <template v-if="entity==='course'"><q-input v-model="editor.name" outlined label="Nombre *" /><q-input v-model="editor.description" outlined type="textarea" label="Descripción" /><q-input v-model="editor.category" outlined label="Categoría" /><q-input v-model="editor.visual_label" outlined label="Etiqueta visual" /><q-input v-model="editor.visual_caption" outlined label="Descripción visual" /></template>
      <template v-if="entity==='unit'"><q-select v-model="editor.course_id" :options="data.courses.map(x=>({label:x.name,value:x.id}))" emit-value map-options outlined label="Curso *" /><q-input v-model="editor.title" outlined label="Título *" /><q-input v-model="editor.description" outlined type="textarea" label="Descripción" /><q-input v-model="editor.icon" outlined label="Icono" /><q-toggle v-model="editor.is_available" label="Disponible para estudiantes" /></template>
      <template v-if="entity==='lesson'"><q-select v-model="editor.unit_id" :options="data.units.map(x=>({label:x.title,value:x.id}))" emit-value map-options outlined label="Unidad *" /><q-input v-model="editor.title" outlined label="Título *" /><q-input v-model="editor.description" outlined type="textarea" label="Descripción" /><q-input v-model="editor.content_text" outlined type="textarea" label="Contenido (un párrafo por línea) *" /><q-input v-model="editor.code" outlined type="textarea" label="Código" /></template>
      <template v-if="entity==='question'"><q-select v-model="editor.parent_kind" :options="[{label:'Lección',value:'lesson'},{label:'Práctica introductoria',value:'intro'}]" emit-value map-options outlined label="Tipo de padre" /><q-select v-model="editor.parent_id" :options="editor.parent_kind==='lesson'?data.lessons.map(x=>({label:x.title,value:x.id})):data.courses.map(x=>({label:x.name,value:x.id}))" emit-value map-options outlined label="Padre *" /><q-input v-model="editor.title" outlined label="Título" /><q-input v-model="editor.prompt" outlined type="textarea" label="Pregunta *" /><q-input v-model="editor.concept" outlined type="textarea" label="Concepto" /><q-input v-model="editor.code" outlined type="textarea" label="Código" /><q-select v-if="editor.id" v-model="solution.correct_option_id" :options="data.options.filter(o=>o.question_id===editor.id).map(o=>({label:o.label,value:o.id}))" emit-value map-options outlined label="Respuesta correcta" /><q-input v-if="editor.id" v-model="solution.explanation" outlined type="textarea" label="Explicación de la solución" /></template>
      <template v-if="entity==='option'"><q-select v-model="editor.question_id" :options="data.questions.map(x=>({label:x.prompt,value:x.id}))" emit-value map-options outlined label="Pregunta *" /><q-input v-model="editor.label" outlined label="Texto de opción *" /></template>
      <q-input v-if="entity!=='option' || editor.position!==undefined" v-model.number="editor.position" outlined type="number" min="1" label="Orden *" />
      <q-select v-if="entity!=='option'" v-model="editor.publication_status" :options="statuses.filter(x=>x.value!=='all')" emit-value map-options outlined label="Publicación" />
    </q-card-section><q-card-actions align="right"><q-btn flat no-caps label="Cancelar" v-close-popup /><q-btn unelevated no-caps color="primary" label="Guardar" :loading="saving" @click="saveEditor" /></q-card-actions></q-card></q-dialog>

    <q-dialog v-model="expoEditorOpen"><q-card class="admin-dialog"><q-card-section><h2>{{ expoKind==='event'?'Evento':'Desafío' }}</h2></q-card-section><q-card-section class="admin-form">
      <q-input v-model="expoEditor.id" outlined label="ID *" /><q-input v-model="expoEditor.title" outlined label="Título *" /><q-input v-model="expoEditor.description" outlined type="textarea" label="Descripción" />
      <template v-if="expoKind==='event'"><q-input v-model="expoEditor.starts_at" outlined label="Inicio (ISO) *" /><q-input v-model="expoEditor.ends_at" outlined label="Cierre (ISO) *" /><q-select v-model="expoEditor.publication_status" :options="statuses.filter(x=>x.value!=='all')" emit-value map-options outlined label="Publicación" /><q-banner dense class="admin-note">La participación se abre o cierra desde las acciones del evento para que el servidor valide el cambio.</q-banner></template>
      <template v-else><q-select v-model="expoEditor.event_id" :options="data.events.map(x=>({label:x.title,value:x.id}))" emit-value map-options outlined label="Evento *" /><q-select v-model="expoEditor.difficulty" :options="['easy','medium','hard']" outlined label="Dificultad" /><q-input v-model.number="expoEditor.version" type="number" min="1" outlined label="Versión" /><q-input v-model.number="expoEditor.duration_seconds" type="number" outlined label="Duración (segundos)" /><q-input v-model.number="expoEditor.points_per_correct" type="number" outlined label="Puntos por acierto" /><q-input v-model.number="expoEditor.max_attempts" type="number" outlined label="Intentos" /><q-input v-model.number="expoEditor.question_count" type="number" outlined label="Preguntas por partida" /><q-input v-model.number="expoEditor.reconnect_grace_seconds" type="number" outlined label="Gracia de reconexión (segundos)" /><q-select v-model="expoEditor.publication_status" :options="statuses.filter(x=>x.value!=='all')" emit-value map-options outlined label="Publicación" /><q-banner dense class="admin-note">Las nuevas partidas se habilitan desde la tarjeta del desafío, luego de validar evento, publicación y banco.</q-banner><q-banner v-if="expoEditor.frozen_at" class="admin-frozen">Este desafío está congelado. Solo podés cambiar título, descripción, publicación o habilitación; para reglas/preguntas creá otra versión.</q-banner></template>
    </q-card-section><q-card-actions align="right"><q-btn flat no-caps label="Cancelar" v-close-popup /><q-btn unelevated no-caps color="primary" label="Guardar" :loading="saving" @click="saveExpo" /></q-card-actions></q-card></q-dialog>

    <q-dialog v-model="bankEditorOpen"><q-card class="admin-dialog"><q-card-section><h2>Pregunta del desafío</h2></q-card-section><q-card-section class="admin-form"><q-input v-model="bankEditor.id" outlined label="ID *" /><q-input v-model.number="bankEditor.position" type="number" min="1" outlined label="Orden *" /><q-input v-model="bankEditor.prompt" type="textarea" outlined label="Pregunta *" /><div v-for="(o,i) in bankEditor.options" :key="i" class="admin-option-editor"><q-input v-model="o.id" outlined dense label="ID opción" /><q-input v-model="o.label" outlined dense label="Texto" /><q-radio v-model="bankEditor.correct_option_id" :val="o.id" label="Correcta" /><q-btn flat round dense icon="close" :disable="bankEditor.options.length<=2" @click="removeBankOption(i)" /></div><q-btn flat no-caps color="primary" icon="add" label="Agregar opción" @click="addBankOption" /></q-card-section><q-card-actions align="right"><q-btn flat no-caps label="Cancelar" v-close-popup /><q-btn unelevated no-caps color="primary" label="Guardar" :loading="saving" @click="saveBankQuestion" /></q-card-actions></q-card></q-dialog>
  </q-page>
</template>
