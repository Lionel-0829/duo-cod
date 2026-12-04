-- DUO COD | Instalacion completa de Supabase
-- Ejecutar todo este archivo en SQL Editor de un proyecto Supabase NUEVO.
-- Incluye esquema, RLS, Auth, progreso, intentos verificados, Expo, administracion y contenido inicial.
-- Para asignar el primer administrador, usar despues PRIMER_ADMINISTRADOR.sql.

-- ==========================================================
-- MIGRACION: 202610150001_content.sql
-- ==========================================================
-- Ejecutar una vez como administrador (SQL Editor de Supabase).
begin;
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create table public.courses (
  id text primary key check (id ~ '^[a-z0-9][a-z0-9-]*$'),
  name text not null check (btrim(name) <> ''),
  description text not null default '',
  category text not null default '',
  visual_label text not null default '',
  visual_caption text not null default '',
  position integer not null unique check (position > 0),
  publication_status text not null default 'draft' check (publication_status in ('draft', 'published', 'archived')),
  created_at timestamptz not null default now()
);
create table public.units (
  id text primary key check (id ~ '^[a-z0-9][a-z0-9-]*$'),
  course_id text not null references public.courses(id) on delete cascade,
  title text not null check (btrim(title) <> ''),
  description text not null default '',
  icon text not null default 'auto_stories',
  position integer not null check (position > 0),
  is_available boolean not null default false,
  publication_status text not null default 'draft' check (publication_status in ('draft', 'published', 'archived')),
  unique (course_id, position)
);
create table public.lessons (
  id text primary key check (id ~ '^[a-z0-9][a-z0-9-]*$'),
  unit_id text not null references public.units(id) on delete cascade,
  title text not null check (btrim(title) <> ''),
  description text not null default '',
  content text[] not null check (cardinality(content) > 0),
  code text not null default '',
  position integer not null check (position > 0),
  publication_status text not null default 'draft' check (publication_status in ('draft', 'published', 'archived')),
  unique (unit_id, position)
);
create table public.questions (
  id text primary key check (id ~ '^[a-z0-9][a-z0-9-]*$'),
  lesson_id text references public.lessons(id) on delete cascade,
  intro_course_id text references public.courses(id) on delete cascade,
  title text check (title is null or btrim(title) <> ''),
  prompt text not null check (btrim(prompt) <> ''),
  -- NULL hereda concepto/código de la lección; evita duplicar esos textos.
  concept text,
  code text,
  position integer not null check (position > 0),
  publication_status text not null default 'draft' check (publication_status in ('draft', 'published', 'archived')),
  constraint question_one_parent check (num_nonnulls(lesson_id, intro_course_id) = 1),
  unique (lesson_id, position),
  unique (intro_course_id, position)
);
create table public.answer_options (
  id text primary key check (id ~ '^[a-z0-9][a-z0-9-]*$'),
  question_id text not null references public.questions(id) on delete cascade,
  label text not null check (btrim(label) <> ''),
  position integer not null check (position > 0),
  unique (question_id, position),
  unique (question_id, id)
);
create table private.solutions (
  question_id text primary key references public.questions(id) on delete cascade,
  correct_option_id text not null,
  explanation text not null check (btrim(explanation) <> ''),
  foreign key (question_id, correct_option_id)
    references public.answer_options(question_id, id) on delete cascade
);

alter table public.courses enable row level security;
alter table public.units enable row level security;
alter table public.lessons enable row level security;
alter table public.questions enable row level security;
alter table public.answer_options enable row level security;
alter table private.solutions enable row level security;
revoke all on public.courses, public.units, public.lessons, public.questions, public.answer_options from public, anon, authenticated;
revoke all on private.solutions from public, anon, authenticated;
grant usage on schema public to anon, authenticated;
grant select on public.courses, public.units, public.lessons, public.questions, public.answer_options to anon, authenticated;

create policy published_courses on public.courses for select to anon, authenticated
  using (publication_status = 'published');
-- Las unidades publicadas pueden anunciarse como no disponibles.
create policy published_units on public.units for select to anon, authenticated
  using (publication_status = 'published' and exists (
    select 1 from public.courses c where c.id = units.course_id));
create policy published_lessons on public.lessons for select to anon, authenticated
  using (publication_status = 'published' and exists (
    select 1 from public.units u where u.id = lessons.unit_id and u.is_available));
create policy published_questions on public.questions for select to anon, authenticated
  using (publication_status = 'published' and (
    exists (select 1 from public.lessons l where l.id = questions.lesson_id)
    or exists (select 1 from public.courses c where c.id = questions.intro_course_id)));
create policy published_options on public.answer_options for select to anon, authenticated
  using (exists (select 1 from public.questions q where q.id = answer_options.question_id));
-- Sin políticas de escritura ni políticas públicas sobre private.solutions.

create function public.check_practice_answer(p_question_id text, p_option_id text)
returns table (is_correct boolean, explanation text)
language plpgsql stable security definer set search_path = ''
as $$
begin
  -- SECURITY DEFINER requiere comprobar explícitamente toda la cadena publicada.
  if not exists (
    select 1 from public.questions q
    where q.id = p_question_id and q.publication_status = 'published' and (
      exists (select 1 from public.lessons l
        join public.units u on u.id = l.unit_id
        join public.courses c on c.id = u.course_id
        where l.id = q.lesson_id and l.publication_status = 'published'
          and u.publication_status = 'published' and u.is_available
          and c.publication_status = 'published')
      or exists (select 1 from public.courses c
        where c.id = q.intro_course_id and c.publication_status = 'published'))
  ) then
    raise exception 'Pregunta inexistente o no disponible.' using errcode = 'P0002';
  end if;
  if not exists (select 1 from public.answer_options o
    where o.id = p_option_id and o.question_id = p_question_id) then
    raise exception 'La opción no pertenece a esta pregunta.' using errcode = '22023';
  end if;
  if not exists (select 1 from private.solutions s where s.question_id = p_question_id) then
    raise exception 'La pregunta todavía no tiene solución configurada.' using errcode = '55000';
  end if;
  return query select s.correct_option_id = p_option_id, s.explanation
    from private.solutions s where s.question_id = p_question_id;
end;
$$;
revoke all on function public.check_practice_answer(text, text) from public, anon, authenticated;
grant execute on function public.check_practice_answer(text, text) to anon, authenticated;
comment on function public.check_practice_answer(text, text) is
  'Corrección de práctica; no valida partidas ni puntajes oficiales. No devuelve el conjunto de soluciones.';
commit;

-- ==========================================================
-- MIGRACION: 202611110001_auth_profiles_progress.sql
-- ==========================================================
-- Etapa 4: identidad, perfiles y progreso por participante.
-- Requiere la migración 202610150001_content.sql.
begin;

create table public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  alias varchar(20) not null check (alias ~ '^[A-Za-z0-9_]{3,20}$'),
  public_code bigint generated by default as identity unique,
  avatar text not null default 'code' check (avatar in ('code', 'rocket_launch', 'pets', 'psychology')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.practice_attempts (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  course_id text not null references public.courses(id) on delete cascade,
  title text not null check (btrim(title) <> ''),
  total smallint not null check (total between 1 and 100),
  status text not null check (status in ('active', 'completed', 'abandoned')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, user_id)
);

create table public.practice_answers (
  attempt_id uuid not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  question_id text not null references public.questions(id) on delete cascade,
  is_correct boolean not null,
  answered_at timestamptz not null default now(),
  primary key (attempt_id, question_id),
  foreign key (attempt_id, user_id)
    references public.practice_attempts(id, user_id) on delete cascade
);

create table public.lesson_progress (
  user_id uuid not null references auth.users(id) on delete cascade,
  lesson_id text not null references public.lessons(id) on delete cascade,
  completed boolean not null default false,
  best_score numeric(5,2) not null default 0 check (best_score between 0 and 100),
  updated_at timestamptz not null default now(),
  primary key (user_id, lesson_id)
);

-- user_metadata solo aporta datos de presentación. Nunca se usa para autorizar.
create or replace function private.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  requested_alias text := btrim(coalesce(new.raw_user_meta_data ->> 'alias', ''));
  requested_avatar text := coalesce(new.raw_user_meta_data ->> 'avatar', 'code');
begin
  if requested_alias !~ '^[A-Za-z0-9_]{3,20}$' then
    requested_alias := 'Aprendiz';
  end if;
  if requested_avatar not in ('code', 'rocket_launch', 'pets', 'psychology') then
    requested_avatar := 'code';
  end if;
  insert into public.profiles (user_id, alias, avatar)
  values (new.id, requested_alias, requested_avatar)
  on conflict (user_id) do nothing;
  return new;
end;
$$;
revoke all on function private.handle_new_auth_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created_codepath on auth.users;
create trigger on_auth_user_created_codepath
after insert on auth.users
for each row execute function private.handle_new_auth_user();

-- Backfill para usuarios que ya existieran antes de aplicar esta migración.
insert into public.profiles (user_id, alias, avatar)
select id,
  case
    when btrim(coalesce(raw_user_meta_data ->> 'alias', '')) ~ '^[A-Za-z0-9_]{3,20}$'
      then btrim(raw_user_meta_data ->> 'alias')
    else 'Aprendiz'
  end,
  case
    when coalesce(raw_user_meta_data ->> 'avatar', 'code') in ('code', 'rocket_launch', 'pets', 'psychology')
      then coalesce(raw_user_meta_data ->> 'avatar', 'code')
    else 'code'
  end
from auth.users
on conflict (user_id) do nothing;

alter table public.profiles enable row level security;
alter table public.practice_attempts enable row level security;
alter table public.practice_answers enable row level security;
alter table public.lesson_progress enable row level security;

revoke all on public.profiles, public.practice_attempts, public.practice_answers, public.lesson_progress
  from public, anon, authenticated;
grant usage on schema public to authenticated;
grant select, insert, update on public.profiles, public.practice_attempts, public.practice_answers, public.lesson_progress
  to authenticated;
grant usage, select on sequence public.profiles_public_code_seq to authenticated;

-- Un visitante sin sesión usa el rol anon y no recibe permisos sobre datos personales.
-- Un invitado creado con signInAnonymously usa authenticated y tiene auth.uid() propio.
create policy profiles_select_own on public.profiles
for select to authenticated
using ((select auth.uid()) = user_id);

create policy profiles_insert_own on public.profiles
for insert to authenticated
with check ((select auth.uid()) = user_id);

create policy profiles_update_own on public.profiles
for update to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

create policy attempts_select_own on public.practice_attempts
for select to authenticated
using ((select auth.uid()) = user_id);
create policy attempts_insert_own on public.practice_attempts
for insert to authenticated
with check ((select auth.uid()) = user_id);
create policy attempts_update_own on public.practice_attempts
for update to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

create policy answers_select_own on public.practice_answers
for select to authenticated
using ((select auth.uid()) = user_id);
create policy answers_insert_own on public.practice_answers
for insert to authenticated
with check ((select auth.uid()) = user_id);
create policy answers_update_own on public.practice_answers
for update to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

create policy lesson_progress_select_own on public.lesson_progress
for select to authenticated
using ((select auth.uid()) = user_id);
create policy lesson_progress_insert_own on public.lesson_progress
for insert to authenticated
with check ((select auth.uid()) = user_id);
create policy lesson_progress_update_own on public.lesson_progress
for update to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

comment on table public.profiles is
  'Perfil de presentación. No contiene contraseñas; las credenciales permanecen en Supabase Auth.';
comment on column public.profiles.public_code is
  'Código visible que permite distinguir participantes con el mismo alias, por ejemplo Joaquin#1042.';
comment on table public.lesson_progress is
  'Progreso individual. Es independiente de publication_status en las tablas de contenido.';

commit;

-- ==========================================================
-- MIGRACION: 202611110002_server_verified_attempts.sql
-- ==========================================================
-- Etapa 5: intentos verificables por servidor. Aplicar DESPUÉS de auth_profiles_progress.
-- Los datos previos importados desde el cliente NO son evidencia confiable: se retiran
-- las escrituras directas y se comienza a certificar solo intentos nuevos.
begin;

alter table public.practice_attempts
  add column lesson_id text references public.lessons(id) on delete cascade,
  add column correct_count integer not null default 0,
  add column incorrect_count integer not null default 0,
  add column score numeric(5,2) not null default 0 check (score between 0 and 100),
  add column finished_at timestamptz,
  add column verified boolean not null default false;
alter table public.practice_answers
  add column selected_option_id text references public.answer_options(id),
  add column verified boolean not null default false;

-- Los puntajes importados antes de esta etapa no fueron corregidos por el servidor.
-- Se descartan los agregados no verificables; los intentos antiguos quedan archivados
-- con verified=false, sin contar para la progresión oficial.
delete from public.lesson_progress;

-- El cliente ya no puede falsificar is_correct, score, completed ni alterar intentos.
revoke insert, update, delete on public.practice_attempts, public.practice_answers, public.lesson_progress
  from anon, authenticated;
drop policy if exists attempts_insert_own on public.practice_attempts;
drop policy if exists attempts_update_own on public.practice_attempts;
drop policy if exists answers_insert_own on public.practice_answers;
drop policy if exists answers_update_own on public.practice_answers;
drop policy if exists lesson_progress_insert_own on public.lesson_progress;
drop policy if exists lesson_progress_update_own on public.lesson_progress;

create or replace function public.start_verified_attempt(p_id uuid, p_course_id text, p_lesson_id text default null)
returns public.practice_attempts
language plpgsql volatile security definer set search_path = ''
as $$
declare v_uid uuid := (select auth.uid()); v_title text; v_total int; v_row public.practice_attempts;
begin
 if v_uid is null then raise exception 'Iniciá sesión.' using errcode='28000'; end if;
 if p_lesson_id is not null then
  select l.title, count(q.id)::int into v_title,v_total
  from public.lessons l join public.units u on u.id=l.unit_id
  join public.courses c on c.id=u.course_id
  left join public.questions q on q.lesson_id=l.id and q.publication_status='published'
  where l.id=p_lesson_id and c.id=p_course_id and l.publication_status='published'
    and u.publication_status='published' and u.is_available and c.publication_status='published'
  group by l.title;
  -- Desbloqueo de etapa 2: terminar todas las lecciones anteriores.
  if exists (
    select 1 from public.units current_u
    join public.lessons current_l on current_l.unit_id=current_u.id
    join public.units previous_u on previous_u.course_id=current_u.course_id
      and previous_u.position<current_u.position
    join public.lessons previous_l on previous_l.unit_id=previous_u.id
    where current_l.id=p_lesson_id and not exists (
      select 1 from public.lesson_progress lp
      where lp.user_id=v_uid and lp.lesson_id=previous_l.id and lp.completed)
  ) then raise exception 'Primero completá las unidades anteriores.' using errcode='42501'; end if;
  -- Dentro de la unidad, la lección anterior también debe estar terminada.
  if exists (select 1 from public.lessons l join public.units u on u.id=l.unit_id
             where l.id=p_lesson_id and l.position>1 and not exists (
               select 1 from public.lessons prev
               join public.lesson_progress lp on lp.lesson_id=prev.id and lp.user_id=v_uid
               where prev.unit_id=l.unit_id and prev.position=l.position-1 and lp.completed)) then
    raise exception 'La lección anterior todavía no está terminada.' using errcode='42501';
  end if;
 else
  select c.name,count(q.id)::int into v_title,v_total from public.courses c
  left join public.questions q on q.intro_course_id=c.id and q.publication_status='published'
  where c.id=p_course_id and c.publication_status='published' group by c.name;
 end if;
 if v_title is null or v_total is null or v_total<1 or v_total>100 then
   raise exception 'Práctica no disponible.' using errcode='22023'; end if;
 insert into public.practice_attempts(id,user_id,course_id,lesson_id,title,total,status,verified)
 values(p_id,v_uid,p_course_id,p_lesson_id,v_title,v_total,'active',true)
 on conflict (id) do nothing;
 select * into v_row from public.practice_attempts where id=p_id and user_id=v_uid;
 if not found or v_row.course_id<>p_course_id or v_row.lesson_id is distinct from p_lesson_id
    or not v_row.verified then
    raise exception 'Identificador de intento ya utilizado.' using errcode='23505'; end if;
 return v_row;
end;
$$;

create or replace function public.answer_verified_attempt(p_attempt_id uuid,p_question_id text,p_option_id text)
returns table(is_correct boolean, explanation text, saved boolean)
language plpgsql volatile security definer set search_path = ''
as $$
declare v_uid uuid := (select auth.uid()); v_a public.practice_attempts;
        v_option text; v_explanation text; v_previous public.practice_answers;
begin
 if v_uid is null then raise exception 'Iniciá sesión.' using errcode='28000'; end if;
 select * into v_a from public.practice_attempts where id=p_attempt_id and user_id=v_uid for update;
 if not found or not v_a.verified then raise exception 'Intento inexistente.' using errcode='42501'; end if;
 select * into v_previous from public.practice_answers
 where attempt_id=p_attempt_id and question_id=p_question_id;
 if found then
   if v_previous.selected_option_id is distinct from p_option_id then
     raise exception 'La actividad ya tiene una respuesta diferente.' using errcode='23505'; end if;
   select s.explanation into v_explanation from private.solutions s where s.question_id=p_question_id;
   return query select v_previous.is_correct, v_explanation, true;
   return;
 end if;
 if v_a.status<>'active' then raise exception 'Intento finalizado.' using errcode='22023'; end if;
 if not exists(select 1 from public.questions q where q.id=p_question_id
    and q.publication_status='published'
    and ((v_a.lesson_id is not null and q.lesson_id=v_a.lesson_id)
       or (v_a.lesson_id is null and q.intro_course_id=v_a.course_id))) then
   raise exception 'La pregunta no pertenece a este intento.' using errcode='22023'; end if;
 if not exists(select 1 from public.answer_options o where o.id=p_option_id and o.question_id=p_question_id) then
   raise exception 'Opción inválida.' using errcode='22023'; end if;
 select s.correct_option_id,s.explanation into v_option,v_explanation
 from private.solutions s where s.question_id=p_question_id;
 if v_option is null then raise exception 'Pregunta sin solución.' using errcode='22023'; end if;
 insert into public.practice_answers(attempt_id,user_id,question_id,selected_option_id,is_correct,verified)
 values(p_attempt_id,v_uid,p_question_id,p_option_id,p_option_id=v_option,true);
 return query select p_option_id=v_option,v_explanation,true;
end;
$$;

create or replace function public.finish_verified_attempt(p_attempt_id uuid,p_abandon boolean default false)
returns public.practice_attempts
language plpgsql volatile security definer set search_path = ''
as $$
declare v_uid uuid := (select auth.uid()); v_a public.practice_attempts;
        v_count int; v_correct int; v_score numeric(5,2);
begin
 if v_uid is null then raise exception 'Iniciá sesión.' using errcode='28000'; end if;
 select * into v_a from public.practice_attempts where id=p_attempt_id and user_id=v_uid for update;
 if not found or not v_a.verified then raise exception 'Intento inexistente.' using errcode='42501'; end if;
 if v_a.status<>'active' then return v_a; end if; -- petición repetida: idempotente
 select count(*)::int, count(*) filter(where is_correct)::int into v_count,v_correct
 from public.practice_answers where attempt_id=p_attempt_id and verified;
 if not p_abandon and v_count<>v_a.total then
   raise exception 'Todavía faltan actividades.' using errcode='22023'; end if;
 v_score := round(v_correct::numeric/v_a.total*100,2);
 update public.practice_attempts set
   status=case when p_abandon then 'abandoned' else 'completed' end,
   correct_count=v_correct,incorrect_count=v_count-v_correct,score=v_score,
   finished_at=now(),updated_at=now()
 where id=p_attempt_id returning * into v_a;
 if not p_abandon and v_a.lesson_id is not null then
   insert into public.lesson_progress(user_id,lesson_id,completed,best_score,updated_at)
   values(v_uid,v_a.lesson_id,true,v_score,now())
   on conflict(user_id,lesson_id) do update set
     completed=true,
     best_score=greatest(public.lesson_progress.best_score,excluded.best_score),
     updated_at=now();
 end if;
 return v_a;
end;
$$;

-- RPCs con privilegios elevados solo para un usuario identificado; propiedad verificada dentro.
revoke all on function public.start_verified_attempt(uuid,text,text),
 public.answer_verified_attempt(uuid,text,text),
 public.finish_verified_attempt(uuid,boolean) from public,anon,authenticated;
grant execute on function public.start_verified_attempt(uuid,text,text),
 public.answer_verified_attempt(uuid,text,text),
 public.finish_verified_attempt(uuid,boolean) to authenticated;
commit;

-- ==========================================================
-- MIGRACION: 202611110003_expo_competition.sql
-- ==========================================================
-- Etapa Expo: competencia separada de las prácticas educativas.
-- No comparte el banco de preguntas ni la tabla private.solutions usada por práctica.
begin;

create table public.expo_events (
  id text primary key check (id ~ '^[a-z0-9][a-z0-9-]*$'),
  title text not null check (btrim(title) <> ''),
  description text not null default '',
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  publication_status text not null default 'draft'
    check (publication_status in ('draft','published','archived')),
  created_at timestamptz not null default now(),
  check (ends_at > starts_at)
);

create table public.expo_challenges (
  id text primary key check (id ~ '^[a-z0-9][a-z0-9-]*$'),
  event_id text not null references public.expo_events(id) on delete cascade,
  title text not null check (btrim(title) <> ''),
  description text not null default '',
  difficulty text not null check (difficulty in ('easy','medium','hard')),
  duration_seconds integer not null check (duration_seconds between 60 and 3600),
  points_per_correct integer not null check (points_per_correct between 1 and 10000),
  max_attempts smallint not null check (max_attempts between 1 and 10),
  question_count smallint not null check (question_count between 1 and 100),
  reconnect_grace_seconds integer not null default 90 check (reconnect_grace_seconds between 0 and 600),
  publication_status text not null default 'draft'
    check (publication_status in ('draft','published','archived')),
  created_at timestamptz not null default now(),
  unique (event_id, id)
);

-- Banco exclusivo de competencia. Está en private y no es consultable mediante la API pública
-- ni mediante check_practice_answer().
create table private.expo_questions (
  id text primary key check (id ~ '^[a-z0-9][a-z0-9-]*$'),
  challenge_id text not null references public.expo_challenges(id) on delete cascade,
  prompt text not null check (btrim(prompt) <> ''),
  position smallint not null check (position > 0),
  unique (challenge_id, position)
);

create table private.expo_options (
  id text primary key check (id ~ '^[a-z0-9][a-z0-9-]*$'),
  question_id text not null references private.expo_questions(id) on delete cascade,
  label text not null check (btrim(label) <> ''),
  position smallint not null check (position > 0),
  unique (question_id, position),
  unique (question_id, id)
);

create table private.expo_solutions (
  question_id text primary key references private.expo_questions(id) on delete cascade,
  correct_option_id text not null,
  foreign key (question_id, correct_option_id)
    references private.expo_options(question_id, id) on delete cascade
);

create table public.expo_games (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  challenge_id text not null references public.expo_challenges(id) on delete cascade,
  attempt_number smallint not null check (attempt_number > 0),
  status text not null default 'active'
    check (status in ('active','completed','incomplete','expired')),
  started_at timestamptz not null,
  deadline_at timestamptz not null,
  reconnect_until timestamptz not null,
  finished_at timestamptz,
  question_count smallint not null check (question_count > 0),
  points_per_correct integer not null check (points_per_correct > 0),
  correct_count smallint not null default 0 check (correct_count >= 0),
  incorrect_count smallint not null default 0 check (incorrect_count >= 0),
  unanswered_count smallint not null check (unanswered_count >= 0),
  score_points integer not null default 0 check (score_points >= 0),
  duration_ms bigint check (duration_ms is null or duration_ms >= 0),
  valid_for_ranking boolean not null default false,
  rules_snapshot jsonb not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, challenge_id, attempt_number),
  unique (id, user_id),
  check (deadline_at > started_at),
  check (reconnect_until >= deadline_at),
  check (correct_count + incorrect_count + unanswered_count = question_count),
  check (score_points = correct_count * points_per_correct)
);

