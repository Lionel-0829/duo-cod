# Duo Cod

**Aprendé a programar, paso a paso.** Aplicación educativa en Vue 3 y Quasar.

- Integrante: Joaquín Villalva.
- Materia: Aplicaciones Móviles. Docente: Aragón Lautaro.

## Etapa 3: Supabase

El contenido se obtiene desde Supabase mediante un repositorio asíncrono central.
Los componentes muestran carga, errores con reintento, catálogos vacíos y contenido
no encontrado. La corrección de práctica se ejecuta mediante una función SQL del
servidor; el navegador no descarga las soluciones antes de responder.

**Estado de conexión:** la integración está implementada y verificada localmente.
La creación del proyecto remoto y la aceptación contra Supabase Cloud requieren
conectar la cuenta del equipo. No hay un proyecto remoto creado desde esta sesión.

La carga inicial contiene dos cursos: QBasic (tres unidades y cinco lecciones) y JavaScript (cinco unidades y diez lecciones). En total son ocho unidades, quince lecciones, cincuenta y ocho preguntas, ciento setenta y cuatro opciones y cincuenta y ocho soluciones privadas. Todas las unidades se publican inicialmente. Las respuestas correctas permanecen en el esquema `private` de Supabase.

[Documentación y puesta en marcha de Supabase](docs/supabase/README.md).

## Instalación

Requiere Node.js 22 o posterior compatible con las dependencias del lockfile.

1. Crear un proyecto Supabase nuevo y ejecutar `supabase/DUOCOD_INSTALACION_COMPLETA.sql` desde SQL Editor. Ver [los pasos detallados](docs/supabase/README.md).
2. Copiar `.env.example` a `.env` y completar `SUPABASE_URL` y `SUPABASE_PUBLISHABLE_KEY` con los datos públicos del proyecto. No usar claves secretas.
3. Instalar dependencias e iniciar la aplicación:

```bash
npm ci
npm run dev
```

En PowerShell, usar `npm.cmd` si npm.ps1 está bloqueado. Después registrá la cuenta que será administradora y ejecutá `supabase/PRIMER_ADMINISTRADOR.sql` reemplazando `CORREO_DEL_ADMIN` por el correo de esa cuenta. Para un puerto fijo:

```bash
npm run dev -- --hostname 127.0.0.1 --port 9000
```

```bash
npm run build
npm test
npm run test:e2e
```

El build genera `dist/spa`; servir por HTTP. Se conservan las rutas hash:
`/#/cursos/:courseId/unidades/:unitId/lecciones/:lessonId`, con `/actividades`
para resolver la lección. También existen Inicio, Cursos, Lecciones y Perfil.

Las pruebas de navegador usan Edge y Chrome instalados (escritorio y viewport
móvil). Se pueden ejecutar con otro canal instalado mediante
`PLAYWRIGHT_CHANNEL`. Usan PostgreSQL local en memoria y un adaptador HTTP de
prueba; no consumen un proyecto remoto ni modifican datos reales. No mantener
otros servidores en los puertos 9000 y 54329 al ejecutarlas.

## Modelo y seguridad

- [Diagrama entidad-relación](docs/supabase/modelo.md) y [SVG](docs/supabase/modelo.svg).
- [Diccionario de datos](docs/supabase/diccionario.md).
- [SQL completo de instalación para un proyecto nuevo](supabase/DUOCOD_INSTALACION_COMPLETA.sql).
- [SQL para asignar el primer administrador](supabase/PRIMER_ADMINISTRADOR.sql).
- [Migraciones SQL individuales](supabase/migrations/).
- [SQL: carga inicial](supabase/seed.sql).
- [SQL: verificaciones administrativas](supabase/verify.sql).
- [Ejemplo de variables de entorno](.env.example).
- [Registro de pruebas, correcciones y aceptación remota pendiente](docs/supabase/pruebas.md).

Cinco tablas públicas contienen cursos, unidades, lecciones, preguntas y opciones.
`private.solutions` contiene una solución por pregunta y su explicación. Las FK
impiden contenidos huérfanos y soluciones de otra pregunta. Se usa `position`
para ordenar y RLS para consultar exclusivamente contenido publicado. No se
conceden permisos de escritura a visitantes.

La RPC `check_practice_answer` valida disponibilidad y pertenencia de la opción,
y devuelve corrección y explicación. El panel administrativo permite gestionar cursos, unidades, lecciones, preguntas, opciones y soluciones privadas. La competencia Expo conserva sus propios intentos verificados y ranking, separados de las prácticas de los cursos.

## Progreso personal

El perfil y el avance se vinculan ahora con la identidad de Supabase Auth. La aplicación conserva una copia local por `auth.uid()` para responder con fluidez y sincroniza alias, intentos, respuestas y progreso de lecciones con las tablas protegidas por RLS. Completar una lección habilita la siguiente aunque haya errores; el mejor porcentaje nunca baja. Cada acierto suma 10 XP, cada 100 XP un nivel y la racha cuenta prácticas terminadas con más del 40 % de aciertos.

