-- DUO COD - Migracion incremental de seguridad y progreso
-- Ejecutar en Supabase SQL Editor. No elimina tablas ni registros existentes.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Contenido: crear tablas faltantes y completar columnas usadas por la app.
CREATE TABLE IF NOT EXISTS public.cursos (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  nombre text NOT NULL,
  descripcion text,
  slug text NOT NULL,
  activo boolean NOT NULL DEFAULT true
);
ALTER TABLE public.cursos ADD COLUMN IF NOT EXISTS nombre text;
ALTER TABLE public.cursos ADD COLUMN IF NOT EXISTS descripcion text;
ALTER TABLE public.cursos ADD COLUMN IF NOT EXISTS slug text;
ALTER TABLE public.cursos ADD COLUMN IF NOT EXISTS activo boolean NOT NULL DEFAULT true;
UPDATE public.cursos SET activo=true WHERE activo IS NULL;
UPDATE public.cursos SET slug='qbasic' WHERE lower(nombre)='qbasic' AND COALESCE(slug,'')='';
UPDATE public.cursos SET slug='javascript' WHERE lower(nombre)='javascript' AND COALESCE(slug,'')='';
CREATE UNIQUE INDEX IF NOT EXISTS cursos_slug_duocod_idx ON public.cursos (slug) WHERE slug IS NOT NULL;

CREATE TABLE IF NOT EXISTS public.niveles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  nombre text NOT NULL,
  curso_id uuid REFERENCES public.cursos(id) ON DELETE CASCADE,
  slug text NOT NULL,
  orden integer NOT NULL DEFAULT 1,
  titulo_corto text,
  puntos_requeridos integer NOT NULL DEFAULT 0,
  activo boolean NOT NULL DEFAULT true
);
ALTER TABLE public.niveles ADD COLUMN IF NOT EXISTS nombre text;
ALTER TABLE public.niveles ADD COLUMN IF NOT EXISTS curso_id uuid REFERENCES public.cursos(id) ON DELETE CASCADE;
ALTER TABLE public.niveles ADD COLUMN IF NOT EXISTS slug text;
ALTER TABLE public.niveles ADD COLUMN IF NOT EXISTS orden integer NOT NULL DEFAULT 1;
ALTER TABLE public.niveles ADD COLUMN IF NOT EXISTS titulo_corto text;
ALTER TABLE public.niveles ADD COLUMN IF NOT EXISTS puntos_requeridos integer NOT NULL DEFAULT 0;
ALTER TABLE public.niveles ADD COLUMN IF NOT EXISTS activo boolean NOT NULL DEFAULT true;
UPDATE public.niveles SET activo=true WHERE activo IS NULL;
UPDATE public.niveles SET puntos_requeridos=0 WHERE puntos_requeridos IS NULL;
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='niveles_puntos_requeridos_duocod_check') THEN ALTER TABLE public.niveles ADD CONSTRAINT niveles_puntos_requeridos_duocod_check CHECK (puntos_requeridos >= 0); END IF; END $$;
DO $$
DECLARE v_constraint record;
BEGIN
  FOR v_constraint IN
    SELECT conname FROM pg_constraint
    WHERE conrelid='public.niveles'::regclass AND contype='u'
      AND cardinality(conkey)=1
      AND conkey[1]=(SELECT attnum FROM pg_attribute WHERE attrelid='public.niveles'::regclass AND attname='slug')
  LOOP
    EXECUTE format('ALTER TABLE public.niveles DROP CONSTRAINT %I', v_constraint.conname);
  END LOOP;
END $$;
CREATE UNIQUE INDEX IF NOT EXISTS niveles_curso_slug_duocod_idx ON public.niveles (curso_id, slug) WHERE slug IS NOT NULL;

CREATE TABLE IF NOT EXISTS public.unidades (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  curso_id uuid REFERENCES public.cursos(id) ON DELETE CASCADE,
  nivel_id uuid REFERENCES public.niveles(id) ON DELETE CASCADE,
  titulo text NOT NULL,
  descripcion text,
  orden integer NOT NULL DEFAULT 1,
  activo boolean NOT NULL DEFAULT true
);
ALTER TABLE public.unidades ADD COLUMN IF NOT EXISTS curso_id uuid REFERENCES public.cursos(id) ON DELETE CASCADE;
ALTER TABLE public.unidades ADD COLUMN IF NOT EXISTS nivel_id uuid REFERENCES public.niveles(id) ON DELETE CASCADE;
ALTER TABLE public.unidades ADD COLUMN IF NOT EXISTS titulo text;
ALTER TABLE public.unidades ADD COLUMN IF NOT EXISTS descripcion text;
ALTER TABLE public.unidades ADD COLUMN IF NOT EXISTS orden integer NOT NULL DEFAULT 1;
ALTER TABLE public.unidades ADD COLUMN IF NOT EXISTS activo boolean NOT NULL DEFAULT true;
UPDATE public.unidades SET activo=true WHERE activo IS NULL;
UPDATE public.unidades u SET curso_id=n.curso_id FROM public.niveles n WHERE u.nivel_id=n.id AND u.curso_id IS DISTINCT FROM n.curso_id;

