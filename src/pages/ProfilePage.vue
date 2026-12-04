<script setup>
import { computed, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import { getCourses } from '../services/contentRepository.js'
import { useContent } from '../composables/useContent.js'
import ContentState from '../components/ContentState.vue'
import { profileStats, attemptPassed } from '../domain/profile.js'
import { userProfile, userStats, canSaveProfile, profileSyncState, updateIdentity, synchronizeProfile } from '../stores/userProfile.js'
import { accountEmail, isAnonymousUser, logoutAccount, publicHandle, refreshOwnProfile } from '../stores/auth.js'

const router = useRouter()
const { data, loading, error, retry } = useContent(() => [], getCourses)
const courses = computed(() => data.value || [])
const name = ref(userProfile.value.name)
const avatar = ref(userProfile.value.avatar)
const saved = ref(false)
const saveError = ref('')
const showLogout = ref(false)
const logoutError = ref('')
const avatars = [{ value: 'code', label: 'Código' }, { value: 'rocket_launch', label: 'Cohete' }, { value: 'pets', label: 'Huella' }, { value: 'psychology', label: 'Ideas' }]
const technologies = computed(() => courses.value.map(course => ({ ...course, stats: profileStats(userProfile.value.attempts.filter(a => a.courseId === course.id)) })))
const history = computed(() => userProfile.value.attempts.filter(a => a.status !== 'active' && a.answers.length).slice(-8).reverse())
const lastAttempt = computed(() => history.value[0] || null)
const completedCount = computed(() => userProfile.value.completedLessons.length)
const pendingCount = computed(() => userProfile.value.attempts.filter(a => a.status === 'active').length)

watch(() => userProfile.value.name, value => { name.value = value })
watch(() => userProfile.value.avatar, value => { avatar.value = value })

async function save () {
  saveError.value = ''
  const alias = name.value.trim()
  if (!/^[A-Za-z0-9_]{3,20}$/.test(alias)) {
    saveError.value = 'El alias debe tener entre 3 y 20 caracteres y usar solo letras, números o guion bajo.'
    return
  }
  updateIdentity(alias, avatar.value)
  const synced = await synchronizeProfile()
  saved.value = true
  if (!synced) saveError.value = 'El cambio quedó guardado en este dispositivo, pero no pudimos sincronizarlo todavía.'
  await refreshOwnProfile().catch(() => {})
}

async function logout () {
  logoutError.value = ''
  try {
    await logoutAccount()
    showLogout.value = false
    await router.replace('/acceso')
  } catch (e) { logoutError.value = e?.message || 'No se pudo cerrar la sesión.' }
}
</script>

<template>
  <q-page tabindex="-1" class="page-bg">
    <section class="container profile-container">
      <div class="profile-topline"><span class="eyebrow section-kicker">TU CAMINO EN DUO COD</span><span class="local-profile-label"><q-icon :name="isAnonymousUser ? 'person_outline' : 'verified_user'" /> {{ isAnonymousUser ? 'Invitado autenticado' : 'Cuenta permanente' }}</span></div>
      <h1>Tu perfil</h1>
      <p class="lead">Cada respuesta cuenta. Tu contenido publicado es común para todos; este avance pertenece solamente a tu identidad.</p>

      <q-card flat bordered class="profile-identity">
        <div class="profile-avatar"><q-icon :name="userProfile.avatar" size="42px" /></div>
        <div class="profile-name"><h2>{{ publicHandle }}</h2><p>{{ userStats.title }} · Nivel {{ userStats.level }}<template v-if="accountEmail"> · {{ accountEmail }}</template></p></div>
        <q-btn unelevated no-caps color="primary" label="Seguir practicando" icon-right="arrow_forward" to="/cursos" />
        <div class="level-track"><div><strong>{{ userStats.xp }} XP acumulados</strong><span>{{ userStats.nextLevelXp }} XP para el nivel {{ userStats.level + 1 }}</span></div><q-linear-progress rounded size="10px" :value="userStats.levelProgress / 100" color="primary" track-color="grey-3" aria-label="Avance hacia el próximo nivel" /><p>+10 XP por respuesta correcta · Un nivel cada 100 XP</p></div>
      </q-card>

      <q-banner v-if="isAnonymousUser" rounded class="auth-warning profile-auth-warning">
        <q-icon name="warning_amber" /> Esta identidad depende de la sesión guardada en este dispositivo. Si cerrás sesión, borrás los datos de la app o cambiás de dispositivo, podrías no poder recuperar este historial.
        <template #action><q-btn flat no-caps color="primary" label="Convertir en cuenta" to="/auth/convertir" /></template>
      </q-banner>

      <div class="profile-stats">
        <q-card flat bordered class="stat-card"><q-icon name="insights" /><span>Habilidad</span><strong data-testid="skill">{{ userStats.skill === null ? 'Sin datos' : userStats.skill + '%' }}</strong><p>{{ userStats.correct }} aciertos de {{ userStats.answered }} respuestas</p></q-card>
        <q-card flat bordered class="stat-card stat-streak"><q-icon name="local_fire_department" /><span>Racha actual</span><strong data-testid="streak">{{ userStats.streak }}</strong><p>Prácticas seguidas con más del 40 %</p></q-card>
        <q-card flat bordered class="stat-card"><q-icon name="emoji_events" /><span>Mejor racha</span><strong>{{ userStats.bestStreak }}</strong><p>{{ userStats.completed }} prácticas terminadas</p></q-card>
      </div>

      <div class="profile-columns">
        <section class="profile-panel" aria-labelledby="skills-title"><h2 id="skills-title">Tus habilidades por tecnología</h2>
          <ContentState :loading="loading" :error="error" @retry="retry" />
          <div v-for="course in technologies" :key="course.id" class="technology-skill"><div><strong>{{ course.name }}</strong><span>{{ course.stats.skill === null ? 'Por descubrir' : course.stats.skill + '%' }}</span></div><q-linear-progress rounded size="7px" :value="(course.stats.skill || 0) / 100" color="primary" track-color="grey-3" :aria-label="course.name + ': ' + (course.stats.skill === null ? 'sin respuestas' : course.stats.skill + '% de aciertos')" /><p>{{ course.stats.correct }} de {{ course.stats.answered }} respuestas correctas</p></div>
        </section>
        <div>
          <section class="profile-panel"><h2>Hacé tuyo el perfil</h2><form @submit.prevent="save">
            <q-input v-model="name" outlined label="Alias visible" maxlength="20" counter hint="3 a 20 caracteres: letras, números o _" @update:model-value="saved = false" />
            <p class="profile-public-note"><q-icon name="visibility" /> Se mostrará como <strong>{{ publicHandle }}</strong>. El código permite distinguir alias repetidos.</p>
            <fieldset class="avatar-picker"><legend>Elegí tu avatar</legend><q-btn v-for="item in avatars" :key="item.value" flat :icon="item.value" :aria-label="item.label" :aria-pressed="avatar === item.value" :class="{ 'avatar-selected': avatar === item.value }" @click="avatar = item.value; saved = false" /></fieldset>
            <q-btn type="submit" unelevated no-caps color="primary" label="Guardar perfil" /><p v-if="saved" role="status" class="profile-save-message">{{ profileSyncState === 'synced' ? 'Perfil guardado y sincronizado con tu identidad.' : 'Perfil guardado en este dispositivo.' }}</p><p v-if="saveError" role="alert" class="auth-error">{{ saveError }}</p>
          </form></section>
          <section class="profile-panel profile-rules"><h2>Cómo crece tu progreso</h2><p><strong>Habilidad:</strong> aciertos ÷ respuestas × 100. Todos los intentos cuentan: los errores bajan el porcentaje y los aciertos lo recuperan.</p><p><strong>Racha:</strong> terminá con más del 40 % de aciertos para sumar una práctica. Si terminás con 40 % o menos, o abandonás después de responder, la racha vuelve a cero.</p><p><strong>Nivel:</strong> cada acierto suma 10 XP. Los errores no quitan XP. Para desbloquear la siguiente lección necesitás terminar la anterior.</p></section>
          <section class="profile-panel"><h2>Cuenta y privacidad</h2><p><strong>Público:</strong> alias y código visible.</p><p><strong>Privado:</strong> correo, identificador interno, sesión e historial. Las políticas RLS limitan cada fila a su propietario.</p><p><strong>Contraseña:</strong> no se almacena en tablas propias de Duo Cod; la administra Supabase Auth.</p><q-btn outline no-caps color="negative" label="Cerrar sesión" icon="logout" @click="showLogout = true" /></section>
        </div>
      </div>

      <section class="profile-panel"><h2>Mi progreso</h2>
        <p><strong>{{ completedCount }} lecciones completadas.</strong> Las restantes están pendientes o bloqueadas según el recorrido publicado.</p>
        <p v-if="lastAttempt"><strong>Último intento:</strong> {{ lastAttempt.title }} · {{ lastAttempt.answers.filter(a => a.isCorrect).length }}/{{ lastAttempt.total }} aciertos · {{ lastAttempt.status === 'completed' ? 'Finalizado' : 'Interrumpido' }}.</p>
        <p v-if="pendingCount" role="status">{{ pendingCount }} intento(s) sin finalizar en el servidor. Si saliste sin conexión, el último cambio puede estar pendiente; iniciá una nueva práctica cuando recuperes la conexión.</p>
      </section>
      <section class="profile-panel"><h2>Historial de intentos anteriores</h2><p v-if="!history.length">Tu historia empieza con la primera práctica. Elegí una tecnología y animate a probar.</p>
        <ul v-else class="profile-history"><li v-for="attempt in history" :key="attempt.id"><q-icon :name="attempt.status === 'abandoned' ? 'pause_circle_outline' : attemptPassed(attempt) ? 'check_circle' : 'replay'" /><div><strong>{{ attempt.title }}</strong><p>{{ attempt.answers.filter(a => a.isCorrect).length }}/{{ attempt.total }} aciertos · {{ attempt.status === 'abandoned' ? 'Interrumpida' : attemptPassed(attempt) ? 'Sumó a la racha' : 'Racha reiniciada' }}</p></div></li></ul>
      </section>
      <p class="profile-storage-note" role="status"><q-icon name="info_outline" /> {{ canSaveProfile ? (profileSyncState === 'error' ? 'Hay cambios guardados localmente que todavía no pudieron sincronizarse. Se volverán a intentar con una sesión válida y conexión.' : 'Los resultados oficiales son los confirmados por Supabase; se conserva una copia local de presentación.') : 'El dispositivo no permite guardar la copia local; la continuidad dependerá de la sincronización con Supabase.' }}</p>
    </section>

    <q-dialog v-model="showLogout">
      <q-card class="logout-dialog"><q-card-section><h2>¿Cerrar sesión?</h2><p v-if="isAnonymousUser"><strong>Tu sesión es de invitado.</strong> Si la cerrás, podrías no poder volver a acceder a esta identidad ni a su historial. Convertí la cuenta antes si querés conservar el acceso.</p><p v-else>Se cerrará únicamente la sesión de este dispositivo.</p><p v-if="logoutError" class="auth-error" role="alert">{{ logoutError }}</p></q-card-section><q-card-actions align="right"><q-btn flat no-caps label="Cancelar" v-close-popup /><q-btn v-if="isAnonymousUser" flat no-caps color="primary" label="Convertir primero" to="/auth/convertir" v-close-popup /><q-btn unelevated no-caps color="negative" label="Cerrar sesión" @click="logout" /></q-card-actions></q-card>
    </q-dialog>
  </q-page>
</template>