El contenido publicado sigue siendo compartido y separado del progreso individual. Un invitado tiene un UUID propio y puede convertir esa misma identidad en cuenta permanente. Al cambiar desde un invitado a una cuenta existente no se fusionan historiales automáticamente.

## Organización

- `src/services/supabase.js`: cliente único, sesión persistente y configuración pública.
- `src/services/authService.js` y `src/stores/auth.js`: invitado, registro, login, conversión, recuperación y restauración de sesión.
- `src/services/profileRepository.js`: lectura/sincronización del perfil y progreso propios.
- `src/services/contentRepository.js`: consultas, relaciones y RPC.
- `src/composables/useContent.js`: carga, error, reintento y descarte de respuestas antiguas.
- `src/pages/`, `src/components/`, `src/layouts/`: interfaz Vue/Quasar.
- `src/domain/`, `src/stores/`: progreso y perfil personal.
- `supabase/`: migración reproducible, seed y verificación.
- `tests/`: pruebas vigentes de base de datos, repositorio, lógica y navegadores.
- `tests/fixtures/legacy/`: contenido anterior, usado solo para generar el seed.
- `tests/legacy-unit/`, `tests/legacy-e2e/`: pruebas históricas de la fuente local,
  fuera de las suites vigentes.

`npm run db:seed:generate` regenera el seed desde los archivos archivados.
No sobrescribe contenidos remotos. Para nuevas ediciones reproducibles crear
migraciones o exportaciones, además de editar desde Supabase.

## Documentación anterior

Los documentos de etapas anteriores se conservan como antecedentes. Las reglas
de contenido, seguridad y acceso actuales están en `docs/supabase/`.

- [Análisis y usuarios](docs/analisis.md).
- [Identidad visual](docs/diseno.md).
- [Identidad visual y recursos SVG](docs/identidad/README.md).
- [Wireframes](docs/wireframes/cursos.svg).
- [Perfil y actividades locales](docs/perfil-y-actividades.md).

## Etapa 4: Auth, perfiles y progreso

Se agregó autenticación con Supabase Auth: acceso como invitado con identidad anónima propia, registro e inicio de sesión por correo/contraseña, recuperación, cierre de sesión, conversión de invitado a cuenta permanente y restauración de sesión. Perfil y progreso pasan a vincularse con `auth.uid()` y quedan protegidos por RLS; el rol público `anon` no recibe acceso a esas tablas.

El alias visible admite 3–20 letras, números o `_`; `public_code` distingue alias repetidos. Las contraseñas nunca se guardan en tablas propias. Si un invitado entra a una cuenta existente, la primera versión no fusiona historiales automáticamente.

Aplicar después de la migración de contenido: `supabase/migrations/202611110001_auth_profiles_progress.sql`. Configurar Anonymous Sign-Ins, Manual Linking, correo y Redirect URLs en Auth. Ver [guía de autenticación](docs/supabase/auth.md).

La aceptación remota y la prueba de enlaces dentro de APK permanecen pendientes hasta conectar el proyecto Supabase real y compilar/configurar el contenedor móvil.

## Etapa Expo: competencia oficial

Se agregó **Expo Técnica 2026 → Desafío Fundamentos Web**. La competencia utiliza un banco privado diferente del de práctica, partidas identificadas y propiedad por `auth.uid()`, diez preguntas, ocho minutos, 100 puntos por acierto y dos intentos máximos. El ranking toma únicamente el mejor intento válido; en empate usa menor tiempo medido por servidor y luego finalización más temprana.

El cliente nunca envía puntajes oficiales ni correcciones. Las RPC validan partida, pregunta, opción, vigencia y duplicados; PostgreSQL calcula el resultado y la duración. Las partidas incompletas o vencidas quedan en el historial pero no rankean. Ver [documentación de Expo](docs/supabase/expo-competencia.md) y aplicar `supabase/migrations/202611110003_expo_competition.sql` después de las migraciones anteriores.

## Ranking público y administración

- Ranking para la pantalla de Expo: `/#/expo/ranking/expo-tecnica-2026`
- Panel administrativo: `/#/admin` (requiere miembro en `private.admin_members`)
- Especificación: `docs/supabase/ranking-publico-admin.md`
- Respaldo y recuperación: `docs/supabase/backup-recuperacion.md`


## Administración de contenidos y Expo

La ruta `/#/admin` requiere una sesión autenticada y permiso administrativo validado en Supabase. Permite administrar cursos, unidades, lecciones, preguntas, opciones, soluciones privadas, eventos y desafíos. Las reglas y bancos competitivos quedan congelados cuando existen partidas; los cambios posteriores se realizan creando una nueva versión.

Ver [administración de contenidos](docs/supabase/administracion-contenidos.md) y [respaldo/recuperación](docs/supabase/backup-recuperacion.md).
