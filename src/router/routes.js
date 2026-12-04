const routes = [
  {
    path: '/',
    component: () => import('@/layouts/MainLayout.vue'),
    children: [
      { path: '', name: 'inicio', component: () => import('@/pages/IndexPage.vue') },
      {
        path: 'login',
        name: 'login',
        component: () => import('@/pages/AuthPage.vue'),
        meta: { guestOnly: true, mode: 'login' },
      },
      {
        path: 'auth/callback',
        name: 'auth-callback',
        component: () => import('@/pages/AuthCallbackPage.vue'),
      },
      {
        path: 'registro',
        name: 'registro',
        component: () => import('@/pages/AuthPage.vue'),
        meta: { guestOnly: true, mode: 'registro' },
      },
      {
        path: 'recuperar',
        name: 'recuperar',
        component: () => import('@/pages/AuthPage.vue'),
        meta: { guestOnly: true, mode: 'recuperar' },
      },
      {
        path: 'restablecer',
        name: 'restablecer',
        component: () => import('@/pages/AuthPage.vue'),
        meta: { requiresAuth: true, mode: 'restablecer' },
      },
      { path: 'cursos', name: 'cursos', component: () => import('@/pages/CursosPage.vue') },
      { path: 'cursos/:slug', name: 'curso', component: () => import('@/pages/CursoPage.vue') },
      { path: 'unidades/:id', name: 'unidad', component: () => import('@/pages/UnidadPage.vue') },
      {
        path: 'lecciones/:id',
        name: 'leccion',
        component: () => import('@/pages/LeccionPage.vue'),
      },
      {
        path: 'perfil',
        name: 'perfil',
        component: () => import('@/pages/PerfilPage.vue'),
        meta: { requiresAuth: true },
      },
      {
        path: 'usuarios/:id',
        name: 'perfil-publico',
        component: () => import('@/pages/PerfilPublicoPage.vue'),
      },
      {
        path: 'clasificacion',
        name: 'clasificacion',
        component: () => import('@/pages/ClasificacionPage.vue'),
      },
      {
        path: 'panel',
        name: 'panel',
        component: () => import('@/pages/PanelUsuario.vue'),
        meta: { requiresAuth: true },
      },
      {
        path: 'admin',
        name: 'admin',
        component: () => import('@/pages/AdminPage.vue'),
        meta: { requiresAuth: true, requiresAdmin: true },
      },
      { path: 'qbasic', redirect: '/cursos/qbasic' },
      { path: 'javascript', redirect: '/cursos/javascript' },
      { path: 'qbasic/nivel/:nivel', redirect: (to) => `/cursos/qbasic?nivel=${to.params.nivel}` },
      {
        path: 'javascript/nivel/:nivel',
        redirect: (to) => `/cursos/javascript?nivel=${to.params.nivel}`,
      },
      { path: 'qbasic/leccion/:id', redirect: (to) => `/lecciones/${to.params.id}` },
      { path: 'javascript/leccion/:id', redirect: (to) => `/lecciones/${to.params.id}` },
    ],
  },
  { path: '/:catchAll(.*)*', component: () => import('@/pages/ErrorNotFound.vue') },
]

export default routes