create index expo_games_user_challenge_started_idx
  on public.expo_games(user_id, challenge_id, started_at desc);
create index expo_games_challenge_ranking_idx
  on public.expo_games(challenge_id, valid_for_ranking, score_points desc, duration_ms, finished_at);

create table public.expo_game_questions (
  game_id uuid not null references public.expo_games(id) on delete cascade,
  question_id text not null references private.expo_questions(id) on delete restrict,
  position smallint not null check (position > 0),
  points integer not null check (points > 0),
  primary key (game_id, question_id),
  unique (game_id, position)
);

create table public.expo_game_answers (
  game_id uuid not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  question_id text not null,
  selected_option_id text not null,
  answered_at timestamptz not null default now(),
  primary key (game_id, question_id),
  foreign key (game_id, user_id) references public.expo_games(id, user_id) on delete cascade,
  foreign key (game_id, question_id) references public.expo_game_questions(game_id, question_id) on delete cascade,
  foreign key (question_id, selected_option_id) references private.expo_options(question_id, id) on delete restrict
);

create index expo_game_answers_user_idx on public.expo_game_answers(user_id, game_id);

-- La corrección por pregunta se conserva fuera del esquema expuesto.
create table private.expo_game_answer_results (
  game_id uuid not null,
  question_id text not null,
  is_correct boolean not null,
  points_awarded integer not null check (points_awarded >= 0),
  primary key (game_id, question_id),
  foreign key (game_id, question_id)
    references public.expo_game_answers(game_id, question_id) on delete cascade
);

alter table public.expo_events enable row level security;
alter table public.expo_challenges enable row level security;
alter table public.expo_games enable row level security;
alter table public.expo_game_questions enable row level security;
alter table public.expo_game_answers enable row level security;
alter table private.expo_questions enable row level security;
alter table private.expo_options enable row level security;
alter table private.expo_solutions enable row level security;
alter table private.expo_game_answer_results enable row level security;

revoke all on public.expo_events, public.expo_challenges, public.expo_games,
  public.expo_game_questions, public.expo_game_answers from public, anon, authenticated;
revoke all on private.expo_questions, private.expo_options, private.expo_solutions,
  private.expo_game_answer_results from public, anon, authenticated;

grant select on public.expo_events, public.expo_challenges to anon, authenticated;
grant select on public.expo_games, public.expo_game_questions, public.expo_game_answers to authenticated;

create policy expo_events_published on public.expo_events
for select to anon, authenticated
using (publication_status = 'published');

create policy expo_challenges_published on public.expo_challenges
for select to anon, authenticated
using (publication_status = 'published' and exists (
  select 1 from public.expo_events e
  where e.id = expo_challenges.event_id and e.publication_status = 'published'
));

create policy expo_games_select_own on public.expo_games
for select to authenticated
using ((select auth.uid()) is not null and (select auth.uid()) = user_id);

create policy expo_game_questions_select_own on public.expo_game_questions
for select to authenticated
using (exists (
  select 1 from public.expo_games g
  where g.id = expo_game_questions.game_id and g.user_id = (select auth.uid())
));

create policy expo_game_answers_select_own on public.expo_game_answers
for select to authenticated
using ((select auth.uid()) is not null and (select auth.uid()) = user_id);

-- Helper privado: calcula resultados exclusivamente a partir de respuestas ya certificadas.
create or replace function private.finalize_expo_game(p_game_id uuid, p_status text)
returns public.expo_games
language plpgsql
volatile
security invoker
set search_path = ''
as $$
declare
  v_game public.expo_games;
  v_answered integer;
  v_correct integer;
  v_points integer;
  v_finished timestamptz;
  v_last_answer timestamptz;
  v_duration bigint;
begin
  if p_status not in ('completed','incomplete','expired') then
    raise exception 'Estado final inválido.' using errcode = '22023';
  end if;

  select * into v_game from public.expo_games where id = p_game_id for update;
  if not found then raise exception 'Partida inexistente.' using errcode = 'P0002'; end if;
  if v_game.status <> 'active' then return v_game; end if;

  select count(*)::int,
         count(*) filter (where r.is_correct)::int,
         coalesce(sum(r.points_awarded), 0)::int,
         max(a.answered_at)
    into v_answered, v_correct, v_points, v_last_answer
  from private.expo_game_answer_results r
  join public.expo_game_answers a on a.game_id=r.game_id and a.question_id=r.question_id
  where r.game_id = p_game_id;

  v_finished := case when p_status='completed' then coalesce(v_last_answer,clock_timestamp()) else clock_timestamp() end;
  v_duration := greatest(0, floor(extract(epoch from (least(v_finished, v_game.deadline_at) - v_game.started_at)) * 1000)::bigint);

  update public.expo_games set
    status = p_status,
    finished_at = v_finished,
    correct_count = v_correct,
    incorrect_count = v_answered - v_correct,
    unanswered_count = question_count - v_answered,
    score_points = v_points,
    duration_ms = v_duration,
    valid_for_ranking = (p_status = 'completed' and v_answered = question_count and v_last_answer is not null and v_last_answer <= deadline_at),
    updated_at = v_finished
  where id = p_game_id
  returning * into v_game;

  return v_game;
end;
$$;
revoke all on function private.finalize_expo_game(uuid,text) from public, anon, authenticated;

create or replace function private.start_expo_game_impl(p_game_id uuid, p_challenge_id text)
returns public.expo_games
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_game public.expo_games;
  v_now timestamptz := clock_timestamp();
  v_event_start timestamptz;
  v_event_end timestamptz;
  v_duration integer;
  v_points integer;
  v_max_attempts integer;
  v_question_count integer;
  v_grace integer;
  v_attempts integer;
  v_available_questions integer;
  v_attempt_number integer;
  v_deadline timestamptz;