CREATE TABLE IF NOT EXISTS public.lecciones (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  unidad_id uuid REFERENCES public.unidades(id) ON DELETE CASCADE,
  titulo text NOT NULL,
  descripcion text,
  orden integer NOT NULL DEFAULT 1,
  contenido_json jsonb
);
ALTER TABLE public.lecciones ADD COLUMN IF NOT EXISTS unidad_id uuid REFERENCES public.unidades(id) ON DELETE CASCADE;
ALTER TABLE public.lecciones ADD COLUMN IF NOT EXISTS titulo text;
ALTER TABLE public.lecciones ADD COLUMN IF NOT EXISTS descripcion text;
ALTER TABLE public.lecciones ADD COLUMN IF NOT EXISTS orden integer NOT NULL DEFAULT 1;
ALTER TABLE public.lecciones ADD COLUMN IF NOT EXISTS contenido_json jsonb;

CREATE TABLE IF NOT EXISTS public.preguntas (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  leccion_id uuid REFERENCES public.lecciones(id) ON DELETE CASCADE,
  enunciado text NOT NULL,
  tipo text NOT NULL DEFAULT 'multiple_choice',
  orden integer NOT NULL DEFAULT 1,
  activa boolean NOT NULL DEFAULT true
);
ALTER TABLE public.preguntas ADD COLUMN IF NOT EXISTS leccion_id uuid REFERENCES public.lecciones(id) ON DELETE CASCADE;
ALTER TABLE public.preguntas ADD COLUMN IF NOT EXISTS enunciado text;
ALTER TABLE public.preguntas ADD COLUMN IF NOT EXISTS tipo text NOT NULL DEFAULT 'multiple_choice';
ALTER TABLE public.preguntas ADD COLUMN IF NOT EXISTS orden integer NOT NULL DEFAULT 1;
ALTER TABLE public.preguntas ADD COLUMN IF NOT EXISTS activa boolean NOT NULL DEFAULT true;
UPDATE public.preguntas SET activa=true WHERE activa IS NULL;

CREATE TABLE IF NOT EXISTS public.opciones (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pregunta_id uuid REFERENCES public.preguntas(id) ON DELETE CASCADE,
  texto text NOT NULL,
  es_correcta boolean NOT NULL DEFAULT false,
  orden integer NOT NULL DEFAULT 1,
  texto_explicacion text
);
ALTER TABLE public.opciones ADD COLUMN IF NOT EXISTS pregunta_id uuid REFERENCES public.preguntas(id) ON DELETE CASCADE;
ALTER TABLE public.opciones ADD COLUMN IF NOT EXISTS texto text;
ALTER TABLE public.opciones ADD COLUMN IF NOT EXISTS es_correcta boolean NOT NULL DEFAULT false;
ALTER TABLE public.opciones ADD COLUMN IF NOT EXISTS orden integer NOT NULL DEFAULT 1;
ALTER TABLE public.opciones ADD COLUMN IF NOT EXISTS texto_explicacion text;

CREATE OR REPLACE FUNCTION public.validar_unidad_duocod()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.niveles n WHERE n.id=NEW.nivel_id AND n.curso_id=NEW.curso_id) THEN
    RAISE EXCEPTION 'La unidad debe pertenecer al mismo curso que el nivel seleccionado.';
  END IF;
  RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS validar_unidad_duocod_trigger ON public.unidades;
CREATE TRIGGER validar_unidad_duocod_trigger
BEFORE INSERT OR UPDATE OF nivel_id, curso_id ON public.unidades
FOR EACH ROW EXECUTE FUNCTION public.validar_unidad_duocod();

-- Perfil público. El correo y la contraseña permanecen en Supabase Auth.
CREATE TABLE IF NOT EXISTS public.perfiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  nombre_usuario text NOT NULL,
  avatar_url text,
  rol text NOT NULL DEFAULT 'usuario' CHECK (rol IN ('usuario', 'admin')),
  creado_en timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.perfiles ADD COLUMN IF NOT EXISTS nombre_usuario text;
