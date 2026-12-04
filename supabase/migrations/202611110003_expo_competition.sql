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