begin
  if v_uid is null then raise exception 'Iniciá sesión.' using errcode='28000'; end if;

  select * into v_game from public.expo_games where id = p_game_id;
  if found then
    if v_game.user_id <> v_uid or v_game.challenge_id <> p_challenge_id then
      raise exception 'Identificador de partida ya utilizado.' using errcode='23505';
    end if;
    return v_game;
  end if;

  select e.starts_at, e.ends_at, c.duration_seconds, c.points_per_correct,
         c.max_attempts, c.question_count, c.reconnect_grace_seconds
    into v_event_start, v_event_end, v_duration, v_points,
         v_max_attempts, v_question_count, v_grace
  from public.expo_challenges c
  join public.expo_events e on e.id = c.event_id
  where c.id = p_challenge_id
    and c.publication_status = 'published'
    and e.publication_status = 'published';

  if not found then raise exception 'Desafío no disponible.' using errcode='P0002'; end if;
  if v_now < v_event_start or v_now > v_event_end then
    raise exception 'El evento no está activo.' using errcode='22023';
  end if;

  -- Serializa inicios simultáneos del mismo participante/desafío.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext(v_uid::text || ':' || p_challenge_id)::bigint);

  select * into v_game
  from public.expo_games
  where user_id = v_uid and challenge_id = p_challenge_id and status = 'active'
  order by started_at desc
  limit 1
  for update;

  if found then
    if v_now <= v_game.deadline_at then return v_game; end if;
    v_game := private.finalize_expo_game(v_game.id, 'expired');
    -- Durante la gracia se devuelve la partida vencida para que el cliente muestre
    -- el resultado y no consuma silenciosamente otro intento.
    if v_now <= v_game.reconnect_until then return v_game; end if;
  end if;

  select count(*)::int into v_attempts
  from public.expo_games
  where user_id = v_uid and challenge_id = p_challenge_id;
  if v_attempts >= v_max_attempts then
    raise exception 'Ya utilizaste todos los intentos permitidos.' using errcode='22023';
  end if;

  select count(*)::int into v_available_questions
  from private.expo_questions q
  where q.challenge_id = p_challenge_id;
  if v_available_questions < v_question_count then
    raise exception 'El desafío no tiene suficientes preguntas configuradas.' using errcode='55000';
  end if;

  v_attempt_number := v_attempts + 1;
  v_deadline := least(v_now + pg_catalog.make_interval(secs => v_duration), v_event_end);

  insert into public.expo_games(
    id,user_id,challenge_id,attempt_number,status,started_at,deadline_at,reconnect_until,
    question_count,points_per_correct,unanswered_count,rules_snapshot
  ) values (
    p_game_id,v_uid,p_challenge_id,v_attempt_number,'active',v_now,v_deadline,
    v_deadline + pg_catalog.make_interval(secs => v_grace),
    v_question_count,v_points,v_question_count,
    pg_catalog.jsonb_build_object(
      'duration_seconds',v_duration,
      'points_per_correct',v_points,
      'max_attempts',v_max_attempts,
      'question_count',v_question_count,
      'reconnect_grace_seconds',v_grace,
      'ranking','best_valid_attempt',
      'tie_breaker','lowest_server_duration_then_earliest_finish'
    )
  ) returning * into v_game;

  insert into public.expo_game_questions(game_id,question_id,position,points)
  select p_game_id,q.id,row_number() over(order by q.position)::smallint,v_points
  from private.expo_questions q
  where q.challenge_id = p_challenge_id
  order by q.position
  limit v_question_count;

  return v_game;
end;
$$;

create or replace function private.get_expo_game_state_impl(p_game_id uuid)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_game public.expo_games;
  v_now timestamptz := clock_timestamp();
  v_questions jsonb;
  v_answers jsonb;
  v_challenge jsonb;
begin
  if v_uid is null then raise exception 'Iniciá sesión.' using errcode='28000'; end if;
  select * into v_game from public.expo_games
  where id = p_game_id and user_id = v_uid for update;
  if not found then raise exception 'Partida inexistente.' using errcode='42501'; end if;

  if v_game.status = 'active' and v_now > v_game.deadline_at then
    v_game := private.finalize_expo_game(v_game.id, 'expired');
  end if;

  select pg_catalog.jsonb_build_object(
    'id',c.id,'title',c.title,'description',c.description,'difficulty',c.difficulty,
    'duration_seconds',c.duration_seconds,'points_per_correct',c.points_per_correct,
    'max_attempts',c.max_attempts,'question_count',c.question_count,
    'reconnect_grace_seconds',c.reconnect_grace_seconds,
    'event_title',e.title,'event_ends_at',e.ends_at
  ) into v_challenge
  from public.expo_challenges c join public.expo_events e on e.id=c.event_id
  where c.id=v_game.challenge_id;

  select coalesce(pg_catalog.jsonb_agg(
    pg_catalog.jsonb_build_object(
      'id',q.id,'position',gq.position,'prompt',q.prompt,'points',gq.points,
      'options',coalesce((select pg_catalog.jsonb_agg(
        pg_catalog.jsonb_build_object('id',o.id,'label',o.label,'position',o.position)
        order by o.position)
        from private.expo_options o where o.question_id=q.id),'[]'::jsonb)
    ) order by gq.position
  ),'[]'::jsonb) into v_questions
  from public.expo_game_questions gq
  join private.expo_questions q on q.id=gq.question_id
  where gq.game_id=v_game.id;

  select coalesce(pg_catalog.jsonb_agg(
    pg_catalog.jsonb_build_object(
      'question_id',a.question_id,'selected_option_id',a.selected_option_id,'answered_at',a.answered_at
    ) order by a.answered_at
  ),'[]'::jsonb) into v_answers
  from public.expo_game_answers a where a.game_id=v_game.id;

  return pg_catalog.jsonb_build_object(
    'server_now',v_now,
    'remaining_seconds',greatest(0,floor(extract(epoch from (v_game.deadline_at-v_now)))::int),
    'game',to_jsonb(v_game),
    'challenge',v_challenge,
    'questions',v_questions,
    'answers',v_answers
  );
end;
$$;

