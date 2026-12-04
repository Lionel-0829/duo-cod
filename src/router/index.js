import { createRouter, createWebHashHistory } from 'vue-router'
import MainLayout from '../layouts/MainLayout.vue'
import HomePage from '../pages/HomePage.vue'
import CoursesPage from '../pages/CoursesPage.vue'
import PracticePage from '../pages/PracticePage.vue'
import PlaceholderPage from '../pages/PlaceholderPage.vue'
import CoursePage from '../pages/CoursePage.vue'
import LessonsPage from '../pages/LessonsPage.vue'
import UnitPage from '../pages/UnitPage.vue'
import LessonPage from '../pages/LessonPage.vue'
import ProfilePage from '../pages/ProfilePage.vue'
import AccessPage from '../pages/AccessPage.vue'
import ConvertGuestPage from '../pages/ConvertGuestPage.vue'
import PasswordRecoveryPage from '../pages/PasswordRecoveryPage.vue'
import ResetPasswordPage from '../pages/ResetPasswordPage.vue'
import AuthCallbackPage from '../pages/AuthCallbackPage.vue'
import ExpoPage from '../pages/ExpoPage.vue'
import ExpoGamePage from '../pages/ExpoGamePage.vue'
import ExpoRankingPage from '../pages/ExpoRankingPage.vue'
import AdminPage from '../pages/AdminPage.vue'
import { initializeAuth, isAuthenticated, isAdminUser } from '../stores/auth.js'

const routes = [{
  path: '/', component: MainLayout,
  children: [
    { path: '', name: 'home', component: HomePage, meta: { title: 'Inicio' } },
    { path: 'cursos', name: 'courses', component: CoursesPage, meta: { title: 'Cursos y tutoriales' } },
    { path: 'cursos/:courseId', name: 'course', component: CoursePage, props: true, meta: { title: 'Recorrido del curso' } },
    { path: 'cursos/:courseId/unidades/:unitId', name: 'course-unit', component: UnitPage, props: true, meta: { title: 'Unidad del curso', learning: true } },
    { path: 'cursos/:courseId/unidades/:unitId/lecciones/:lessonId', name: 'course-lesson', component: LessonPage, props: true, meta: { title: 'Lección del curso', learning: true } },
    { path: 'cursos/:courseId/unidades/:unitId/lecciones/:lessonId/actividades', name: 'course-exercise', component: PracticePage,
      props: route => ({ courseId: route.params.courseId, unitId: route.params.unitId, lessonId: route.params.lessonId }),
      meta: { title: 'Ejercicios del curso', learning: true, requiresAuth: true } },
    { path: 'cursos/:courseId/actividades', name: 'practice', component: PracticePage, props: true,
      meta: { title: 'Actividades introductorias', requiresAuth: true } },
    { path: 'lecciones', name: 'lessons', component: LessonsPage, meta: { title: 'Unidades y lecciones' } },
    { path: 'perfil', name: 'profile', component: ProfilePage, meta: { title: 'Perfil', requiresAuth: true } },
    { path: 'expo', name: 'expo', component: ExpoPage, meta: { title: 'Expo Técnica 2026' } },
    { path: 'expo/ranking/:eventId', name: 'expo-ranking', component: ExpoRankingPage, props: true, meta: { title: 'Ranking en vivo' } },
    { path: 'expo/desafios/:challengeId/partidas/:gameId', name: 'expo-game', component: ExpoGamePage, props: true,
      meta: { title: 'Desafío Expo', requiresAuth: true } },
    { path: 'admin', name: 'admin', component: AdminPage, meta: { title: 'Administración', requiresAuth: true, requiresAdmin: true } },
    { path: 'acceso', name: 'access', component: AccessPage, meta: { title: 'Acceso' } },
    { path: 'auth/convertir', name: 'auth-convert', component: ConvertGuestPage, meta: { title: 'Convertir invitado', requiresAuth: true } },
    { path: 'auth/recuperar', name: 'auth-recover', component: PasswordRecoveryPage, meta: { title: 'Recuperar acceso' } },
    { path: 'auth/restablecer', name: 'auth-reset', component: ResetPasswordPage, meta: { title: 'Nueva contraseña' } },
    { path: 'auth/callback', name: 'auth-callback', component: AuthCallbackPage, meta: { title: 'Confirmando acceso' } },
    {
      path: ':pathMatch(.*)*', name: 'not-found', component: PlaceholderPage, meta: { title: 'Página no encontrada' },
      props: { title: 'Este camino todavía no existe', description: 'La dirección no corresponde a una página de Duo Cod. Volvé al catálogo para seguir explorando.', notFound: true }
    }
  ]
}]

const router = createRouter({
  history: createWebHashHistory(), routes,
  scrollBehavior: (to, from, saved) => {
    const practice = r => ['practice', 'course-exercise'].includes(r.name)
    if (practice(to) || practice(from)) return false
    return saved || { top: 0 }
  }
})

router.beforeEach(async to => {
  await initializeAuth()
  if (to.meta.requiresAuth && !isAuthenticated.value) {
    return { name: 'access', query: { redirect: to.fullPath } }
  }
  if (to.meta.requiresAdmin && !isAdminUser.value) return { name: 'home' }
  return true
})

router.afterEach((to) => {
  document.title = (to.meta.title || 'Aprendé a programar') + ' | Duo Cod'
})
export default router
