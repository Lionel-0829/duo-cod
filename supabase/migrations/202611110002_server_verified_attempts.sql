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