create or replace function private.answer_expo_question_impl(
  p_game_id uuid, p_question_id text, p_option_id text
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_game public.expo_games;
  v_existing public.expo_game_answers;
  v_now timestamptz := clock_timestamp();
  v_correct_option text;
  v_points integer;
  v_answered integer;
begin
  if v_uid is null then raise exception 'Iniciá sesión.' using errcode='28000'; end if;
  select * into v_game from public.expo_games
  where id=p_game_id and user_id=v_uid for update;
  if not found then raise exception 'Partida inexistente.' using errcode='42501'; end if;

  select * into v_existing from public.expo_game_answers
  where game_id=p_game_id and question_id=p_question_id;
  if found then
    if v_existing.selected_option_id <> p_option_id then
      raise exception 'La pregunta ya fue respondida con otra opción.' using errcode='23505';
    end if;
    select count(*)::int into v_answered from public.expo_game_answers where game_id=p_game_id;
    return pg_catalog.jsonb_build_object('saved',true,'repeated',true,'status',v_game.status,'answered_count',v_answered);
  end if;

  if v_game.status <> 'active' then
    return pg_catalog.jsonb_build_object('saved',false,'repeated',false,'status',v_game.status,'answered_count',0);
  end if;
  if v_now > v_game.deadline_at then
    v_game := private.finalize_expo_game(v_game.id,'expired');
    return pg_catalog.jsonb_build_object('saved',false,'repeated',false,'status',v_game.status,'answered_count',0);
  end if;

  select gq.points into v_points from public.expo_game_questions gq
  where gq.game_id=p_game_id and gq.question_id=p_question_id;
  if not found then raise exception 'La pregunta no pertenece a esta partida.' using errcode='22023'; end if;

  if not exists(select 1 from private.expo_options o
    where o.id=p_option_id and o.question_id=p_question_id) then
    raise exception 'Opción inválida para esta pregunta.' using errcode='22023';
  end if;

  select s.correct_option_id into v_correct_option
  from private.expo_solutions s where s.question_id=p_question_id;
  if v_correct_option is null then raise exception 'Pregunta sin solución configurada.' using errcode='55000'; end if;

  insert into public.expo_game_answers(game_id,user_id,question_id,selected_option_id,answered_at)
  values(p_game_id,v_uid,p_question_id,p_option_id,v_now);

  insert into private.expo_game_answer_results(game_id,question_id,is_correct,points_awarded)
  values(p_game_id,p_question_id,p_option_id=v_correct_option,
    case when p_option_id=v_correct_option then v_points else 0 end);

  select count(*)::int into v_answered from public.expo_game_answers where game_id=p_game_id;
  if v_answered = v_game.question_count then
    v_game := private.finalize_expo_game(v_game.id,'completed');
    return pg_catalog.jsonb_build_object('saved',true,'repeated',false,'status',v_game.status,'answered_count',v_answered,'finalized',true);
  end if;
  return pg_catalog.jsonb_build_object('saved',true,'repeated',false,'status','active','answered_count',v_answered,'finalized',false);
end;
$$;

create or replace function private.finish_expo_game_impl(p_game_id uuid, p_incomplete boolean default false)
returns public.expo_games
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_game public.expo_games;
  v_now timestamptz := clock_timestamp();
  v_answered integer;
begin
  if v_uid is null then raise exception 'Iniciá sesión.' using errcode='28000'; end if;
  select * into v_game from public.expo_games
  where id=p_game_id and user_id=v_uid for update;
  if not found then raise exception 'Partida inexistente.' using errcode='42501'; end if;
  if v_game.status <> 'active' then return v_game; end if;

  if v_now > v_game.deadline_at then
    return private.finalize_expo_game(v_game.id,'expired');
  end if;

  select count(*)::int into v_answered from public.expo_game_answers where game_id=p_game_id;
  if p_incomplete then
    return private.finalize_expo_game(v_game.id,'incomplete');
  end if;
  if v_answered <> v_game.question_count then
    raise exception 'Todavía faltan preguntas por responder.' using errcode='22023';
  end if;
  return private.finalize_expo_game(v_game.id,'completed');
end;
$$;

create or replace function private.get_expo_ranking_impl(p_challenge_id text)
returns table(
  "position" bigint,
  display_name text,
  score_points integer,
  duration_ms bigint,
  finished_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then raise exception 'Iniciá sesión.' using errcode='28000'; end if;
  return query
  with ordered as (
    select g.*,
      row_number() over(
        partition by g.user_id
        order by g.score_points desc, g.duration_ms asc, g.finished_at asc, g.id
      ) as own_order
    from public.expo_games g
    where g.challenge_id=p_challenge_id and g.valid_for_ranking
  ), best as (
    select * from ordered where own_order=1
  ), ranked as (
    select b.*,
      row_number() over(order by b.score_points desc, b.duration_ms asc, b.finished_at asc, b.id) as ranking_position
    from best b
  )
  select r.ranking_position,
    p.alias || '#' || case when length(p.public_code::text)<4 then lpad(p.public_code::text,4,'0') else p.public_code::text end as display_name,
    r.score_points,r.duration_ms,r.finished_at
  from ranked r join public.profiles p on p.user_id=r.user_id
  order by r.ranking_position;
end;
$$;

-- Las funciones con privilegios elevados viven en private (esquema no expuesto).
-- public solo contiene wrappers SECURITY INVOKER para el Data API.
revoke all on function private.start_expo_game_impl(uuid,text) from public,anon,authenticated;
revoke all on function private.get_expo_game_state_impl(uuid) from public,anon,authenticated;
revoke all on function private.answer_expo_question_impl(uuid,text,text) from public,anon,authenticated;
revoke all on function private.finish_expo_game_impl(uuid,boolean) from public,anon,authenticated;
revoke all on function private.get_expo_ranking_impl(text) from public,anon,authenticated;
grant usage on schema private to authenticated;
grant execute on function private.start_expo_game_impl(uuid,text) to authenticated;
grant execute on function private.get_expo_game_state_impl(uuid) to authenticated;
grant execute on function private.answer_expo_question_impl(uuid,text,text) to authenticated;
grant execute on function private.finish_expo_game_impl(uuid,boolean) to authenticated;
grant execute on function private.get_expo_ranking_impl(text) to authenticated;

create or replace function public.start_expo_game(p_game_id uuid,p_challenge_id text)
returns public.expo_games
language sql volatile security invoker set search_path=''
as $$ select private.start_expo_game_impl(p_game_id,p_challenge_id); $$;

create or replace function public.get_expo_game_state(p_game_id uuid)
returns jsonb
language sql volatile security invoker set search_path=''
as $$ select private.get_expo_game_state_impl(p_game_id); $$;

create or replace function public.answer_expo_question(p_game_id uuid,p_question_id text,p_option_id text)
returns jsonb
language sql volatile security invoker set search_path=''
as $$ select private.answer_expo_question_impl(p_game_id,p_question_id,p_option_id); $$;

create or replace function public.finish_expo_game(p_game_id uuid,p_incomplete boolean default false)
returns public.expo_games
language sql volatile security invoker set search_path=''
as $$ select private.finish_expo_game_impl(p_game_id,p_incomplete); $$;

create or replace function public.get_expo_ranking(p_challenge_id text)
returns table("position" bigint,display_name text,score_points integer,duration_ms bigint,finished_at timestamptz)
language sql stable security invoker set search_path=''
as $$ select * from private.get_expo_ranking_impl(p_challenge_id); $$;

revoke all on function public.start_expo_game(uuid,text) from public,anon,authenticated;
revoke all on function public.get_expo_game_state(uuid) from public,anon,authenticated;
revoke all on function public.answer_expo_question(uuid,text,text) from public,anon,authenticated;
revoke all on function public.finish_expo_game(uuid,boolean) from public,anon,authenticated;
revoke all on function public.get_expo_ranking(text) from public,anon,authenticated;
grant execute on function public.start_expo_game(uuid,text) to authenticated;
grant execute on function public.get_expo_game_state(uuid) to authenticated;
grant execute on function public.answer_expo_question(uuid,text,text) to authenticated;
grant execute on function public.finish_expo_game(uuid,boolean) to authenticated;
grant execute on function public.get_expo_ranking(text) to authenticated;

-- Evento y desafío de la Expo Técnica 2026.
insert into public.expo_events(id,title,description,starts_at,ends_at,publication_status)
values(
  'expo-tecnica-2026','Expo Técnica 2026',
  'Competencia de Duo Cod para demostrar conocimientos básicos de desarrollo web.',
  '2026-11-01 08:00:00-03','2026-12-20 20:00:00-03','published'
);

insert into public.expo_challenges(
  id,event_id,title,description,difficulty,duration_seconds,points_per_correct,
  max_attempts,question_count,reconnect_grace_seconds,publication_status
) values (
  'expo-web-2026','expo-tecnica-2026','Desafío Fundamentos Web',
  'Diez preguntas de HTML, CSS y JavaScript. El ranking usa el mejor intento válido.',
  'medium',480,100,2,10,90,'published'
);

insert into private.expo_questions(id,challenge_id,prompt,position) values
('expo-web-q01','expo-web-2026','¿Qué etiqueta HTML se utiliza para crear un enlace?',1),
('expo-web-q02','expo-web-2026','¿Qué propiedad CSS cambia el color del texto?',2),
('expo-web-q03','expo-web-2026','¿Qué palabra clave de JavaScript declara una referencia que no puede reasignarse?',3),
('expo-web-q04','expo-web-2026','¿Qué operador de JavaScript compara valor y tipo?',4),
('expo-web-q05','expo-web-2026','¿Qué método agrega un elemento al final de un arreglo en JavaScript?',5),
('expo-web-q06','expo-web-2026','¿Qué método obtiene un elemento del DOM por su id?',6),
('expo-web-q07','expo-web-2026','¿Qué regla de CSS permite aplicar estilos según el tamaño de pantalla?',7),
('expo-web-q08','expo-web-2026','¿Qué evento suele utilizarse para responder a la pulsación de un botón?',8),
('expo-web-q09','expo-web-2026','¿Qué método convierte un texto JSON válido en un objeto JavaScript?',9),
('expo-web-q10','expo-web-2026','¿Qué devuelve normalmente fetch() antes de resolver la respuesta HTTP?',10);

insert into private.expo_options(id,question_id,label,position) values
('expo-web-q01-a','expo-web-q01','<link>',1),('expo-web-q01-b','expo-web-q01','<a>',2),('expo-web-q01-c','expo-web-q01','<href>',3),('expo-web-q01-d','expo-web-q01','<nav>',4),
('expo-web-q02-a','expo-web-q02','font-color',1),('expo-web-q02-b','expo-web-q02','text-color',2),('expo-web-q02-c','expo-web-q02','color',3),('expo-web-q02-d','expo-web-q02','foreground',4),
('expo-web-q03-a','expo-web-q03','var',1),('expo-web-q03-b','expo-web-q03','const',2),('expo-web-q03-c','expo-web-q03','static',3),('expo-web-q03-d','expo-web-q03','fixed',4),
('expo-web-q04-a','expo-web-q04','==',1),('expo-web-q04-b','expo-web-q04','=',2),('expo-web-q04-c','expo-web-q04','===',3),('expo-web-q04-d','expo-web-q04','!=',4),
('expo-web-q05-a','expo-web-q05','push()',1),('expo-web-q05-b','expo-web-q05','pop()',2),('expo-web-q05-c','expo-web-q05','shift()',3),('expo-web-q05-d','expo-web-q05','concatOne()',4),
('expo-web-q06-a','expo-web-q06','document.getElementById()',1),('expo-web-q06-b','expo-web-q06','document.findId()',2),('expo-web-q06-c','expo-web-q06','window.getId()',3),('expo-web-q06-d','expo-web-q06','document.id()',4),
('expo-web-q07-a','expo-web-q07','@screen',1),('expo-web-q07-b','expo-web-q07','@media',2),('expo-web-q07-c','expo-web-q07','@responsive',3),('expo-web-q07-d','expo-web-q07','@viewport-only',4),
('expo-web-q08-a','expo-web-q08','hover',1),('expo-web-q08-b','expo-web-q08','change',2),('expo-web-q08-c','expo-web-q08','click',3),('expo-web-q08-d','expo-web-q08','load',4),
('expo-web-q09-a','expo-web-q09','JSON.stringify()',1),('expo-web-q09-b','expo-web-q09','JSON.parse()',2),('expo-web-q09-c','expo-web-q09','JSON.object()',3),('expo-web-q09-d','expo-web-q09','JSON.decodeText()',4),
('expo-web-q10-a','expo-web-q10','Un Promise',1),('expo-web-q10-b','expo-web-q10','Un string',2),('expo-web-q10-c','expo-web-q10','Un elemento DOM',3),('expo-web-q10-d','expo-web-q10','Siempre null',4);

insert into private.expo_solutions(question_id,correct_option_id) values
('expo-web-q01','expo-web-q01-b'),
('expo-web-q02','expo-web-q02-c'),
('expo-web-q03','expo-web-q03-b'),
('expo-web-q04','expo-web-q04-c'),
('expo-web-q05','expo-web-q05-a'),
('expo-web-q06','expo-web-q06-a'),
('expo-web-q07','expo-web-q07-b'),
('expo-web-q08','expo-web-q08-c'),
('expo-web-q09','expo-web-q09-b'),
('expo-web-q10','expo-web-q10-a');

commit;

-- ==========================================================
-- MIGRACION: 202611110004_public_ranking_admin.sql
-- ==========================================================
-- Etapa 7: ranking público Realtime + administración de contenidos y Expo.
-- Mantiene los datos competitivos privados y los permisos administrativos en el servidor.
begin;

-- ---------------------------------------------------------------------------
-- ADMINISTRADORES: la autorización NO depende de profiles ni de user_metadata.
-- El primer administrador se incorpora manualmente desde SQL Editor; luego los
-- administradores existentes pueden asignar o revocar permisos mediante RPC.
-- ---------------------------------------------------------------------------
create table if not exists private.admin_members (
  user_id uuid primary key references auth.users(id) on delete cascade,
  granted_at timestamptz not null default now(),
  granted_by uuid references auth.users(id) on delete set null
);
revoke all on private.admin_members from public, anon, authenticated;
alter table private.admin_members enable row level security;

create or replace function private.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select (select auth.uid()) is not null
    and exists (
      select 1 from private.admin_members a
      where a.user_id = (select auth.uid())
    );
$$;
revoke all on function private.is_admin() from public, anon, authenticated;
grant usage on schema private to authenticated;
grant execute on function private.is_admin() to authenticated;

create or replace function public.is_codepath_admin()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$ select private.is_admin(); $$;
revoke all on function public.is_codepath_admin() from public, anon, authenticated;
grant execute on function public.is_codepath_admin() to authenticated;

create or replace function private.admin_set_member_impl(p_user_id uuid, p_enabled boolean)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if not private.is_admin() then
    raise exception 'Se requiere permiso de administrador.' using errcode='42501';
  end if;
  if p_user_id is null or not exists(select 1 from auth.users u where u.id=p_user_id) then
    raise exception 'Usuario inexistente.' using errcode='P0002';
  end if;
  if p_enabled then
    insert into private.admin_members(user_id,granted_by)
    values(p_user_id,v_uid)
    on conflict(user_id) do nothing;
  else
    if p_user_id=v_uid then
      raise exception 'No podés quitarte tu propio permiso desde el panel.' using errcode='22023';
    end if;
    delete from private.admin_members where user_id=p_user_id;
  end if;
end;
$$;
revoke all on function private.admin_set_member_impl(uuid,boolean) from public,anon,authenticated;
grant execute on function private.admin_set_member_impl(uuid,boolean) to authenticated;

create or replace function public.admin_set_member(p_user_id uuid,p_enabled boolean)
returns void language sql volatile security invoker set search_path=''
as $$ select private.admin_set_member_impl(p_user_id,p_enabled); $$;
revoke all on function public.admin_set_member(uuid,boolean) from public,anon,authenticated;
grant execute on function public.admin_set_member(uuid,boolean) to authenticated;

create or replace function private.admin_list_members_impl()
returns table(user_id uuid, granted_at timestamptz, granted_by uuid)
language plpgsql stable security definer set search_path=''
as $$
begin
  if not private.is_admin() then raise exception 'Se requiere permiso de administrador.' using errcode='42501'; end if;
  return query select a.user_id,a.granted_at,a.granted_by from private.admin_members a order by a.granted_at;
end;
$$;
revoke all on function private.admin_list_members_impl() from public,anon,authenticated;
grant execute on function private.admin_list_members_impl() to authenticated;
create or replace function public.admin_list_members()
returns table(user_id uuid, granted_at timestamptz, granted_by uuid)
language sql stable security invoker set search_path=''
as $$ select * from private.admin_list_members_impl(); $$;
revoke all on function public.admin_list_members() from public,anon,authenticated;
grant execute on function public.admin_list_members() to authenticated;

-- ---------------------------------------------------------------------------
-- CONTENIDOS EDUCATIVOS: los administradores pueden ver borradores y escribir.
-- La lectura pública anterior continúa limitada a contenidos publicados.
-- ---------------------------------------------------------------------------
grant insert, update on public.courses, public.units, public.lessons, public.questions, public.answer_options to authenticated;

create policy admin_courses_manage on public.courses for all to authenticated
using ((select private.is_admin())) with check ((select private.is_admin()));
create policy admin_units_manage on public.units for all to authenticated
using ((select private.is_admin())) with check ((select private.is_admin()));
create policy admin_lessons_manage on public.lessons for all to authenticated
using ((select private.is_admin())) with check ((select private.is_admin()));
create policy admin_questions_manage on public.questions for all to authenticated
using ((select private.is_admin())) with check ((select private.is_admin()));
create policy admin_answer_options_manage on public.answer_options for all to authenticated
using ((select private.is_admin())) with check ((select private.is_admin()));

-- Las opciones de una misma pregunta deben ser distintas también por texto.
create unique index if not exists answer_options_unique_normalized_label
  on public.answer_options(question_id, lower(btrim(label)));

-- Una pregunta publicada debe estar completa: al menos dos opciones distintas y
-- exactamente una solución privada apuntando a una de esas opciones.
create or replace function private.validate_question_publish()
returns trigger language plpgsql security definer set search_path=''
as $$
declare v_options integer; v_solution integer;
begin
  if new.publication_status='published' and (tg_op='INSERT' or old.publication_status is distinct from new.publication_status) then
    select count(*)::int into v_options from public.answer_options o where o.question_id=new.id;
    select count(*)::int into v_solution from private.solutions s where s.question_id=new.id;
    if v_options < 2 then raise exception 'La pregunta necesita al menos dos opciones antes de publicarse.' using errcode='23514'; end if;
    if v_solution <> 1 then raise exception 'La pregunta necesita exactamente una respuesta correcta antes de publicarse.' using errcode='23514'; end if;
  end if;
  return new;
end;
$$;
revoke all on function private.validate_question_publish() from public,anon,authenticated;
drop trigger if exists validate_question_publish_trigger on public.questions;
create trigger validate_question_publish_trigger before insert or update of publication_status on public.questions
for each row execute function private.validate_question_publish();

-- Una lección publicada debe contener al menos una pregunta publicada y todas sus
-- preguntas publicadas deben contar con opciones y solución.
create or replace function private.validate_lesson_publish()
returns trigger language plpgsql security definer set search_path=''
as $$
declare v_questions integer; v_invalid integer;
begin
  if new.publication_status='published' and (tg_op='INSERT' or old.publication_status is distinct from new.publication_status) then
    select count(*)::int into v_questions from public.questions q
      where q.lesson_id=new.id and q.publication_status='published';
    if v_questions < 1 then raise exception 'La lección necesita al menos una pregunta publicada.' using errcode='23514'; end if;
    select count(*)::int into v_invalid
    from public.questions q
    where q.lesson_id=new.id and q.publication_status='published' and (
      (select count(*) from public.answer_options o where o.question_id=q.id) < 2
      or not exists(select 1 from private.solutions s where s.question_id=q.id)
    );
    if v_invalid > 0 then raise exception 'La lección contiene preguntas incompletas.' using errcode='23514'; end if;
  end if;
  return new;
end;
$$;
revoke all on function private.validate_lesson_publish() from public,anon,authenticated;
drop trigger if exists validate_lesson_publish_trigger on public.lessons;
create trigger validate_lesson_publish_trigger before insert or update of publication_status on public.lessons
for each row execute function private.validate_lesson_publish();

-- Mientras una lección esté publicada, no se puede quitar/mover/despublicar una
-- de sus preguntas ni mover una opción fuera de una pregunta publicada. Primero
-- se despublica el contenido padre, se edita y luego se vuelve a validar/publicar.
create or replace function private.guard_published_question_parent()
returns trigger language plpgsql security definer set search_path=''
as $$
begin
  if old.lesson_id is not null and exists(select 1 from public.lessons l where l.id=old.lesson_id and l.publication_status='published') then
    if tg_op='DELETE' or new.lesson_id is distinct from old.lesson_id or new.publication_status is distinct from 'published' then
      raise exception 'Despublicá la lección antes de quitar, mover o despublicar sus preguntas.' using errcode='23514';
    end if;
  end if;
  return case when tg_op='DELETE' then old else new end;
end;
$$;
revoke all on function private.guard_published_question_parent() from public,anon,authenticated;
drop trigger if exists guard_published_question_parent_trigger on public.questions;
create trigger guard_published_question_parent_trigger before update or delete on public.questions
for each row execute function private.guard_published_question_parent();

create or replace function private.guard_published_question_options()
returns trigger language plpgsql security definer set search_path=''
as $$
begin
  if exists(select 1 from public.questions q where q.id=old.question_id and q.publication_status='published') then
    if tg_op='DELETE' or new.question_id is distinct from old.question_id then
      raise exception 'Despublicá la pregunta antes de quitar o mover opciones.' using errcode='23514';
    end if;
  end if;
  return case when tg_op='DELETE' then old else new end;
end;
$$;
revoke all on function private.guard_published_question_options() from public,anon,authenticated;
drop trigger if exists guard_published_question_options_trigger on public.answer_options;
create trigger guard_published_question_options_trigger before update or delete on public.answer_options
for each row execute function private.guard_published_question_options();

-- Las soluciones continúan en private. Solo un administrador puede leerlas o
-- modificarlas por estas operaciones restringidas.
create or replace function private.admin_get_practice_solutions_impl()
returns table(question_id text, correct_option_id text, explanation text)
language plpgsql stable security definer set search_path=''
as $$
begin
  if not private.is_admin() then raise exception 'Se requiere permiso de administrador.' using errcode='42501'; end if;
  return query select s.question_id,s.correct_option_id,s.explanation from private.solutions s order by s.question_id;
end;
$$;
revoke all on function private.admin_get_practice_solutions_impl() from public,anon,authenticated;
grant execute on function private.admin_get_practice_solutions_impl() to authenticated;
create or replace function public.admin_get_practice_solutions()
returns table(question_id text, correct_option_id text, explanation text)
language sql stable security invoker set search_path=''
as $$ select * from private.admin_get_practice_solutions_impl(); $$;
revoke all on function public.admin_get_practice_solutions() from public,anon,authenticated;
grant execute on function public.admin_get_practice_solutions() to authenticated;

create or replace function private.admin_set_practice_solution_impl(p_question_id text,p_option_id text,p_explanation text)
returns void language plpgsql volatile security definer set search_path=''
as $$
begin
  if not private.is_admin() then raise exception 'Se requiere permiso de administrador.' using errcode='42501'; end if;
  if btrim(coalesce(p_explanation,''))='' then raise exception 'La explicación es obligatoria.' using errcode='23514'; end if;
  if not exists(select 1 from public.answer_options o where o.question_id=p_question_id and o.id=p_option_id) then
    raise exception 'La opción correcta no pertenece a la pregunta.' using errcode='22023';
  end if;
  insert into private.solutions(question_id,correct_option_id,explanation)
  values(p_question_id,p_option_id,btrim(p_explanation))
  on conflict(question_id) do update set correct_option_id=excluded.correct_option_id, explanation=excluded.explanation;
end;
$$;
revoke all on function private.admin_set_practice_solution_impl(text,text,text) from public,anon,authenticated;
grant execute on function private.admin_set_practice_solution_impl(text,text,text) to authenticated;
create or replace function public.admin_set_practice_solution(p_question_id text,p_option_id text,p_explanation text)
returns void language sql volatile security invoker set search_path=''
as $$ select private.admin_set_practice_solution_impl(p_question_id,p_option_id,p_explanation); $$;
revoke all on function public.admin_set_practice_solution(text,text,text) from public,anon,authenticated;
grant execute on function public.admin_set_practice_solution(text,text,text) to authenticated;

-- Eliminación destructiva solo para administradores, solo tras despublicar y sin
-- historial asociado. Para contenido con historial se debe mantener y archivar.
create or replace function private.admin_delete_content_impl(p_entity text,p_id text)
returns void language plpgsql volatile security definer set search_path=''
as $$
begin
  if not private.is_admin() then raise exception 'Se requiere permiso de administrador.' using errcode='42501'; end if;
  if p_entity='course' then
    if exists(select 1 from public.courses c where c.id=p_id and c.publication_status='published') then raise exception 'Despublicá el curso antes de eliminarlo.' using errcode='23503'; end if;
    if exists(select 1 from public.practice_attempts a where a.course_id=p_id) then raise exception 'El curso tiene historial y no puede eliminarse.' using errcode='23503'; end if;
    delete from public.courses where id=p_id;
  elsif p_entity='unit' then
    if exists(select 1 from public.units u where u.id=p_id and u.publication_status='published') then raise exception 'Despublicá la unidad antes de eliminarla.' using errcode='23503'; end if;
    if exists(select 1 from public.practice_attempts a join public.lessons l on l.id=a.lesson_id where l.unit_id=p_id) then raise exception 'La unidad tiene historial y no puede eliminarse.' using errcode='23503'; end if;
    delete from public.units where id=p_id;
  elsif p_entity='lesson' then
    if exists(select 1 from public.lessons l where l.id=p_id and l.publication_status='published') then raise exception 'Despublicá la lección antes de eliminarla.' using errcode='23503'; end if;
    if exists(select 1 from public.practice_attempts a where a.lesson_id=p_id) or exists(select 1 from public.lesson_progress p where p.lesson_id=p_id) then raise exception 'La lección tiene historial y no puede eliminarse.' using errcode='23503'; end if;
    delete from public.lessons where id=p_id;
  elsif p_entity='question' then
    if exists(select 1 from public.questions q where q.id=p_id and q.publication_status='published') then raise exception 'Despublicá la pregunta antes de eliminarla.' using errcode='23503'; end if;
    if exists(select 1 from public.practice_answers a where a.question_id=p_id) then raise exception 'La pregunta tiene historial y no puede eliminarse.' using errcode='23503'; end if;
    delete from public.questions where id=p_id;
  elsif p_entity='option' then
    if exists(select 1 from public.answer_options o join public.questions q on q.id=o.question_id where o.id=p_id and q.publication_status='published') then raise exception 'Despublicá la pregunta antes de eliminar opciones.' using errcode='23503'; end if;
    if exists(select 1 from public.practice_answers a where a.selected_option_id=p_id) then raise exception 'La opción tiene historial y no puede eliminarse.' using errcode='23503'; end if;
    delete from public.answer_options where id=p_id;
  else
    raise exception 'Entidad no permitida.' using errcode='22023';
  end if;
end;
$$;
revoke all on function private.admin_delete_content_impl(text,text) from public,anon,authenticated;
grant execute on function private.admin_delete_content_impl(text,text) to authenticated;
create or replace function public.admin_delete_content(p_entity text,p_id text)
returns void language sql volatile security invoker set search_path=''
as $$ select private.admin_delete_content_impl(p_entity,p_id); $$;
revoke all on function public.admin_delete_content(text,text) from public,anon,authenticated;
grant execute on function public.admin_delete_content(text,text) to authenticated;

-- ---------------------------------------------------------------------------
-- EXPO: estados operativos, congelamiento/versionado y administración.
-- ---------------------------------------------------------------------------
alter table public.expo_events add column if not exists participation_status text not null default 'preparing'
  check (participation_status in ('preparing','open','closed'));
alter table public.expo_challenges add column if not exists version integer not null default 1 check (version > 0);
alter table public.expo_challenges add column if not exists participation_enabled boolean not null default false;
alter table public.expo_challenges add column if not exists frozen_at timestamptz;

update public.expo_events set participation_status='open' where id='expo-tecnica-2026' and publication_status='published';
update public.expo_challenges set participation_enabled=true where id='expo-web-2026' and publication_status='published';
update public.expo_challenges c set frozen_at=coalesce(c.frozen_at, now())
where exists(select 1 from public.expo_games g where g.challenge_id=c.id);

grant insert, update on public.expo_events, public.expo_challenges to authenticated;
create policy admin_expo_events_manage on public.expo_events for all to authenticated
using ((select private.is_admin())) with check ((select private.is_admin()));
create policy admin_expo_challenges_manage on public.expo_challenges for all to authenticated
using ((select private.is_admin())) with check ((select private.is_admin()));

-- Una partida nueva congela reglas y banco del desafío. También valida que la
-- participación siga abierta aunque el cliente use una versión antigua.
create or replace function private.guard_expo_game_insert()
returns trigger language plpgsql security definer set search_path=''
as $$
declare v_event_status text; v_enabled boolean;
begin
  select e.participation_status,c.participation_enabled into v_event_status,v_enabled
  from public.expo_challenges c join public.expo_events e on e.id=c.event_id
  where c.id=new.challenge_id;
  if v_event_status is distinct from 'open' or not coalesce(v_enabled,false) then
    raise exception 'La participación del desafío está cerrada.' using errcode='22023';
  end if;
  update public.expo_challenges set frozen_at=coalesce(frozen_at,clock_timestamp()) where id=new.challenge_id;
  return new;
end;
$$;
revoke all on function private.guard_expo_game_insert() from public,anon,authenticated;
drop trigger if exists guard_expo_game_insert_trigger on public.expo_games;
create trigger guard_expo_game_insert_trigger before insert on public.expo_games
for each row execute function private.guard_expo_game_insert();

-- Las reglas competitivas de un desafío congelado ya no pueden cambiar. Para
-- cambiar reglas se crea otra versión/desafío, preservando resultados comparables.
create or replace function private.guard_frozen_challenge_update()
returns trigger language plpgsql security definer set search_path=''
as $$
begin
  if old.frozen_at is not null and (
    new.event_id is distinct from old.event_id or new.difficulty is distinct from old.difficulty
    or new.duration_seconds is distinct from old.duration_seconds
    or new.points_per_correct is distinct from old.points_per_correct
    or new.max_attempts is distinct from old.max_attempts
    or new.question_count is distinct from old.question_count
    or new.reconnect_grace_seconds is distinct from old.reconnect_grace_seconds
    or new.version is distinct from old.version
  ) then
    raise exception 'El desafío está congelado porque ya tiene partidas. Creá una nueva versión.' using errcode='23514';
  end if;
  return new;
end;
$$;
revoke all on function private.guard_frozen_challenge_update() from public,anon,authenticated;
drop trigger if exists guard_frozen_challenge_update_trigger on public.expo_challenges;
create trigger guard_frozen_challenge_update_trigger before update on public.expo_challenges
for each row execute function private.guard_frozen_challenge_update();

create or replace function private.assert_expo_bank_editable(p_challenge_id text)
returns void language plpgsql stable security definer set search_path=''
as $$
begin
  if not private.is_admin() then raise exception 'Se requiere permiso de administrador.' using errcode='42501'; end if;
  if not exists(select 1 from public.expo_challenges c where c.id=p_challenge_id) then raise exception 'Desafío inexistente.' using errcode='P0002'; end if;
  if exists(select 1 from public.expo_challenges c where c.id=p_challenge_id and c.frozen_at is not null) then
    raise exception 'El desafío está congelado. Creá una nueva versión para modificar preguntas o reglas.' using errcode='23514';
  end if;
end;
$$;
revoke all on function private.assert_expo_bank_editable(text) from public,anon,authenticated;

create or replace function private.admin_get_expo_bank_impl(p_challenge_id text)
returns jsonb language plpgsql stable security definer set search_path=''
as $$
declare v_result jsonb;
begin
  if not private.is_admin() then raise exception 'Se requiere permiso de administrador.' using errcode='42501'; end if;
  select coalesce(jsonb_agg(jsonb_build_object(
    'id',q.id,'prompt',q.prompt,'position',q.position,
    'correct_option_id',s.correct_option_id,
    'options',(select coalesce(jsonb_agg(jsonb_build_object('id',o.id,'label',o.label,'position',o.position) order by o.position),'[]'::jsonb)
               from private.expo_options o where o.question_id=q.id)
  ) order by q.position),'[]'::jsonb)
  into v_result
  from private.expo_questions q left join private.expo_solutions s on s.question_id=q.id
  where q.challenge_id=p_challenge_id;
  return v_result;
end;
$$;
revoke all on function private.admin_get_expo_bank_impl(text) from public,anon,authenticated;
grant execute on function private.admin_get_expo_bank_impl(text) to authenticated;
create or replace function public.admin_get_expo_bank(p_challenge_id text)
returns jsonb language sql stable security invoker set search_path=''
as $$ select private.admin_get_expo_bank_impl(p_challenge_id); $$;
revoke all on function public.admin_get_expo_bank(text) from public,anon,authenticated;
grant execute on function public.admin_get_expo_bank(text) to authenticated;

create or replace function private.admin_upsert_expo_question_impl(
  p_challenge_id text,p_question_id text,p_prompt text,p_position smallint,p_options jsonb,p_correct_option_id text
)
returns void language plpgsql volatile security definer set search_path=''
as $$
declare v_count integer; v_distinct integer; v_option jsonb;
begin
  perform private.assert_expo_bank_editable(p_challenge_id);
  if btrim(coalesce(p_prompt,''))='' or p_position<1 then raise exception 'Pregunta o posición inválida.' using errcode='23514'; end if;
  if jsonb_typeof(p_options) <> 'array' then raise exception 'Las opciones deben enviarse como una lista.' using errcode='22023'; end if;
  select count(*),count(distinct lower(btrim(value->>'label'))) into v_count,v_distinct from jsonb_array_elements(p_options);
  if v_count < 2 or v_count <> v_distinct then raise exception 'Cada pregunta requiere al menos dos opciones distintas.' using errcode='23514'; end if;
  if not exists(select 1 from jsonb_array_elements(p_options) x where x->>'id'=p_correct_option_id) then
    raise exception 'Debe existir exactamente una opción correcta dentro de las opciones.' using errcode='23514';
  end if;
  insert into private.expo_questions(id,challenge_id,prompt,position)
  values(p_question_id,p_challenge_id,btrim(p_prompt),p_position)
  on conflict(id) do update set challenge_id=excluded.challenge_id,prompt=excluded.prompt,position=excluded.position;
  delete from private.expo_options where question_id=p_question_id;
  for v_option in select value from jsonb_array_elements(p_options) loop
    insert into private.expo_options(id,question_id,label,position)
    values(v_option->>'id',p_question_id,btrim(v_option->>'label'),(v_option->>'position')::smallint);
  end loop;
  insert into private.expo_solutions(question_id,correct_option_id)
  values(p_question_id,p_correct_option_id)
  on conflict(question_id) do update set correct_option_id=excluded.correct_option_id;
end;
$$;
revoke all on function private.admin_upsert_expo_question_impl(text,text,text,smallint,jsonb,text) from public,anon,authenticated;
grant execute on function private.admin_upsert_expo_question_impl(text,text,text,smallint,jsonb,text) to authenticated;
create or replace function public.admin_upsert_expo_question(
  p_challenge_id text,p_question_id text,p_prompt text,p_position smallint,p_options jsonb,p_correct_option_id text
)
returns void language sql volatile security invoker set search_path=''
as $$ select private.admin_upsert_expo_question_impl(p_challenge_id,p_question_id,p_prompt,p_position,p_options,p_correct_option_id); $$;
revoke all on function public.admin_upsert_expo_question(text,text,text,smallint,jsonb,text) from public,anon,authenticated;
grant execute on function public.admin_upsert_expo_question(text,text,text,smallint,jsonb,text) to authenticated;

create or replace function private.admin_delete_expo_question_impl(p_question_id text)
returns void language plpgsql volatile security definer set search_path=''
as $$
declare v_challenge text;
begin
  select q.challenge_id into v_challenge from private.expo_questions q where q.id=p_question_id;
  if v_challenge is null then raise exception 'Pregunta inexistente.' using errcode='P0002'; end if;
  perform private.assert_expo_bank_editable(v_challenge);
  delete from private.expo_questions where id=p_question_id;
end;
$$;
revoke all on function private.admin_delete_expo_question_impl(text) from public,anon,authenticated;
grant execute on function private.admin_delete_expo_question_impl(text) to authenticated;
create or replace function public.admin_delete_expo_question(p_question_id text)
returns void language sql volatile security invoker set search_path=''
as $$ select private.admin_delete_expo_question_impl(p_question_id); $$;
revoke all on function public.admin_delete_expo_question(text) from public,anon,authenticated;
grant execute on function public.admin_delete_expo_question(text) to authenticated;

-- ---------------------------------------------------------------------------
-- RANKING PÚBLICO MÍNIMO. No contiene emails, UUID de Auth, respuestas ni juegos.
-- Se materializa como tabla para poder usar Postgres Changes de Realtime.
-- ---------------------------------------------------------------------------
create table public.expo_public_ranking (
  event_id text not null references public.expo_events(id) on delete cascade,
  challenge_id text not null references public.expo_challenges(id) on delete cascade,
  challenge text not null,
  position integer not null check(position > 0),
  alias text not null check(btrim(alias)<>''),
  score integer not null check(score >= 0),
  primary key(event_id,challenge_id,alias),
  unique(event_id,challenge_id,position)
);
alter table public.expo_public_ranking enable row level security;
revoke all on public.expo_public_ranking from public,anon,authenticated;
grant select on public.expo_public_ranking to anon,authenticated;
create policy public_expo_ranking_read on public.expo_public_ranking for select to anon,authenticated
using (exists(
  select 1 from public.expo_events e join public.expo_challenges c on c.event_id=e.id
  where e.id=expo_public_ranking.event_id and c.id=expo_public_ranking.challenge_id
    and e.publication_status='published' and c.publication_status='published'
));

create or replace function private.refresh_expo_public_ranking(p_challenge_id text)
returns void language plpgsql volatile security definer set search_path=''
as $$
declare v_event_id text; v_title text;
begin
  select c.event_id,c.title into v_event_id,v_title from public.expo_challenges c where c.id=p_challenge_id;
  if v_event_id is null then return; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('public-ranking:'||p_challenge_id)::bigint);
  delete from public.expo_public_ranking r where r.challenge_id=p_challenge_id;
  insert into public.expo_public_ranking(event_id,challenge_id,challenge,position,alias,score)
  with ordered as (
    select g.*,row_number() over(partition by g.user_id order by g.score_points desc,g.duration_ms asc,g.finished_at asc,g.id) own_order
    from public.expo_games g where g.challenge_id=p_challenge_id and g.valid_for_ranking
  ), best as (select * from ordered where own_order=1), ranked as (
    select b.*,row_number() over(order by b.score_points desc,b.duration_ms asc,b.finished_at asc,b.id) ranking_position
    from best b
  )
  select v_event_id,p_challenge_id,v_title,r.ranking_position::int,
    p.alias||'#'||case when length(p.public_code::text)<4 then lpad(p.public_code::text,4,'0') else p.public_code::text end,
    r.score_points
  from ranked r join public.profiles p on p.user_id=r.user_id
  order by r.ranking_position;
end;
$$;
revoke all on function private.refresh_expo_public_ranking(text) from public,anon,authenticated;

create or replace function private.refresh_expo_public_ranking_trigger()
returns trigger language plpgsql volatile security definer set search_path=''
as $$
begin
  perform private.refresh_expo_public_ranking(coalesce(new.challenge_id,old.challenge_id));
  return null;
end;
$$;
revoke all on function private.refresh_expo_public_ranking_trigger() from public,anon,authenticated;
drop trigger if exists refresh_expo_public_ranking_on_game on public.expo_games;
create trigger refresh_expo_public_ranking_on_game after insert or update or delete on public.expo_games
for each row execute function private.refresh_expo_public_ranking_trigger();

create or replace function public.get_public_expo_ranking(p_event_id text)
returns table("position" integer,alias text,score integer,challenge text,challenge_id text)
language sql stable security invoker set search_path=''
as $$
  select r.position,r.alias,r.score,r.challenge,r.challenge_id
  from public.expo_public_ranking r
  where r.event_id=p_event_id
  order by r.challenge_id,r.position;
$$;
revoke all on function public.get_public_expo_ranking(text) from public,anon,authenticated;
grant execute on function public.get_public_expo_ranking(text) to anon,authenticated;

-- Carga inicial del ranking existente.
do $$ declare r record; begin
  for r in select id from public.expo_challenges loop
    perform private.refresh_expo_public_ranking(r.id);
  end loop;
end $$;

-- Postgres Changes solo sobre la tabla pública mínima, nunca sobre expo_games.
do $$
begin
  if exists(select 1 from pg_publication where pubname='supabase_realtime')
     and not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='expo_public_ranking') then
    execute 'alter publication supabase_realtime add table public.expo_public_ranking';
  end if;
