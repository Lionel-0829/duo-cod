-- Ejecutar como administrador después de la carga y antes de publicar cambios.
-- Resultado esperado: cero filas en cada consulta de inconsistencias.

-- Lecciones publicadas sin tres preguntas publicadas como mínimo.
select l.id, count(q.id) as published_questions
from public.lessons l
left join public.questions q on q.lesson_id = l.id and q.publication_status = 'published'
where l.publication_status = 'published'
group by l.id having count(q.id) < 3;

-- Preguntas publicadas incompletas: dos opciones como mínimo y una solución.
select q.id
from public.questions q
left join public.answer_options o on o.question_id = q.id
left join private.solutions s on s.question_id = q.id
where q.publication_status = 'published'
group by q.id, s.question_id
having count(o.id) < 2 or s.question_id is null;

-- Unidades anunciadas como disponibles sin lecciones publicadas.
select u.id from public.units u
where u.is_available and u.publication_status = 'published'
and not exists (select 1 from public.lessons l where l.unit_id = u.id and l.publication_status = 'published');

-- RLS: las seis tablas deben mostrar true.
select n.nspname as schema, c.relname as table_name, c.relrowsecurity as rls_enabled
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where (n.nspname = 'public' and c.relname in ('courses', 'units', 'lessons', 'questions', 'answer_options'))
or (n.nspname = 'private' and c.relname = 'solutions');

-- Verificación pública de permisos dentro de una transacción sin escrituras.
begin;
set local role anon;
select has_table_privilege(current_user, 'public.courses', 'SELECT') as can_read,
  has_table_privilege(current_user, 'public.courses', 'INSERT') as can_insert,
  has_table_privilege(current_user, 'public.courses', 'UPDATE') as can_update,
  has_table_privilege(current_user, 'public.courses', 'DELETE') as can_delete,
  has_schema_privilege(current_user, 'private', 'USAGE') as can_access_solutions;
-- Esperado: true, false, false, false, false.
select * from public.check_practice_answer('js-let', 'js-let-op-2');
-- Esperado: true y su explicación.
rollback;

-- Etapa 4: perfiles y progreso. Ejecutar después de 202611110001_auth_profiles_progress.sql.
select n.nspname as schema, c.relname as table_name, c.relrowsecurity as rls_enabled
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relname in ('profiles', 'practice_attempts', 'practice_answers', 'lesson_progress');
-- Esperado: cuatro filas y rls_enabled = true.

select grantee, table_name, privilege_type
from information_schema.role_table_grants
where table_schema = 'public'
  and table_name in ('profiles', 'practice_attempts', 'practice_answers', 'lesson_progress')
  and grantee in ('anon', 'authenticated')
order by table_name, grantee, privilege_type;
-- Esperado: authenticated con SELECT/INSERT/UPDATE; anon sin permisos.

select count(*) filter (where p.user_id is null) as auth_users_without_profile
from auth.users u left join public.profiles p on p.user_id = u.id;
-- Esperado: 0. Cada identidad de Auth debe tener un perfil vinculado.

-- Etapa Expo: ejecutar después de 202611110003_expo_competition.sql.
select e.id, c.id as challenge_id, c.question_count, c.duration_seconds,
  c.points_per_correct, c.max_attempts, c.reconnect_grace_seconds
from public.expo_events e join public.expo_challenges c on c.event_id=e.id
where e.id='expo-tecnica-2026' and c.id='expo-web-2026';
-- Esperado: 10 preguntas, 480 segundos, 100 puntos, 2 intentos y 90 segundos de gracia.

select q.challenge_id, count(*) as questions,
  count(*) filter (where s.correct_option_id is not null) as solved
from private.expo_questions q
left join private.expo_solutions s on s.question_id=q.id
where q.challenge_id='expo-web-2026'
group by q.challenge_id;
-- Esperado: questions=10 y solved=10.