ALTER TABLE public.perfiles ADD COLUMN IF NOT EXISTS avatar_url text;
ALTER TABLE public.perfiles ADD COLUMN IF NOT EXISTS rol text NOT NULL DEFAULT 'usuario';
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='perfiles_rol_duocod_check') THEN ALTER TABLE public.perfiles ADD CONSTRAINT perfiles_rol_duocod_check CHECK (rol IN ('usuario','admin')); END IF; END $$;
ALTER TABLE public.perfiles ADD COLUMN IF NOT EXISTS creado_en timestamptz NOT NULL DEFAULT now();
UPDATE public.perfiles p SET nombre_usuario = COALESCE(NULLIF(u.raw_user_meta_data ->> 'nombre_usuario',''), split_part(u.email,'@',1)) FROM auth.users u WHERE p.id=u.id AND COALESCE(p.nombre_usuario,'')='';
UPDATE public.perfiles p SET creado_en=u.created_at FROM auth.users u WHERE p.id=u.id AND p.creado_en>u.created_at;
WITH nombres_duplicados AS (SELECT id, row_number() OVER (PARTITION BY lower(nombre_usuario) ORDER BY id) AS fila FROM public.perfiles WHERE nombre_usuario IS NOT NULL)
UPDATE public.perfiles p SET nombre_usuario = p.nombre_usuario || '_' || right(p.id::text,4) FROM nombres_duplicados d WHERE p.id=d.id AND d.fila>1;
CREATE UNIQUE INDEX IF NOT EXISTS perfiles_nombre_usuario_duocod_idx ON public.perfiles (lower(nombre_usuario)) WHERE nombre_usuario IS NOT NULL;
INSERT INTO public.perfiles (id, nombre_usuario, rol, creado_en)
SELECT u.id,
  COALESCE(NULLIF(u.raw_user_meta_data ->> 'nombre_usuario',''), split_part(u.email,'@',1)) ||
  CASE WHEN EXISTS (SELECT 1 FROM public.perfiles p WHERE lower(p.nombre_usuario)=lower(COALESCE(NULLIF(u.raw_user_meta_data ->> 'nombre_usuario',''), split_part(u.email,'@',1))))
       OR EXISTS (SELECT 1 FROM auth.users u2 WHERE u2.id<>u.id AND lower(COALESCE(NULLIF(u2.raw_user_meta_data ->> 'nombre_usuario',''), split_part(u2.email,'@',1)))=lower(COALESCE(NULLIF(u.raw_user_meta_data ->> 'nombre_usuario',''), split_part(u.email,'@',1))))
       THEN '_' || right(u.id::text,4) ELSE '' END,
  'usuario',
  u.created_at
FROM auth.users u
WHERE NOT EXISTS (SELECT 1 FROM public.perfiles p WHERE p.id=u.id)
ON CONFLICT (id) DO NOTHING;

