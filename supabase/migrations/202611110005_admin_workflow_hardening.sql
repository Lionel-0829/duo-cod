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