end $$;

commit;

-- ==========================================================
-- MIGRACION: 202611110005_admin_workflow_hardening.sql
-- ==========================================================
-- Etapa 7B: flujo administrativo explícito y endurecimiento de gestión Expo.
-- Complementa 202611110004_public_ranking_admin.sql.
begin;

-- Cambiar el estado operativo del evento desde una operación de servidor.
create or replace function private.admin_set_event_participation_impl(
  p_event_id text,
  p_status text
)
returns public.expo_events
language plpgsql
volatile
security definer
set search_path=''
as $$
declare
  v_event public.expo_events;
begin
  if not private.is_admin() then
    raise exception 'Se requiere permiso de administrador.' using errcode='42501';
  end if;
  if p_status not in ('preparing','open','closed') then
    raise exception 'Estado operativo inválido.' using errcode='22023';
  end if;

  select * into v_event from public.expo_events where id=p_event_id for update;
  if not found then raise exception 'Evento inexistente.' using errcode='P0002'; end if;

  if p_status='open' and v_event.publication_status <> 'published' then
    raise exception 'Publicá el evento antes de habilitar la participación.' using errcode='23514';
  end if;

  update public.expo_events
     set participation_status=p_status
   where id=p_event_id
   returning * into v_event;

  -- Cerrar un evento impide iniciar nuevas partidas en todos sus desafíos.
  if p_status='closed' then
    update public.expo_challenges
       set participation_enabled=false
     where event_id=p_event_id;
  end if;

  return v_event;