-- Progreso: mantiene el esquema de progreso por leccion y agrega respuestas por pregunta.
CREATE TABLE IF NOT EXISTS public.progreso (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  leccion_id uuid NOT NULL REFERENCES public.lecciones(id) ON DELETE CASCADE,
  pregunta_id uuid REFERENCES public.preguntas(id) ON DELETE CASCADE,
  respuesta_seleccionada uuid REFERENCES public.opciones(id) ON DELETE SET NULL,
  es_correcta boolean,
  puntos_otorgados integer NOT NULL DEFAULT 0,
  completada boolean NOT NULL DEFAULT false,
  ultimo_intento timestamptz NOT NULL DEFAULT now(),
  creado_en timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.progreso ADD COLUMN IF NOT EXISTS usuario_id uuid REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public.progreso ADD COLUMN IF NOT EXISTS leccion_id uuid REFERENCES public.lecciones(id) ON DELETE CASCADE;
ALTER TABLE public.progreso ADD COLUMN IF NOT EXISTS pregunta_id uuid REFERENCES public.preguntas(id) ON DELETE CASCADE;
ALTER TABLE public.progreso ADD COLUMN IF NOT EXISTS respuesta_seleccionada uuid REFERENCES public.opciones(id) ON DELETE SET NULL;
ALTER TABLE public.progreso ADD COLUMN IF NOT EXISTS es_correcta boolean;
ALTER TABLE public.progreso ADD COLUMN IF NOT EXISTS puntos_otorgados integer NOT NULL DEFAULT 0;
ALTER TABLE public.progreso ADD COLUMN IF NOT EXISTS completada boolean NOT NULL DEFAULT false;
ALTER TABLE public.progreso ADD COLUMN IF NOT EXISTS ultimo_intento timestamptz NOT NULL DEFAULT now();
ALTER TABLE public.progreso ADD COLUMN IF NOT EXISTS creado_en timestamptz NOT NULL DEFAULT now();

-- Puntaje acumulado por cuenta.
CREATE TABLE IF NOT EXISTS public.puntos (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  usuario_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  total integer NOT NULL DEFAULT 0,
  ultimo_actualizacion timestamptz NOT NULL DEFAULT now(),
  creado_en timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.puntos ADD COLUMN IF NOT EXISTS usuario_id uuid REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public.puntos ADD COLUMN IF NOT EXISTS total integer NOT NULL DEFAULT 0;
ALTER TABLE public.puntos ADD COLUMN IF NOT EXISTS ultimo_actualizacion timestamptz NOT NULL DEFAULT now();
ALTER TABLE public.puntos ADD COLUMN IF NOT EXISTS creado_en timestamptz NOT NULL DEFAULT now();
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='puntos_total_duocod_check') THEN ALTER TABLE public.puntos ADD CONSTRAINT puntos_total_duocod_check CHECK (total >= 0); END IF; END $$;

CREATE INDEX IF NOT EXISTS niveles_curso_orden_duocod_idx ON public.niveles (curso_id, orden);
CREATE INDEX IF NOT EXISTS unidades_nivel_orden_duocod_idx ON public.unidades (nivel_id, orden);
CREATE INDEX IF NOT EXISTS lecciones_unidad_orden_duocod_idx ON public.lecciones (unidad_id, orden);
CREATE INDEX IF NOT EXISTS preguntas_leccion_orden_duocod_idx ON public.preguntas (leccion_id, orden);
CREATE INDEX IF NOT EXISTS opciones_pregunta_orden_duocod_idx ON public.opciones (pregunta_id, orden);
CREATE INDEX IF NOT EXISTS progreso_usuario_leccion_duocod_idx ON public.progreso (usuario_id, leccion_id);
CREATE INDEX IF NOT EXISTS progreso_usuario_pregunta_duocod_idx ON public.progreso (usuario_id, pregunta_id);
CREATE INDEX IF NOT EXISTS puntos_usuario_duocod_idx ON public.puntos (usuario_id);

-- Cursos y niveles requeridos. Solo se insertan si todavía no existen.
INSERT INTO public.cursos (nombre, descripcion, slug, activo)
SELECT 'QBasic', 'Aprendé los fundamentos de la programación.', 'qbasic', true
WHERE NOT EXISTS (SELECT 1 FROM public.cursos WHERE lower(nombre)='qbasic');
INSERT INTO public.cursos (nombre, descripcion, slug, activo)
SELECT 'JavaScript', 'Descubrí cómo crear programas y páginas web.', 'javascript', true
WHERE NOT EXISTS (SELECT 1 FROM public.cursos WHERE lower(nombre)='javascript');

INSERT INTO public.niveles (nombre, curso_id, slug, orden, titulo_corto, puntos_requeridos, activo)
SELECT v.nombre, c.id, c.slug || '-' || v.slug, v.orden, v.nombre, v.puntos, true
FROM public.cursos c
CROSS JOIN (VALUES ('Principiante','principiante',1,0),('Intermedio','intermedio',2,100),('Avanzado','avanzado',3,250)) AS v(nombre,slug,orden,puntos)
WHERE lower(c.nombre) IN ('qbasic','javascript')
AND NOT EXISTS (SELECT 1 FROM public.niveles n WHERE n.curso_id=c.id AND lower(n.nombre)=lower(v.nombre));

-- Valores iniciales de desbloqueo para los tres niveles.
UPDATE public.niveles SET puntos_requeridos = CASE orden WHEN 1 THEN 0 WHEN 2 THEN 100 WHEN 3 THEN 250 ELSE puntos_requeridos END
WHERE orden IN (1, 2, 3) AND (puntos_requeridos IS NULL OR puntos_requeridos = 0);

CREATE OR REPLACE FUNCTION public.es_admin()
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT EXISTS (SELECT 1 FROM public.perfiles WHERE id = auth.uid() AND rol = 'admin');
$$;

CREATE OR REPLACE FUNCTION public.mi_rol()
RETURNS text
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT rol FROM public.perfiles WHERE id = auth.uid();
$$;

CREATE OR REPLACE FUNCTION public.crear_perfil_duocod()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_nombre text;
BEGIN
  v_nombre := COALESCE(NULLIF(trim(NEW.raw_user_meta_data ->> 'nombre_usuario'), ''), split_part(NEW.email, '@', 1));
  IF EXISTS (SELECT 1 FROM public.perfiles WHERE lower(nombre_usuario) = lower(v_nombre)) THEN
    v_nombre := v_nombre || '_' || right(NEW.id::text, 4);
  END IF;
  INSERT INTO public.perfiles (id, nombre_usuario, rol)
  VALUES (NEW.id, v_nombre, 'usuario')
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created_duocod ON auth.users;
CREATE TRIGGER on_auth_user_created_duocod
AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.crear_perfil_duocod();

CREATE OR REPLACE FUNCTION public.puntos_usuario(p_usuario_id uuid)
RETURNS integer
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$ SELECT COALESCE(sum(total), 0)::integer FROM public.puntos WHERE usuario_id = p_usuario_id; $$;

-- Preguntas para la aplicación: nunca se devuelve el indicador de respuesta correcta.
CREATE OR REPLACE FUNCTION public.obtener_preguntas_leccion(p_leccion_id uuid)
RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', p.id,
      'enunciado', p.enunciado,
      'orden', p.orden,
      'opciones', COALESCE((
        SELECT jsonb_agg(jsonb_build_object('id', o.id, 'texto', o.texto) ORDER BY o.orden)
        FROM public.opciones o WHERE o.pregunta_id = p.id
      ), '[]'::jsonb)
    ) ORDER BY p.orden
  ), '[]'::jsonb)
  FROM public.preguntas p
  JOIN public.lecciones l ON l.id = p.leccion_id
  JOIN public.unidades u ON u.id = l.unidad_id
  JOIN public.niveles n ON n.id = u.nivel_id
  WHERE p.leccion_id = p_leccion_id AND p.activa = true
    AND (public.es_admin() OR COALESCE(n.puntos_requeridos,0) <= public.puntos_usuario(auth.uid()));
