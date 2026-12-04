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