end;
$$;
revoke all on function private.admin_set_event_participation_impl(text,text) from public,anon,authenticated;
grant execute on function private.admin_set_event_participation_impl(text,text) to authenticated;

create or replace function public.admin_set_event_participation(p_event_id text,p_status text)
returns public.expo_events
language sql
volatile
security invoker
set search_path=''
as $$ select private.admin_set_event_participation_impl(p_event_id,p_status); $$;
revoke all on function public.admin_set_event_participation(text,text) from public,anon,authenticated;
grant execute on function public.admin_set_event_participation(text,text) to authenticated;

-- Habilitar/deshabilitar nuevas partidas exige evento abierto, desafío publicado
-- y banco suficiente. La validación ocurre en servidor aunque se manipule el cliente.
create or replace function private.admin_set_challenge_participation_impl(
  p_challenge_id text,
  p_enabled boolean
)
returns public.expo_challenges
language plpgsql
volatile
security definer
set search_path=''
as $$
declare
  v_challenge public.expo_challenges;
  v_event public.expo_events;
  v_ready_questions integer;
begin
  if not private.is_admin() then
    raise exception 'Se requiere permiso de administrador.' using errcode='42501';
  end if;

  select * into v_challenge from public.expo_challenges where id=p_challenge_id for update;
  if not found then raise exception 'Desafío inexistente.' using errcode='P0002'; end if;

  if p_enabled then
    select * into v_event from public.expo_events where id=v_challenge.event_id;
    if v_event.publication_status <> 'published' or v_event.participation_status <> 'open' then
      raise exception 'El evento debe estar publicado y abierto.' using errcode='23514';
    end if;
    if v_challenge.publication_status <> 'published' then
      raise exception 'Publicá el desafío antes de habilitar partidas.' using errcode='23514';
    end if;

    select count(*)::int into v_ready_questions
    from private.expo_questions q
    where q.challenge_id=p_challenge_id
      and exists(select 1 from private.expo_solutions s where s.question_id=q.id)
      and (select count(*) from private.expo_options o where o.question_id=q.id) >= 2;

    if v_ready_questions < v_challenge.question_count then
      raise exception 'El banco no alcanza la cantidad de preguntas configurada.' using errcode='23514';
    end if;
  end if;

  update public.expo_challenges
     set participation_enabled=p_enabled
   where id=p_challenge_id
   returning * into v_challenge;
  return v_challenge;
end;
$$;
revoke all on function private.admin_set_challenge_participation_impl(text,boolean) from public,anon,authenticated;
grant execute on function private.admin_set_challenge_participation_impl(text,boolean) to authenticated;

create or replace function public.admin_set_challenge_participation(p_challenge_id text,p_enabled boolean)
returns public.expo_challenges
language sql
volatile
security invoker
set search_path=''
as $$ select private.admin_set_challenge_participation_impl(p_challenge_id,p_enabled); $$;
revoke all on function public.admin_set_challenge_participation(text,boolean) from public,anon,authenticated;
grant execute on function public.admin_set_challenge_participation(text,boolean) to authenticated;

-- Crear una nueva versión copia reglas y banco del desafío fuente, pero queda
-- en borrador, sin participación y sin congelamiento. Los resultados anteriores
-- continúan vinculados a la versión original.
create or replace function private.admin_clone_expo_challenge_impl(
  p_source_challenge_id text,
  p_new_challenge_id text
)
returns public.expo_challenges
language plpgsql
volatile
security definer
set search_path=''
as $$
declare
  v_source public.expo_challenges;
  v_new public.expo_challenges;
  v_new_version integer;
  q record;
  o record;
  v_new_qid text;
  v_new_oid text;
  v_source_correct text;
  v_new_correct text;
begin
  if not private.is_admin() then
    raise exception 'Se requiere permiso de administrador.' using errcode='42501';
  end if;
  if p_new_challenge_id is null or p_new_challenge_id !~ '^[a-z0-9][a-z0-9-]*$' then
    raise exception 'El ID de la nueva versión no es válido.' using errcode='23514';
  end if;
  if exists(select 1 from public.expo_challenges where id=p_new_challenge_id) then
    raise exception 'Ya existe un desafío con ese ID.' using errcode='23505';
  end if;

  select * into v_source from public.expo_challenges where id=p_source_challenge_id;
  if not found then raise exception 'Desafío origen inexistente.' using errcode='P0002'; end if;

  select coalesce(max(version),0)+1 into v_new_version
  from public.expo_challenges where event_id=v_source.event_id;

  insert into public.expo_challenges(
    id,event_id,title,description,difficulty,duration_seconds,points_per_correct,
    max_attempts,question_count,reconnect_grace_seconds,publication_status,
    version,participation_enabled,frozen_at
  ) values (
    p_new_challenge_id,v_source.event_id,v_source.title,v_source.description,v_source.difficulty,
    v_source.duration_seconds,v_source.points_per_correct,v_source.max_attempts,
    v_source.question_count,v_source.reconnect_grace_seconds,'draft',
    v_new_version,false,null
  ) returning * into v_new;

  for q in
    select * from private.expo_questions
    where challenge_id=p_source_challenge_id order by position
  loop
    v_new_qid := p_new_challenge_id || '-q-' || q.position::text;
    insert into private.expo_questions(id,challenge_id,prompt,position)
    values(v_new_qid,p_new_challenge_id,q.prompt,q.position);

    select s.correct_option_id into v_source_correct
    from private.expo_solutions s where s.question_id=q.id;
    v_new_correct := null;

    for o in select * from private.expo_options where question_id=q.id order by position loop
      v_new_oid := p_new_challenge_id || '-q-' || q.position::text || '-o-' || o.position::text;
      insert into private.expo_options(id,question_id,label,position)
      values(v_new_oid,v_new_qid,o.label,o.position);
      if o.id=v_source_correct then v_new_correct := v_new_oid; end if;
    end loop;

    if v_new_correct is not null then
      insert into private.expo_solutions(question_id,correct_option_id)
      values(v_new_qid,v_new_correct);
    end if;
  end loop;

  return v_new;
end;
$$;
revoke all on function private.admin_clone_expo_challenge_impl(text,text) from public,anon,authenticated;
grant execute on function private.admin_clone_expo_challenge_impl(text,text) to authenticated;

create or replace function public.admin_clone_expo_challenge(p_source_challenge_id text,p_new_challenge_id text)
returns public.expo_challenges
language sql
volatile
security invoker
set search_path=''
as $$ select private.admin_clone_expo_challenge_impl(p_source_challenge_id,p_new_challenge_id); $$;
revoke all on function public.admin_clone_expo_challenge(text,text) from public,anon,authenticated;
grant execute on function public.admin_clone_expo_challenge(text,text) to authenticated;

commit;

-- ==========================================================
-- CONTENIDO INICIAL: seed.sql
-- ==========================================================
-- Generado con npm run db:seed:generate. Carga inicial, no sobrescribe ediciones del equipo.
begin;

-- Solo se publican las filas nuevas, una vez cargadas opciones y soluciones.
create temporary table duocod_seed_publications (
  entity text not null,
  id text not null,
  publication_status text not null
) on commit drop;

insert into public.courses (id, name, description, category, visual_label, visual_caption, position, publication_status) values
('qbasic', 'QBasic', 'Aprendé los fundamentos de la programación con instrucciones, variables, condiciones y repeticiones.', 'Programación', 'QB', 'Tus primeros programas', 1, 'published'),
('javascript', 'JavaScript', 'Aprendé a programar para la web con variables, operadores, condiciones, bucles y funciones.', 'Programación', 'JS', 'Dale vida a la web', 2, 'published')
on conflict do nothing;

insert into public.units (id, course_id, title, description, icon, position, is_available, publication_status) values
('qbasic-inicio', 'qbasic', 'Primeros pasos', 'Conocé el entorno, los mensajes y las variables.', 'terminal', 1, true, 'published'),
('qbasic-datos', 'qbasic', 'Datos y decisiones', 'Pedí datos, realizá operaciones y tomá decisiones.', 'calculate', 2, true, 'published'),
('qbasic-control', 'qbasic', 'Repeticiones y lógica', 'Controlá el flujo del programa con condiciones y ciclos.', 'repeat', 3, true, 'published'),
('variables', 'javascript', 'Variables y tipos de datos', 'Guardá información y distinguí números, textos y valores lógicos.', 'inventory_2', 1, true, 'published'),
('operadores', 'javascript', 'Operadores y expresiones', 'Calculá resultados y compará valores para formar condiciones.', 'calculate', 2, true, 'published'),
('condicionales', 'javascript', 'Condicionales', 'Elegí qué instrucciones ejecutar según lo que ocurra.', 'call_split', 3, true, 'published'),
('bucles', 'javascript', 'Bucles', 'Repetí instrucciones con un contador y una condición de salida.', 'repeat', 4, true, 'published'),
('funciones', 'javascript', 'Funciones', 'Organizá instrucciones reutilizables con parámetros y retornos.', 'functions', 5, true, 'published')
on conflict do nothing;