$$;

-- Cada pregunta solo puede otorgar puntos una vez por usuario.
CREATE OR REPLACE FUNCTION public.responder_pregunta(p_pregunta_id uuid, p_opcion_id uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_usuario uuid := auth.uid();
  v_leccion uuid;
  v_correcta boolean;
  v_explicacion text;
  v_ya public.progreso%ROWTYPE;
  v_puntos integer := 0;
  v_total integer := 0;
  v_puntos_id uuid;
BEGIN
  IF v_usuario IS NULL THEN RAISE EXCEPTION 'Tenés que iniciar sesión para responder.'; END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended(v_usuario::text, 0));
  IF NOT EXISTS (SELECT 1 FROM public.preguntas p JOIN public.lecciones l ON l.id=p.leccion_id JOIN public.unidades u ON u.id=l.unidad_id JOIN public.niveles n ON n.id=u.nivel_id WHERE p.id=p_pregunta_id AND (public.es_admin() OR COALESCE(n.puntos_requeridos,0) <= public.puntos_usuario(v_usuario))) THEN RAISE EXCEPTION 'Este nivel todavía está bloqueado.'; END IF;
  SELECT leccion_id INTO v_leccion FROM public.preguntas WHERE id = p_pregunta_id AND activa = true;
  IF v_leccion IS NULL THEN RAISE EXCEPTION 'La pregunta no existe o está desactivada.'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.opciones WHERE id = p_opcion_id AND pregunta_id = p_pregunta_id) THEN
    RAISE EXCEPTION 'La opción seleccionada no pertenece a esta pregunta.';
  END IF;
  IF (SELECT count(*) FROM public.opciones WHERE pregunta_id=p_pregunta_id AND es_correcta=true) <> 1 THEN
    RAISE EXCEPTION 'La pregunta debe tener exactamente una opción correcta configurada.';
  END IF;
  SELECT * INTO v_ya FROM public.progreso
  WHERE usuario_id = v_usuario AND pregunta_id = p_pregunta_id
  ORDER BY creado_en LIMIT 1;
  IF FOUND THEN
    SELECT COALESCE(sum(total), 0) INTO v_total FROM public.puntos WHERE usuario_id = v_usuario;
    SELECT texto_explicacion INTO v_explicacion FROM public.opciones WHERE pregunta_id = p_pregunta_id AND es_correcta = true ORDER BY orden LIMIT 1;
    RETURN jsonb_build_object('correcto', COALESCE(v_ya.es_correcta, false), 'explicacion', COALESCE(v_explicacion, ''), 'puntos_otorgados', 0, 'ya_respondida', true, 'puntos_totales', v_total);
  END IF;
  SELECT es_correcta INTO v_correcta FROM public.opciones WHERE id = p_opcion_id;
  SELECT texto_explicacion INTO v_explicacion FROM public.opciones WHERE pregunta_id = p_pregunta_id AND es_correcta = true ORDER BY orden LIMIT 1;
  v_puntos := CASE WHEN v_correcta THEN 10 ELSE 0 END;
  INSERT INTO public.progreso (usuario_id, leccion_id, pregunta_id, respuesta_seleccionada, es_correcta, puntos_otorgados, completada, ultimo_intento)
  VALUES (v_usuario, v_leccion, p_pregunta_id, p_opcion_id, v_correcta, v_puntos, false, now());
  IF v_puntos > 0 THEN
    SELECT id INTO v_puntos_id FROM public.puntos WHERE usuario_id = v_usuario ORDER BY creado_en LIMIT 1;
    IF v_puntos_id IS NULL THEN
      INSERT INTO public.puntos (usuario_id, total, ultimo_actualizacion) VALUES (v_usuario, v_puntos, now());
    ELSE
      UPDATE public.puntos SET total = total + v_puntos, ultimo_actualizacion = now() WHERE id = v_puntos_id;
    END IF;
  END IF;
  SELECT COALESCE(sum(total), 0) INTO v_total FROM public.puntos WHERE usuario_id = v_usuario;
  RETURN jsonb_build_object('correcto', v_correcta, 'explicacion', COALESCE(v_explicacion, ''), 'puntos_otorgados', v_puntos, 'ya_respondida', false, 'puntos_totales', v_total);
END;
$$;