select q.id, count(o.id) as options
from private.expo_questions q left join private.expo_options o on o.question_id=q.id
where q.challenge_id='expo-web-2026'
group by q.id having count(o.id) < 2;
-- Esperado: cero filas.

select n.nspname as schema, c.relname as table_name, c.relrowsecurity as rls_enabled
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where (n.nspname='public' and c.relname in ('expo_events','expo_challenges','expo_games','expo_game_questions','expo_game_answers'))
   or (n.nspname='private' and c.relname in ('expo_questions','expo_options','expo_solutions','expo_game_answer_results'));
-- Esperado: nueve filas, todas con rls_enabled=true.

select grantee, table_name, privilege_type
from information_schema.role_table_grants
where table_schema='public'
  and table_name in ('expo_games','expo_game_questions','expo_game_answers')
  and grantee in ('anon','authenticated')
order by table_name,grantee,privilege_type;
-- Esperado: authenticated únicamente con SELECT; anon sin permisos sobre partidas.

select game_id, question_id, count(*)
from public.expo_game_answers
group by game_id, question_id having count(*) > 1;
-- Esperado: cero filas; la PK impide duplicados.

select id, score_points, correct_count, points_per_correct
from public.expo_games
where score_points <> correct_count * points_per_correct;
-- Esperado: cero filas.

-- Etapa 7: ranking público y administración.
select event_id,challenge_id,challenge,position,alias,score
from public.expo_public_ranking
order by challenge_id,position;
-- Debe contener únicamente datos públicos mínimos. No existe user_id/email/game_id/respuestas.

select * from public.get_public_expo_ranking('expo-tecnica-2026');
-- Debe coincidir con la clasificación oficial del evento.

select schemaname,tablename
from pg_publication_tables
where pubname='supabase_realtime' and schemaname='public' and tablename='expo_public_ranking';
-- Esperado: una fila. No agregar expo_games a Realtime para el ranking público.

select column_name
from information_schema.columns
where table_schema='public' and table_name='expo_public_ranking'
  and column_name in ('user_id','email','password','game_id','selected_option_id');
-- Esperado: cero filas.

select id,participation_status,publication_status from public.expo_events;
select id,event_id,version,participation_enabled,frozen_at,publication_status from public.expo_challenges;
-- Un desafío con partidas existentes debe tener frozen_at y no aceptar cambios de reglas.

select q.id
from public.questions q
where q.publication_status='published' and (
  (select count(*) from public.answer_options o where o.question_id=q.id)<2
  or not exists(select 1 from private.solutions s where s.question_id=q.id)
);
-- Esperado: cero filas.

select l.id
from public.lessons l
where l.publication_status='published' and not exists(
  select 1 from public.questions q where q.lesson_id=l.id and q.publication_status='published'
);
-- Esperado: cero filas.

-- Para comprobar permisos de administrador, usar dos sesiones reales distintas:
-- 1) usuario común: public.is_codepath_admin() = false y RPC admin_* rechazadas.
-- 2) miembro de private.admin_members: true y operaciones permitidas.

-- ETAPA ADMIN: estas funciones deben existir después de 202611110005.
select p.proname
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname='public'
  and p.proname in (
    'is_codepath_admin',
    'admin_set_member',
    'admin_set_event_participation',
    'admin_set_challenge_participation',
    'admin_clone_expo_challenge'
  )
order by p.proname;

-- No debe existir SELECT público/autenticado directo sobre soluciones privadas.
select grantee, privilege_type
from information_schema.role_table_grants
where table_schema='private' and table_name in ('solutions','expo_solutions')
  and grantee in ('anon','authenticated') and privilege_type='SELECT';
-- Resultado esperado: 0 filas.

-- Los desafíos con partidas deben estar congelados.
select c.id,c.version,c.frozen_at,count(g.id) as games
from public.expo_challenges c
join public.expo_games g on g.challenge_id=c.id
group by c.id,c.version,c.frozen_at
having c.frozen_at is null;
-- Resultado esperado: 0 filas.