with seed_rows (id, unit_id, title, description, content, code, position, publication_status) as (values
('qbasic-hola-mundo', 'qbasic-inicio', 'Tu primer programa', 'Mostrá mensajes con PRINT.', array['QBasic es un lenguaje de programación utilizado para aprender instrucciones básicas. Un programa se ejecuta siguiendo sus instrucciones en orden.', 'PRINT muestra un texto o un valor en pantalla. Los textos se escriben entre comillas dobles.']::text[], 'PRINT "Hola, mundo!"
PRINT "Estoy aprendiendo QBasic"', 1, 'published'),
('qbasic-variables', 'qbasic-inicio', 'Guardá información en variables', 'Usá variables para conservar valores.', array['Una variable permite guardar un dato para volver a utilizarlo. En QBasic se puede asignar un valor con LET o directamente usando el nombre de la variable.', 'Las variables numéricas guardan cantidades. Las variables de texto terminan con el signo $.']::text[], 'LET edad = 17
nombre$ = "Luz"
PRINT edad
PRINT nombre$', 2, 'published'),
('qbasic-entrada-datos', 'qbasic-datos', 'Pedí datos con INPUT', 'Recibí información escrita por quien usa el programa.', array['INPUT permite solicitar un dato y guardarlo en una variable. Se puede mostrar un mensaje antes de esperar la respuesta.', 'El nombre de la variable indica dónde queda almacenado el dato ingresado.']::text[], 'INPUT "Como te llamas? "; nombre$
PRINT "Hola "; nombre$', 1, 'published'),
('qbasic-condicionales', 'qbasic-control', 'Tomá decisiones con IF', 'Ejecutá instrucciones según una condición.', array['IF permite comprobar una condición. THEN indica qué hacer cuando se cumple y ELSE permite definir una alternativa.', 'END IF cierra el bloque condicional. Los operadores de comparación permiten evaluar números o expresiones.']::text[], 'IF nota >= 6 THEN
  PRINT "Aprobado"
ELSE
  PRINT "A seguir practicando"
END IF', 1, 'published'),
('qbasic-bucles', 'qbasic-control', 'Repetí instrucciones', 'Conocé FOR, NEXT y WHILE.', array['FOR y NEXT permiten repetir un bloque una cantidad determinada de veces mediante una variable de control.', 'WHILE repite instrucciones mientras una condición sea verdadera. Es importante que la condición pueda dejar de cumplirse.']::text[], 'FOR numero = 1 TO 3
  PRINT numero
NEXT numero', 2, 'published'),
('guardar-valores', 'variables', 'Guardá tus primeros valores', 'Conocé let y const.', array['JavaScript permite escribir instrucciones para trabajar con información. Una variable tiene un nombre y un valor.', 'let permite reasignar el valor; const impide reasignarlo. Usamos console.log para mostrarlo. Las instrucciones de estos ejemplos se leen de arriba hacia abajo.']::text[], 'let puntos = 1;
puntos = 3;
const nombre = "Ana";
console.log(puntos);', 1, 'published'),
('tipos-datos', 'variables', 'Números, textos y booleanos', 'Reconocé el tipo de cada valor.', array['Los números se escriben sin comillas. Las cadenas de texto usan comillas y los booleanos son true o false.', 'typeof permite consultar el tipo de un valor. Un número entre comillas es texto, aunque se vea como una cantidad.']::text[], 'const edad = 18;
const nombre = "Luz";
const activo = true;
console.log(typeof edad);', 2, 'published'),
('calculos', 'operadores', 'Hacé tus primeros cálculos', 'Sumá, multiplicá y agrupá operaciones.', array['Los operadores +, -, * y / permiten sumar, restar, multiplicar y dividir números.', 'La multiplicación se resuelve antes que la suma. Los paréntesis permiten cambiar el orden de las operaciones.']::text[], 'const total = 2 + 3 * 4;
const agrupado = (2 + 3) * 4;', 1, 'published'),
('comparaciones', 'operadores', 'Compará y combiná condiciones', 'Usá ===, >= y &&.', array['=== comprueba igualdad de valor y tipo. >= pregunta si un valor es mayor o igual que otro.', '&& devuelve true si ambas condiciones booleanas son verdaderas. || lo hace si al menos una lo es; ! invierte un booleano.']::text[], 'const edad = 18;
const tieneEntrada = true;
const puedeEntrar = edad >= 18 && tieneEntrada;', 2, 'published'),
('if-else', 'condicionales', 'Elegí entre dos caminos', 'Tomá decisiones con if y else.', array['if ejecuta un bloque cuando la condición es verdadera. else ofrece una alternativa si es falsa.', 'En este ejemplo se ejecuta solo uno de los dos bloques. Comparar un valor no lo modifica.']::text[], 'const puntos = 3;
if (puntos >= 5) {
  console.log("Meta alcanzada");
} else {
  console.log("Seguí practicando");
}', 1, 'published'),
('else-if', 'condicionales', 'Evaluá varias alternativas', 'Ordená decisiones con else if.', array['else if agrega otra condición cuando la anterior fue falsa. La cadena se evalúa de arriba hacia abajo.', 'Se ejecuta únicamente el primer bloque cuya condición se cumple. Si ninguna se cumple, se usa el else final.']::text[], 'const nota = 7;
if (nota >= 9) {
  console.log("Excelente");
} else if (nota >= 6) {
  console.log("Aprobado");
} else {
  console.log("A repasar");
}', 2, 'published'),
('bucle-for', 'bucles', 'Repetí con for', 'Controlá el inicio, la condición y el incremento.', array['for agrupa un inicio, una condición y una actualización. Antes de cada vuelta comprueba la condición.', 'i++ aumenta el contador en uno al terminar la vuelta. En i < 3, el valor 3 queda fuera del recorrido.']::text[], 'for (let i = 0; i < 3; i++) {
  console.log(i);
}', 1, 'published'),
('bucle-while', 'bucles', 'Repetí mientras se cumpla una condición', 'Reconocé cuándo se detiene un while.', array['while comprueba la condición antes de cada vuelta. Si es falsa desde el principio, no ejecuta el cuerpo.', 'Hay que actualizar los valores que permiten terminar. Si la condición nunca deja de ser verdadera, el bucle puede continuar indefinidamente.']::text[], 'let intentos = 0;
while (intentos < 2) {
  intentos++;
}
console.log(intentos);', 2, 'published'),
('parametros', 'funciones', 'Pasá información a una función', 'Definí parámetros y llamá a una función.', array['Una función agrupa instrucciones con un nombre. Declararla prepara ese bloque; una llamada lo ejecuta.', 'Los parámetros reciben los argumentos de cada llamada. return entrega un valor al código que llamó a la función.']::text[], 'function doble(numero) {
  return numero * 2;
}
const resultado = doble(4);', 1, 'published'),
('retornos', 'funciones', 'Usá el resultado de una función', 'Diferenciá return de mostrar un mensaje.', array['return devuelve un valor y termina esa llamada a la función. console.log muestra un mensaje, pero no sustituye a return.', 'Podés guardar el resultado de una llamada y usarlo en otra expresión. Cada llamada puede recibir argumentos diferentes.']::text[], 'function sumar(a, b) {
  return a + b;
}
const total = sumar(2, 3) + 1;', 2, 'published')
), inserted as (
  insert into public.lessons (id, unit_id, title, description, content, code, position, publication_status)
  select s.id, s.unit_id, s.title, s.description, s.content, s.code, s.position, 'draft' from seed_rows s
  on conflict do nothing
  returning id
)
insert into pg_temp.duocod_seed_publications (entity, id, publication_status)
select 'lessons', s.id, s.publication_status
from seed_rows s join inserted i on i.id = s.id;

with seed_rows (id, lesson_id, intro_course_id, title, prompt, concept, code, position, publication_status) as (values
('qbasic-print-text', 'qbasic-hola-mundo', null, null, '¿Qué instrucción muestra un mensaje en pantalla?', null, null, 1, 'published'),
('qbasic-quotes', 'qbasic-hola-mundo', null, null, '¿Cómo se escribe un texto para PRINT?', null, null, 2, 'published'),
('qbasic-order', 'qbasic-hola-mundo', null, null, '¿En qué orden se ejecutan estas instrucciones?', null, null, 3, 'published'),
('qbasic-variable-value', 'qbasic-variables', null, null, '¿Qué valor guarda edad después de LET edad = 17?', null, null, 1, 'published'),
('qbasic-string-variable', 'qbasic-variables', null, null, '¿Qué indica el signo $ al final de nombre$?', null, null, 2, 'published'),
('qbasic-let', 'qbasic-variables', null, null, '¿Para qué se utiliza LET?', null, null, 3, 'published'),
('qbasic-input-purpose', 'qbasic-entrada-datos', null, null, '¿Para qué sirve INPUT?', null, null, 1, 'published'),
('qbasic-input-store', 'qbasic-entrada-datos', null, null, '¿Dónde queda guardado el dato ingresado?', null, null, 2, 'published'),
('qbasic-input-text', 'qbasic-entrada-datos', null, null, '¿Qué tipo de variable usarías para guardar un nombre?', null, null, 3, 'published'),
('qbasic-if', 'qbasic-condicionales', null, null, '¿Qué palabra inicia una condición?', null, null, 1, 'published'),
('qbasic-then', 'qbasic-condicionales', null, null, '¿Qué indica THEN?', null, null, 2, 'published'),
('qbasic-else', 'qbasic-condicionales', null, null, '¿Cuándo se ejecuta ELSE?', null, null, 3, 'published'),
('qbasic-for', 'qbasic-bucles', null, null, '¿Qué estructura permite repetir una cantidad determinada de veces?', null, null, 1, 'published'),
('qbasic-next', 'qbasic-bucles', null, null, '¿Qué función cumple NEXT?', null, null, 2, 'published'),
('qbasic-while', 'qbasic-bucles', null, null, '¿Cuándo continúa un ciclo WHILE?', null, null, 3, 'published'),
('js-let', 'guardar-valores', null, null, '¿Qué valor muestra console.log(puntos)?', null, null, 1, 'published'),
('js-const', 'guardar-valores', null, null, '¿Qué declaración elegirías para un valor que no vas a reasignar?', null, null, 2, 'published'),
('js-log-name', 'guardar-valores', null, null, '¿Qué instrucción muestra el valor guardado en nombre?', null, null, 3, 'published'),
('js-reassign', 'guardar-valores', null, null, '¿Qué declaración permite cambiar su valor después?', null, null, 4, 'published'),
('js-type-number', 'tipos-datos', null, null, '¿Qué devuelve typeof edad?', null, null, 1, 'published'),
('js-type-boolean', 'tipos-datos', null, null, '¿Cuál de estos valores es booleano?', null, null, 2, 'published'),
('js-type-string', 'tipos-datos', null, null, '¿Qué devuelve typeof "18"?', null, null, 3, 'published'),
('js-type-name', 'tipos-datos', null, null, '¿Qué devuelve typeof nombre en el ejemplo?', null, null, 4, 'published'),
('js-priority', 'calculos', null, null, '¿Cuánto vale total?', null, null, 1, 'published'),
('js-parentheses', 'calculos', null, null, '¿Cuánto vale agrupado?', null, null, 2, 'published'),
('js-subtract', 'calculos', null, null, '¿Cuánto da 8 - 3?', null, 'const diferencia = 8 - 3;', 3, 'published'),
('js-divide', 'calculos', null, null, '¿Cuánto da 12 / 4?', null, 'const partes = 12 / 4;', 4, 'published'),
('js-and', 'comparaciones', null, null, '¿Cuánto vale puedeEntrar?', null, null, 1, 'published'),
('js-strict', 'comparaciones', null, null, '¿Qué resultado da 5 === "5"?', null, null, 2, 'published'),
('js-or', 'comparaciones', null, null, '¿Qué devuelve false || true?', null, null, 3, 'published'),
('js-not', 'comparaciones', null, null, '¿Qué devuelve !true?', null, null, 4, 'published'),
('js-else', 'if-else', null, null, '¿Qué mensaje se muestra con puntos = 3?', null, null, 1, 'published'),
('js-boundary', 'if-else', null, null, 'Si puntos fuera 5, ¿qué mensaje se mostraría?', null, null, 2, 'published'),
('js-if-high', 'if-else', null, null, 'Con puntos = 8, ¿qué bloque se ejecuta?', null, null, 3, 'published'),
('js-if-value', 'if-else', null, null, 'Después de comparar puntos >= 5, ¿cambia el valor de puntos?', null, null, 4, 'published'),
('js-else-if', 'else-if', null, null, '¿Qué texto se muestra con nota = 7?', null, null, 1, 'published'),
('js-first-branch', 'else-if', null, null, 'Con nota = 10, ¿cuántos mensajes se muestran?', null, null, 2, 'published'),
('js-low-grade', 'else-if', null, null, '¿Qué se muestra si nota vale 4?', null, null, 3, 'published'),
('js-grade-six', 'else-if', null, null, '¿Qué se muestra con nota = 6?', null, null, 4, 'published'),
('js-for-count', 'bucle-for', null, null, '¿Cuántas veces se ejecuta console.log?', null, null, 1, 'published'),
('js-for-last', 'bucle-for', null, null, '¿Cuál es el último número que se muestra?', null, null, 2, 'published'),
('js-for-first', 'bucle-for', null, null, '¿Cuál es el primer valor que se muestra?', null, null, 3, 'published'),
('js-for-increment', 'bucle-for', null, null, '¿Qué hace i++ al terminar una vuelta?', null, null, 4, 'published'),
('js-while-end', 'bucle-while', null, null, '¿Qué valor tiene intentos al terminar?', null, null, 1, 'published'),
('js-while-infinite', 'bucle-while', null, null, '¿Qué pasaría si se quitara intentos++ de este ejemplo?', null, null, 2, 'published'),
('js-while-zero', 'bucle-while', null, null, 'Si intentos empezara en 2, ¿cuántas vueltas daría?', null, null, 3, 'published'),
('js-while-one', 'bucle-while', null, null, 'Si intentos empezara en 1, ¿cuántas vueltas daría?', null, null, 4, 'published'),
('js-parameter-name', 'parametros', null, null, '¿Cuál es el parámetro de doble?', null, null, 1, 'published'),
('js-call-result', 'parametros', null, null, '¿Cuánto vale resultado?', null, null, 2, 'published'),
('js-argument', 'parametros', null, null, 'En doble(4), ¿cuál es el argumento?', null, null, 3, 'published'),
('js-double-six', 'parametros', null, null, '¿Qué devuelve doble(6)?', null, null, 4, 'published'),
('js-return', 'retornos', null, null, '¿Cuánto vale total?', null, null, 1, 'published'),
('js-return-purpose', 'retornos', null, null, '¿Para qué se usa return en este ejemplo?', null, null, 2, 'published'),
('js-return-call', 'retornos', null, null, '¿Qué devuelve sumar(4, 2)?', null, null, 3, 'published'),
('js-return-end', 'retornos', null, null, '¿Qué pasa al ejecutar return en una función?', null, null, 4, 'published'),
('javascript-variable', null, 'javascript', 'Guardá un valor', '¿Qué número muestra console.log?', 'Una variable permite guardar un valor. let permite cambiarlo y el operador + suma números.', 'let puntos = 2;
puntos = puntos + 3;
console.log(puntos);', 1, 'published'),
('javascript-condition', null, 'javascript', 'Tomá una decisión', '¿Qué ocurre al ejecutar este código?', 'if ejecuta un bloque cuando su condición es verdadera. El operador >= compara si el valor de la izquierda es mayor o igual al de la derecha.', 'const edad = 18;
if (edad >= 18) {
  console.log("Puede ingresar");
}', 2, 'published'),
('javascript-function', null, 'javascript', 'Reutilizá una idea', '¿Qué valor devuelve doble(4)?', 'Una función agrupa instrucciones. Sus parámetros reciben valores y return devuelve el resultado de la llamada.', 'function doble(numero) {
  return numero * 2;
}
console.log(doble(4));', 3, 'published')
), inserted as (
  insert into public.questions (id, lesson_id, intro_course_id, title, prompt, concept, code, position, publication_status)
  select s.id, s.lesson_id, s.intro_course_id, s.title, s.prompt, s.concept, s.code, s.position, 'draft' from seed_rows s
  on conflict do nothing
  returning id
)
insert into pg_temp.duocod_seed_publications (entity, id, publication_status)
select 'questions', s.id, s.publication_status
from seed_rows s join inserted i on i.id = s.id;

insert into public.answer_options (id, question_id, label, position) values
('qbasic-print-text-op-1', 'qbasic-print-text', 'INPUT', 1),
('qbasic-print-text-op-2', 'qbasic-print-text', 'PRINT', 2),
('qbasic-print-text-op-3', 'qbasic-print-text', 'LET', 3),
('qbasic-quotes-op-1', 'qbasic-quotes', 'Entre comillas dobles', 1),
('qbasic-quotes-op-2', 'qbasic-quotes', 'Entre corchetes', 2),
('qbasic-quotes-op-3', 'qbasic-quotes', 'Sin ningún signo', 3),
('qbasic-order-op-1', 'qbasic-order', 'De abajo hacia arriba', 1),
('qbasic-order-op-2', 'qbasic-order', 'En orden aleatorio', 2),
('qbasic-order-op-3', 'qbasic-order', 'De arriba hacia abajo', 3),
('qbasic-variable-value-op-1', 'qbasic-variable-value', '17', 1),
('qbasic-variable-value-op-2', 'qbasic-variable-value', 'edad', 2),
('qbasic-variable-value-op-3', 'qbasic-variable-value', '0', 3),
('qbasic-string-variable-op-1', 'qbasic-string-variable', 'Que es una constante', 1),
('qbasic-string-variable-op-2', 'qbasic-string-variable', 'Que guarda texto', 2),
('qbasic-string-variable-op-3', 'qbasic-string-variable', 'Que guarda una fecha', 3),
('qbasic-let-op-1', 'qbasic-let', 'Para mostrar un mensaje', 1),
('qbasic-let-op-2', 'qbasic-let', 'Para repetir instrucciones', 2),
('qbasic-let-op-3', 'qbasic-let', 'Para asignar un valor', 3),
('qbasic-input-purpose-op-1', 'qbasic-input-purpose', 'Para recibir un dato', 1),
('qbasic-input-purpose-op-2', 'qbasic-input-purpose', 'Para borrar una variable', 2),
('qbasic-input-purpose-op-3', 'qbasic-input-purpose', 'Para cerrar el programa', 3),
('qbasic-input-store-op-1', 'qbasic-input-store', 'En PRINT', 1),
('qbasic-input-store-op-2', 'qbasic-input-store', 'En la variable indicada', 2),
('qbasic-input-store-op-3', 'qbasic-input-store', 'En el nombre del programa', 3),
('qbasic-input-text-op-1', 'qbasic-input-text', 'Una variable numérica', 1),
('qbasic-input-text-op-2', 'qbasic-input-text', 'Una etiqueta', 2),
('qbasic-input-text-op-3', 'qbasic-input-text', 'Una variable terminada en $', 3),
('qbasic-if-op-1', 'qbasic-if', 'PRINT', 1),
('qbasic-if-op-2', 'qbasic-if', 'IF', 2),
('qbasic-if-op-3', 'qbasic-if', 'INPUT', 3),
('qbasic-then-op-1', 'qbasic-then', 'El bloque que se ejecuta si se cumple la condición', 1),
('qbasic-then-op-2', 'qbasic-then', 'El final del programa', 2),
('qbasic-then-op-3', 'qbasic-then', 'Una variable de texto', 3),
('qbasic-else-op-1', 'qbasic-else', 'Siempre antes de IF', 1),
('qbasic-else-op-2', 'qbasic-else', 'Cuando el programa inicia', 2),
('qbasic-else-op-3', 'qbasic-else', 'Cuando la condición no se cumple', 3),
('qbasic-for-op-1', 'qbasic-for', 'IF', 1),
('qbasic-for-op-2', 'qbasic-for', 'FOR...NEXT', 2),
('qbasic-for-op-3', 'qbasic-for', 'INPUT', 3),
('qbasic-next-op-1', 'qbasic-next', 'Avanza el ciclo FOR', 1),
('qbasic-next-op-2', 'qbasic-next', 'Muestra un texto', 2),
('qbasic-next-op-3', 'qbasic-next', 'Declara una variable de texto', 3),
('qbasic-while-op-1', 'qbasic-while', 'Cuando se cierra la ventana', 1),
('qbasic-while-op-2', 'qbasic-while', 'Una sola vez siempre', 2),
('qbasic-while-op-3', 'qbasic-while', 'Mientras la condición sea verdadera', 3),
('js-let-op-1', 'js-let', '1', 1),
('js-let-op-2', 'js-let', '3', 2),
('js-let-op-3', 'js-let', 'Ana', 3),
('js-const-op-1', 'js-const', 'const', 1),
('js-const-op-2', 'js-const', 'let', 2),
('js-const-op-3', 'js-const', 'console.log', 3),
('js-log-name-op-1', 'js-log-name', 'console.log(nombre);', 1),
('js-log-name-op-2', 'js-log-name', 'let nombre;', 2),
('js-log-name-op-3', 'js-log-name', 'console.log(puntos);', 3),
('js-reassign-op-1', 'js-reassign', 'const', 1),
('js-reassign-op-2', 'js-reassign', 'let', 2),
('js-reassign-op-3', 'js-reassign', 'console.log', 3),
('js-type-number-op-1', 'js-type-number', '"string"', 1),
('js-type-number-op-2', 'js-type-number', '"boolean"', 2),
('js-type-number-op-3', 'js-type-number', '"number"', 3),
('js-type-boolean-op-1', 'js-type-boolean', '"true"', 1),
('js-type-boolean-op-2', 'js-type-boolean', 'true', 2),
('js-type-boolean-op-3', 'js-type-boolean', '18', 3),
('js-type-string-op-1', 'js-type-string', '"number"', 1),
('js-type-string-op-2', 'js-type-string', '"string"', 2),
('js-type-string-op-3', 'js-type-string', '"boolean"', 3),
('js-type-name-op-1', 'js-type-name', '"string"', 1),
('js-type-name-op-2', 'js-type-name', '"number"', 2),
('js-type-name-op-3', 'js-type-name', '"boolean"', 3),
('js-priority-op-1', 'js-priority', '20', 1),
('js-priority-op-2', 'js-priority', '14', 2),
('js-priority-op-3', 'js-priority', '24', 3),
('js-parentheses-op-1', 'js-parentheses', '14', 1),
('js-parentheses-op-2', 'js-parentheses', '9', 2),
('js-parentheses-op-3', 'js-parentheses', '20', 3),
('js-subtract-op-1', 'js-subtract', '11', 1),
('js-subtract-op-2', 'js-subtract', '24', 2),
('js-subtract-op-3', 'js-subtract', '5', 3),
('js-divide-op-1', 'js-divide', '3', 1),
('js-divide-op-2', 'js-divide', '8', 2),
('js-divide-op-3', 'js-divide', '48', 3),
('js-and-op-1', 'js-and', 'true', 1),
('js-and-op-2', 'js-and', 'false', 2),
('js-and-op-3', 'js-and', '18', 3),
('js-strict-op-1', 'js-strict', 'true', 1),
('js-strict-op-2', 'js-strict', 'false', 2),
('js-strict-op-3', 'js-strict', '10', 3),
('js-or-op-1', 'js-or', 'false', 1),
('js-or-op-2', 'js-or', 'true', 2),
('js-or-op-3', 'js-or', '0', 3),
('js-not-op-1', 'js-not', 'true', 1),
('js-not-op-2', 'js-not', '1', 2),
('js-not-op-3', 'js-not', 'false', 3),
('js-else-op-1', 'js-else', 'Meta alcanzada', 1),
('js-else-op-2', 'js-else', 'Los dos mensajes', 2),
('js-else-op-3', 'js-else', 'Seguí practicando', 3),
('js-boundary-op-1', 'js-boundary', 'Meta alcanzada', 1),
('js-boundary-op-2', 'js-boundary', 'Seguí practicando', 2),
('js-boundary-op-3', 'js-boundary', 'Ninguno', 3),
('js-if-high-op-1', 'js-if-high', 'if', 1),
('js-if-high-op-2', 'js-if-high', 'else', 2),
('js-if-high-op-3', 'js-if-high', 'Ambos', 3),
('js-if-value-op-1', 'js-if-value', 'Pasa a 5', 1),
('js-if-value-op-2', 'js-if-value', 'No, comparar no lo modifica', 2),
('js-if-value-op-3', 'js-if-value', 'Pasa a true', 3),
('js-else-if-op-1', 'js-else-if', 'Excelente', 1),
('js-else-if-op-2', 'js-else-if', 'Aprobado', 2),
('js-else-if-op-3', 'js-else-if', 'A repasar', 3),
('js-first-branch-op-1', 'js-first-branch', 'Tres', 1),
('js-first-branch-op-2', 'js-first-branch', 'Dos', 2),
('js-first-branch-op-3', 'js-first-branch', 'Uno', 3),
('js-low-grade-op-1', 'js-low-grade', 'Excelente', 1),
('js-low-grade-op-2', 'js-low-grade', 'Aprobado', 2),
('js-low-grade-op-3', 'js-low-grade', 'A repasar', 3),
('js-grade-six-op-1', 'js-grade-six', 'Excelente', 1),
('js-grade-six-op-2', 'js-grade-six', 'Aprobado', 2),
('js-grade-six-op-3', 'js-grade-six', 'A repasar', 3),
('js-for-count-op-1', 'js-for-count', 'Tres', 1),
('js-for-count-op-2', 'js-for-count', 'Cuatro', 2),
('js-for-count-op-3', 'js-for-count', 'Cero', 3),
('js-for-last-op-1', 'js-for-last', '3', 1),
('js-for-last-op-2', 'js-for-last', '2', 2),
('js-for-last-op-3', 'js-for-last', '0', 3),
('js-for-first-op-1', 'js-for-first', '0', 1),
('js-for-first-op-2', 'js-for-first', '1', 2),
('js-for-first-op-3', 'js-for-first', '3', 3),
('js-for-increment-op-1', 'js-for-increment', 'Disminuye i', 1),
('js-for-increment-op-2', 'js-for-increment', 'Vuelve a cero', 2),
('js-for-increment-op-3', 'js-for-increment', 'Aumenta i en uno', 3),
('js-while-end-op-1', 'js-while-end', '0', 1),
('js-while-end-op-2', 'js-while-end', '1', 2),
('js-while-end-op-3', 'js-while-end', '2', 3),
('js-while-infinite-op-1', 'js-while-infinite', 'El bucle no terminaría por sí solo', 1),
('js-while-infinite-op-2', 'js-while-infinite', 'Se repetiría una sola vez', 2),
('js-while-infinite-op-3', 'js-while-infinite', 'intentos pasaría a 2', 3),
('js-while-zero-op-1', 'js-while-zero', 'Dos', 1),
('js-while-zero-op-2', 'js-while-zero', 'Cero', 2),
('js-while-zero-op-3', 'js-while-zero', 'Una', 3),
('js-while-one-op-1', 'js-while-one', 'Una', 1),
('js-while-one-op-2', 'js-while-one', 'Dos', 2),
('js-while-one-op-3', 'js-while-one', 'Tres', 3),
('js-parameter-name-op-1', 'js-parameter-name', 'resultado', 1),
('js-parameter-name-op-2', 'js-parameter-name', 'numero', 2),
('js-parameter-name-op-3', 'js-parameter-name', '4', 3),
('js-call-result-op-1', 'js-call-result', '2', 1),
('js-call-result-op-2', 'js-call-result', '4', 2),
('js-call-result-op-3', 'js-call-result', '8', 3),
('js-argument-op-1', 'js-argument', 'numero', 1),
('js-argument-op-2', 'js-argument', 'doble', 2),
('js-argument-op-3', 'js-argument', '4', 3),
('js-double-six-op-1', 'js-double-six', '6', 1),
('js-double-six-op-2', 'js-double-six', '12', 2),
('js-double-six-op-3', 'js-double-six', '8', 3),
('js-return-op-1', 'js-return', '6', 1),
('js-return-op-2', 'js-return', '5', 2),
('js-return-op-3', 'js-return', '1', 3),
('js-return-purpose-op-1', 'js-return-purpose', 'Para repetir una instrucción', 1),
('js-return-purpose-op-2', 'js-return-purpose', 'Para devolver el resultado de la suma', 2),
('js-return-purpose-op-3', 'js-return-purpose', 'Para declarar una variable global', 3),
('js-return-call-op-1', 'js-return-call', '6', 1),
('js-return-call-op-2', 'js-return-call', '42', 2),
('js-return-call-op-3', 'js-return-call', '2', 3),
('js-return-end-op-1', 'js-return-end', 'Repite la función', 1),
('js-return-end-op-2', 'js-return-end', 'Termina esa llamada y devuelve un valor', 2),
('js-return-end-op-3', 'js-return-end', 'Solo muestra un mensaje', 3),
('javascript-variable-op-1', 'javascript-variable', '2', 1),
('javascript-variable-op-2', 'javascript-variable', '5', 2),
('javascript-variable-op-3', 'javascript-variable', '23', 3),
('javascript-condition-op-1', 'javascript-condition', 'Muestra "Puede ingresar"', 1),
('javascript-condition-op-2', 'javascript-condition', 'No muestra nada', 2),
('javascript-condition-op-3', 'javascript-condition', 'La edad cambia a 19', 3),
('javascript-function-op-1', 'javascript-function', '2', 1),
('javascript-function-op-2', 'javascript-function', '4', 2),
('javascript-function-op-3', 'javascript-function', '8', 3)
on conflict do nothing;

insert into private.solutions (question_id, correct_option_id, explanation) values
('qbasic-print-text', 'qbasic-print-text-op-2', 'PRINT muestra textos o valores en la pantalla.'),
('qbasic-quotes', 'qbasic-quotes-op-1', 'Los textos se escriben entre comillas dobles.'),
('qbasic-order', 'qbasic-order-op-3', 'En un programa sencillo, QBasic ejecuta las instrucciones en el orden en que aparecen.'),
('qbasic-variable-value', 'qbasic-variable-value-op-1', 'La asignación guarda el número 17 en la variable edad.'),
('qbasic-string-variable', 'qbasic-string-variable-op-2', 'El signo $ identifica una variable de cadena de texto.'),
('qbasic-let', 'qbasic-let-op-3', 'LET asigna un valor a una variable.'),
('qbasic-input-purpose', 'qbasic-input-purpose-op-1', 'INPUT espera que se ingrese un dato y lo guarda en una variable.'),
('qbasic-input-store', 'qbasic-input-store-op-2', 'La variable escrita después de INPUT recibe el valor ingresado.'),
('qbasic-input-text', 'qbasic-input-text-op-3', 'Los nombres son textos, por eso se utiliza una variable de cadena como nombre$.'),
('qbasic-if', 'qbasic-if-op-2', 'IF inicia la evaluación de una condición.'),
('qbasic-then', 'qbasic-then-op-1', 'THEN introduce las instrucciones que se ejecutan cuando la condición es verdadera.'),
('qbasic-else', 'qbasic-else-op-3', 'ELSE define la alternativa para cuando la condición resulta falsa.'),
('qbasic-for', 'qbasic-for-op-2', 'FOR...NEXT repite el bloque usando un contador.'),
('qbasic-next', 'qbasic-next-op-1', 'NEXT cierra la vuelta del ciclo y avanza el contador.'),
('qbasic-while', 'qbasic-while-op-3', 'WHILE repite el bloque mientras la condición evaluada sea verdadera.'),
('js-let', 'js-let-op-2', 'puntos empezó en 1, pero la segunda instrucción lo reasignó a 3.'),
('js-const', 'js-const-op-1', 'const declara una variable que no se puede reasignar. Esto no hace inmutables los objetos, tema de una etapa posterior.'),
('js-log-name', 'js-log-name-op-1', 'console.log(nombre) muestra el valor de esa variable: Ana. Declarar una variable no muestra su contenido.'),
('js-reassign', 'js-reassign-op-2', 'let permite reasignar el valor: por eso puntos puede pasar de 1 a 3.'),
('js-type-number', 'js-type-number-op-3', '18 no tiene comillas y es un número. typeof edad devuelve la cadena "number".'),
('js-type-boolean', 'js-type-boolean-op-2', 'true sin comillas es un booleano. "true" entre comillas es texto.'),
('js-type-string', 'js-type-string-op-2', 'Las comillas convierten "18" en una cadena de texto. Por eso typeof devuelve "string", aunque sus caracteres sean dígitos.'),
('js-type-name', 'js-type-name-op-1', 'nombre guarda "Luz", una cadena entre comillas. Su tipo es string.'),
('js-priority', 'js-priority-op-2', 'Primero se calcula 3 × 4 = 12. Después se suma 2: el resultado es 14.'),
('js-parentheses', 'js-parentheses-op-3', 'El paréntesis hace que 2 + 3 se resuelva primero. Luego 5 × 4 = 20.'),
('js-subtract', 'js-subtract-op-3', 'El operador - resta: ocho menos tres da cinco.'),
('js-divide', 'js-divide-op-1', 'El operador / divide. Doce dividido por cuatro es tres.'),
('js-and', 'js-and-op-1', 'edad >= 18 es verdadero y tieneEntrada también: ambas condiciones se cumplen.'),
('js-strict', 'js-strict-op-2', 'El número 5 y el texto "5" tienen tipos diferentes. La igualdad estricta devuelve false.'),
('js-or', 'js-or-op-2', '|| necesita al menos una condición verdadera. La segunda es true.'),
('js-not', 'js-not-op-3', '! invierte un booleano: la negación de true es false.'),
('js-else', 'js-else-op-3', '3 >= 5 es falso, por lo que se ejecuta el bloque else.'),
('js-boundary', 'js-boundary-op-1', 'El operador >= incluye la igualdad. Con 5 puntos se cumple la condición.'),
('js-if-high', 'js-if-high-op-1', '8 >= 5 es verdadero, por lo tanto se ejecuta el bloque if.'),
('js-if-value', 'js-if-value-op-2', 'La comparación produce un booleano sin reasignar la variable puntos.'),
('js-else-if', 'js-else-if-op-2', '7 no llega a 9, pero sí cumple nota >= 6. Se muestra Aprobado.'),
('js-first-branch', 'js-first-branch-op-3', 'La primera condición es verdadera. Sus alternativas else if y else no se ejecutan.'),
('js-low-grade', 'js-low-grade-op-3', '4 no cumple >= 9 ni >= 6. Se ejecuta el else final.'),
('js-grade-six', 'js-grade-six-op-2', 'La primera condición es falsa; la segunda incluye la igualdad, así que muestra Aprobado.'),
('js-for-count', 'js-for-count-op-1', 'El cuerpo se ejecuta con i igual a 0, 1 y 2: tres vueltas.'),
('js-for-last', 'js-for-last-op-2', 'Se muestra 2; luego i sube a 3 y la condición i < 3 deja de cumplirse.'),
('js-for-first', 'js-for-first-op-1', 'El inicio let i = 0 hace que la primera vuelta muestre cero.'),
('js-for-increment', 'js-for-increment-op-3', 'El incremento aumenta i en uno antes de comprobar la condición de la próxima vuelta.'),
('js-while-end', 'js-while-end-op-3', 'Se incrementa de 0 a 1 y luego a 2. Entonces intentos < 2 es falso.'),
('js-while-infinite', 'js-while-infinite-op-1', 'intentos seguiría valiendo 0 y la condición seguiría siendo verdadera. Por eso es importante la actualización.'),
('js-while-zero', 'js-while-zero-op-2', 'while evalúa antes de entrar: 2 < 2 es falso, por lo que no ejecuta el cuerpo.'),
('js-while-one', 'js-while-one-op-1', 'Con 1 la condición es verdadera; el incremento lo lleva a 2 y la siguiente comprobación es falsa.'),
('js-parameter-name', 'js-parameter-name-op-2', 'numero es el nombre del parámetro. En doble(4), el argumento 4 se recibe en numero.'),
('js-call-result', 'js-call-result-op-3', 'La llamada doble(4) calcula 4 × 2 y devuelve 8.'),
('js-argument', 'js-argument-op-3', '4 es el valor pasado en la llamada. numero es el parámetro que lo recibe.'),
('js-double-six', 'js-double-six-op-2', 'La función multiplica el argumento por dos: 6 × 2 = 12.'),
('js-return', 'js-return-op-1', 'sumar(2, 3) devuelve 5. Después se suma 1 y se guarda 6.'),
('js-return-purpose', 'js-return-purpose-op-2', 'return entrega a + b al lugar donde se llamó a sumar. Así se puede usar el resultado en otra expresión.'),
('js-return-call', 'js-return-call-op-1', 'Los argumentos son números. return a + b devuelve 4 + 2 = 6.'),
('js-return-end', 'js-return-end-op-2', 'return entrega el valor y termina esa llamada; console.log solo muestra un mensaje.'),
('javascript-variable', 'javascript-variable-op-2', 'Ambos valores son números. Se suman 2 y 3, y se guarda 5 en puntos.'),
('javascript-condition', 'javascript-condition-op-1', '18 es mayor o igual a 18, así que la condición es verdadera y se ejecuta console.log.'),
('javascript-function', 'javascript-function-op-3', 'El parámetro numero recibe 4. La función calcula 4 × 2 y devuelve 8.')
on conflict do nothing;

update public.questions as target
set publication_status = s.publication_status
from pg_temp.duocod_seed_publications s
where s.entity = 'questions' and target.id = s.id and s.publication_status = 'published';

update public.lessons as target
set publication_status = s.publication_status
from pg_temp.duocod_seed_publications s
where s.entity = 'lessons' and target.id = s.id and s.publication_status = 'published';

commit;