CREATE OR REPLACE FUNCTION public.completar_leccion(p_leccion_id uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_usuario uuid := auth.uid();
  v_total_preguntas integer;
  v_respondidas integer;
  v_puntos integer;
BEGIN
  IF v_usuario IS NULL THEN RAISE EXCEPTION 'Tenés que iniciar sesión.'; END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended(v_usuario::text || p_leccion_id::text, 0));
  IF NOT EXISTS (SELECT 1 FROM public.lecciones l JOIN public.unidades u ON u.id=l.unidad_id JOIN public.niveles n ON n.id=u.nivel_id WHERE l.id=p_leccion_id AND (public.es_admin() OR COALESCE(n.puntos_requeridos,0) <= public.puntos_usuario(v_usuario))) THEN RAISE EXCEPTION 'Este nivel todavía está bloqueado.'; END IF;
  SELECT count(*) INTO v_total_preguntas FROM public.preguntas WHERE leccion_id = p_leccion_id AND activa = true;
  IF v_total_preguntas = 0 THEN RAISE EXCEPTION 'Esta lección todavía no tiene preguntas.'; END IF;
  SELECT count(DISTINCT pregunta_id) INTO v_respondidas FROM public.progreso WHERE usuario_id = v_usuario AND leccion_id = p_leccion_id AND pregunta_id IS NOT NULL;
  IF v_respondidas < v_total_preguntas THEN RAISE EXCEPTION 'Respondé todas las preguntas antes de finalizar.'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.progreso WHERE usuario_id = v_usuario AND leccion_id = p_leccion_id AND pregunta_id IS NULL AND completada = true) THEN
    INSERT INTO public.progreso (usuario_id, leccion_id, pregunta_id, completada, ultimo_intento)
    VALUES (v_usuario, p_leccion_id, NULL, true, now());
  END IF;
  SELECT COALESCE(sum(puntos_otorgados), 0) INTO v_puntos FROM public.progreso WHERE usuario_id = v_usuario AND leccion_id = p_leccion_id AND pregunta_id IS NOT NULL;
  RETURN jsonb_build_object('completada', true, 'puntos_leccion', v_puntos);
END;
$$;

CREATE OR REPLACE FUNCTION public.obtener_mis_puntos()
RETURNS integer
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$ SELECT COALESCE(sum(total), 0)::integer FROM public.puntos WHERE usuario_id = auth.uid(); $$;

CREATE OR REPLACE FUNCTION public.obtener_clasificacion()
RETURNS TABLE (id uuid, nombre_usuario text, avatar_url text, puntos integer, lecciones_completadas bigint)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT p.id, p.nombre_usuario, p.avatar_url,
    COALESCE((SELECT sum(pt.total)::integer FROM public.puntos pt WHERE pt.usuario_id = p.id), 0) AS puntos,
    (SELECT count(DISTINCT pr.leccion_id) FROM public.progreso pr WHERE pr.usuario_id = p.id AND pr.pregunta_id IS NULL AND pr.completada = true) AS lecciones_completadas
  FROM public.perfiles p
  ORDER BY puntos DESC, p.nombre_usuario ASC;
$$;

CREATE OR REPLACE FUNCTION public.obtener_perfil_publico(p_usuario_id uuid)
RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_perfil public.perfiles%ROWTYPE;
  v_puntos integer;
  v_completadas integer;
  v_total_lecciones integer;
  v_porcentaje integer;
  v_posicion integer;
  v_niveles jsonb;
  v_cursos jsonb;
  v_actividad jsonb;
BEGIN
  SELECT * INTO v_perfil FROM public.perfiles WHERE id = p_usuario_id;
  IF NOT FOUND THEN RETURN NULL; END IF;
  SELECT COALESCE(sum(total), 0)::integer INTO v_puntos FROM public.puntos WHERE usuario_id = p_usuario_id;
  SELECT count(DISTINCT leccion_id) INTO v_completadas FROM public.progreso WHERE usuario_id = p_usuario_id AND pregunta_id IS NULL AND completada = true;
  SELECT count(*) INTO v_total_lecciones FROM public.lecciones;
  v_porcentaje := CASE WHEN v_total_lecciones = 0 THEN 0 ELSE round(v_completadas::numeric * 100 / v_total_lecciones)::integer END;
  SELECT 1 + count(*) INTO v_posicion FROM public.perfiles p
  WHERE (SELECT COALESCE(sum(total),0) FROM public.puntos pt WHERE pt.usuario_id=p.id) > v_puntos
     OR ((SELECT COALESCE(sum(total),0) FROM public.puntos pt WHERE pt.usuario_id=p.id) = v_puntos AND p.nombre_usuario < v_perfil.nombre_usuario);
  SELECT COALESCE(jsonb_agg(jsonb_build_object('id', n.id, 'nombre', n.nombre, 'curso', c.nombre, 'puntos_requeridos', n.puntos_requeridos)), '[]'::jsonb)
  INTO v_niveles FROM public.niveles n JOIN public.cursos c ON c.id=n.curso_id
  WHERE n.activo=true AND COALESCE(n.puntos_requeridos,0) <= v_puntos;
  SELECT COALESCE(jsonb_agg(DISTINCT jsonb_build_object('id', c.id, 'nombre', c.nombre)), '[]'::jsonb)
  INTO v_cursos FROM public.progreso pr JOIN public.lecciones l ON l.id=pr.leccion_id JOIN public.unidades u ON u.id=l.unidad_id JOIN public.cursos c ON c.id=u.curso_id
  WHERE pr.usuario_id=p_usuario_id AND pr.pregunta_id IS NULL AND pr.completada=true;
  SELECT COALESCE(jsonb_agg(jsonb_build_object('id', pr.id, 'leccion', l.titulo, 'fecha', COALESCE(pr.ultimo_intento,pr.creado_en))), '[]'::jsonb)
  INTO v_actividad FROM (SELECT * FROM public.progreso WHERE usuario_id=p_usuario_id AND pregunta_id IS NULL AND completada=true ORDER BY COALESCE(ultimo_intento,creado_en) DESC LIMIT 8) pr
  JOIN public.lecciones l ON l.id=pr.leccion_id;
  RETURN jsonb_build_object('id',v_perfil.id,'nombre_usuario',v_perfil.nombre_usuario,'avatar_url',v_perfil.avatar_url,'creado_en',v_perfil.creado_en,'puntos',v_puntos,'lecciones_completadas',v_completadas,'lecciones_totales',v_total_lecciones,'porcentaje_progreso',v_porcentaje,'posicion',v_posicion,'niveles_desbloqueados',v_niveles,'cursos',v_cursos,'actividad',v_actividad);
END;
$$;

-- Seguridad de tablas.
ALTER TABLE public.perfiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cursos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.niveles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.unidades ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lecciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.preguntas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.opciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.progreso ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.puntos ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "DuoCod perfiles publicos" ON public.perfiles;
CREATE POLICY "DuoCod perfiles publicos" ON public.perfiles FOR SELECT TO anon, authenticated USING (true);
DROP POLICY IF EXISTS "DuoCod editar perfil propio" ON public.perfiles;
CREATE POLICY "DuoCod editar perfil propio" ON public.perfiles FOR UPDATE TO authenticated USING (id=auth.uid() AND rol=public.mi_rol()) WITH CHECK (id=auth.uid() AND rol=public.mi_rol());
DROP POLICY IF EXISTS "DuoCod admin perfiles" ON public.perfiles;
CREATE POLICY "DuoCod admin perfiles" ON public.perfiles FOR ALL TO authenticated USING (public.es_admin()) WITH CHECK (public.es_admin());

DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['cursos','niveles','unidades','lecciones','preguntas'] LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', 'DuoCod lectura publica', t);
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', 'DuoCod admin contenido', t);
    IF t = 'lecciones' THEN
      EXECUTE format('CREATE POLICY %I ON public.%I FOR SELECT TO anon, authenticated USING (true)', 'DuoCod lectura publica', t);
    ELSIF t = 'preguntas' THEN
      EXECUTE format('CREATE POLICY %I ON public.%I FOR SELECT TO anon, authenticated USING (activa = true OR public.es_admin())', 'DuoCod lectura publica', t);
    ELSE
      EXECUTE format('CREATE POLICY %I ON public.%I FOR SELECT TO anon, authenticated USING (COALESCE(activo, true) = true OR public.es_admin())', 'DuoCod lectura publica', t);
    END IF;
    EXECUTE format('CREATE POLICY %I ON public.%I FOR ALL TO authenticated USING (public.es_admin()) WITH CHECK (public.es_admin())', 'DuoCod admin contenido', t);
  END LOOP;
END $$;

-- El contenido de niveles bloqueados no se entrega aunque se conozca su URL o ID.
DROP POLICY IF EXISTS "Unidades visibles para todos" ON public.unidades;
DROP POLICY IF EXISTS "DuoCod lectura publica" ON public.unidades;
CREATE POLICY "DuoCod lectura unidades desbloqueadas" ON public.unidades FOR SELECT TO anon, authenticated
USING (activo=true AND (public.es_admin() OR EXISTS (SELECT 1 FROM public.niveles n WHERE n.id=unidades.nivel_id AND COALESCE(n.puntos_requeridos,0) <= public.puntos_usuario(auth.uid()))));
DROP POLICY IF EXISTS "Lecciones visibles para todos" ON public.lecciones;
DROP POLICY IF EXISTS "DuoCod lectura publica" ON public.lecciones;
CREATE POLICY "DuoCod lectura lecciones desbloqueadas" ON public.lecciones FOR SELECT TO anon, authenticated
USING (public.es_admin() OR EXISTS (SELECT 1 FROM public.unidades u JOIN public.niveles n ON n.id=u.nivel_id WHERE u.id=lecciones.unidad_id AND COALESCE(n.puntos_requeridos,0) <= public.puntos_usuario(auth.uid())));
DROP POLICY IF EXISTS "Preguntas visibles para todos" ON public.preguntas;
DROP POLICY IF EXISTS "DuoCod lectura publica" ON public.preguntas;
CREATE POLICY "DuoCod lectura preguntas desbloqueadas" ON public.preguntas FOR SELECT TO anon, authenticated
USING (activa=true AND (public.es_admin() OR EXISTS (SELECT 1 FROM public.lecciones l JOIN public.unidades u ON u.id=l.unidad_id JOIN public.niveles n ON n.id=u.nivel_id WHERE l.id=preguntas.leccion_id AND COALESCE(n.puntos_requeridos,0) <= public.puntos_usuario(auth.uid()))));

DROP POLICY IF EXISTS "Opciones visibles para todos" ON public.opciones;
DROP POLICY IF EXISTS "DuoCod opciones solo admin" ON public.opciones;
CREATE POLICY "DuoCod opciones solo admin" ON public.opciones FOR ALL TO authenticated USING (public.es_admin()) WITH CHECK (public.es_admin());
DROP POLICY IF EXISTS "Los usuarios ven su propio progreso" ON public.progreso;
DROP POLICY IF EXISTS "DuoCod progreso propio" ON public.progreso;
CREATE POLICY "DuoCod progreso propio" ON public.progreso FOR SELECT TO authenticated USING (usuario_id=auth.uid() OR public.es_admin());
DROP POLICY IF EXISTS "Los usuarios ven sus propios puntos" ON public.puntos;
DROP POLICY IF EXISTS "DuoCod puntos propios" ON public.puntos;
DROP POLICY IF EXISTS "DuoCod puntos publicos" ON public.puntos;
CREATE POLICY "DuoCod puntos publicos" ON public.puntos FOR SELECT TO anon, authenticated USING (true);

GRANT SELECT ON public.cursos, public.niveles, public.unidades, public.lecciones, public.preguntas TO anon, authenticated;
REVOKE ALL ON public.perfiles FROM PUBLIC, anon, authenticated;
GRANT SELECT (id, nombre_usuario, avatar_url, rol, creado_en) ON public.perfiles TO anon, authenticated;
GRANT SELECT ON public.progreso TO authenticated;
GRANT SELECT ON public.puntos TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.cursos, public.niveles, public.unidades, public.lecciones, public.preguntas, public.opciones TO authenticated;
GRANT UPDATE (nombre_usuario, avatar_url, rol) ON public.perfiles TO authenticated;
REVOKE ALL ON public.opciones FROM anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.opciones TO authenticated;
REVOKE INSERT, UPDATE, DELETE ON public.progreso, public.puntos FROM anon, authenticated;

GRANT EXECUTE ON FUNCTION public.es_admin() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mi_rol() TO authenticated;
GRANT EXECUTE ON FUNCTION public.puntos_usuario(uuid) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.obtener_preguntas_leccion(uuid) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.responder_pregunta(uuid,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.completar_leccion(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.obtener_mis_puntos() TO authenticated;
GRANT EXECUTE ON FUNCTION public.obtener_clasificacion() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.obtener_perfil_publico(uuid) TO anon, authenticated;

DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname='supabase_realtime')
     AND NOT EXISTS (SELECT 1 FROM pg_publication_tables WHERE pubname='supabase_realtime' AND schemaname='public' AND tablename='puntos') THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.puntos;
  END IF;
END $$;

-- Avatar público con escritura limitada a la carpeta del usuario autenticado.
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('avatars', 'avatars', true, 2097152, ARRAY['image/png','image/jpeg','image/webp'])
ON CONFLICT (id) DO UPDATE SET public=true, file_size_limit=2097152, allowed_mime_types=ARRAY['image/png','image/jpeg','image/webp'];
DROP POLICY IF EXISTS "DuoCod avatar publico" ON storage.objects;
CREATE POLICY "DuoCod avatar publico" ON storage.objects FOR SELECT USING (bucket_id='avatars');
DROP POLICY IF EXISTS "DuoCod subir avatar propio" ON storage.objects;
CREATE POLICY "DuoCod subir avatar propio" ON storage.objects FOR INSERT TO authenticated WITH CHECK (bucket_id='avatars' AND (storage.foldername(name))[1]=auth.uid()::text);
DROP POLICY IF EXISTS "DuoCod actualizar avatar propio" ON storage.objects;
CREATE POLICY "DuoCod actualizar avatar propio" ON storage.objects FOR UPDATE TO authenticated USING (bucket_id='avatars' AND (storage.foldername(name))[1]=auth.uid()::text) WITH CHECK (bucket_id='avatars' AND (storage.foldername(name))[1]=auth.uid()::text);
DROP POLICY IF EXISTS "DuoCod borrar avatar propio" ON storage.objects;
CREATE POLICY "DuoCod borrar avatar propio" ON storage.objects FOR DELETE TO authenticated USING (bucket_id='avatars' AND (storage.foldername(name))[1]=auth.uid()::text);

-- IMPORTANTE: después de crear tu cuenta, asignale el rol admin manualmente desde SQL:
-- UPDATE public.perfiles p SET rol='admin' FROM auth.users u WHERE p.id=u.id AND u.email='TU_CORREO';
