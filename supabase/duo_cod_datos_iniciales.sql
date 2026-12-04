-- DUO COD - Contenido inicial basado en el archivo de datos existente del proyecto.
-- Seguro para volver a ejecutar: evita duplicar unidades, lecciones, preguntas y opciones.
-- Ejecutar después de supabase/duo_cod_migration.sql.

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Introducción a QBasic' AS titulo,
  'Los primeros pasos en QBasic' AS descripcion,
  1 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'QBasic' AND n.nombre = 'Principiante' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Introducción a QBasic'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Variables y tipos de datos' AS titulo,
  'Cómo usar variables en QBasic' AS descripcion,
  2 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'QBasic' AND n.nombre = 'Principiante' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Variables y tipos de datos'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Operaciones aritméticas' AS titulo,
  'Suma, resta, multiplicación y división' AS descripcion,
  3 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'QBasic' AND n.nombre = 'Principiante' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Operaciones aritméticas'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Condicionales IF' AS titulo,
  'Estructuras de decisión en QBasic' AS descripcion,
  4 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'QBasic' AND n.nombre = 'Principiante' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Condicionales IF'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Bucles FOR' AS titulo,
  'Bucles repetitivos en QBasic' AS descripcion,
  1 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'QBasic' AND n.nombre = 'Intermedio' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Bucles FOR'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Bucles WHILE' AS titulo,
  'Bucles condicionales en QBasic' AS descripcion,
  2 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'QBasic' AND n.nombre = 'Intermedio' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Bucles WHILE'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Funciones' AS titulo,
  'Creando y usando funciones en QBasic' AS descripcion,
  3 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'QBasic' AND n.nombre = 'Intermedio' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Funciones'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Arreglos' AS titulo,
  'Trabajando con arreglos en QBasic' AS descripcion,
  4 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'QBasic' AND n.nombre = 'Intermedio' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Arreglos'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Archivos' AS titulo,
  'Lectura y escritura de archivos en QBasic' AS descripcion,
  1 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'QBasic' AND n.nombre = 'Avanzado' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Archivos'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Subrutinas' AS titulo,
  'Usando subrutinas y GOTO' AS descripcion,
  2 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'QBasic' AND n.nombre = 'Avanzado' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Subrutinas'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Programa completo' AS titulo,
  'Ejemplo de programa completo' AS descripcion,
  3 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'QBasic' AND n.nombre = 'Avanzado' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Programa completo'));


INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Introducción a JavaScript' AS titulo,
  'Los primeros pasos en JavaScript' AS descripcion,
  1 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'JavaScript' AND n.nombre = 'Principiante' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Introducción a JavaScript'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Variables y const' AS titulo,
  'Declarando variables en JavaScript' AS descripcion,
  2 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'JavaScript' AND n.nombre = 'Principiante' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Variables y const'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Tipos de datos' AS titulo,
  'String, number, boolean, undefined' AS descripcion,
  3 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'JavaScript' AND n.nombre = 'Principiante' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Tipos de datos'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Operadores' AS titulo,
  'Aritméticos, comparación y lógicos' AS descripcion,
  4 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'JavaScript' AND n.nombre = 'Principiante' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Operadores'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Funciones' AS titulo,
  'Declarando y usando funciones en JavaScript' AS descripcion,
  1 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'JavaScript' AND n.nombre = 'Intermedio' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Funciones'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Bucles' AS titulo,
  'For, while y bucles modernos' AS descripcion,
  2 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'JavaScript' AND n.nombre = 'Intermedio' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Bucles'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Objetos' AS titulo,
  'Creando y usando objetos en JavaScript' AS descripcion,
  3 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'JavaScript' AND n.nombre = 'Intermedio' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Objetos'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'DOM básico' AS titulo,
  'Manipulando el Document Object Model' AS descripcion,
  4 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'JavaScript' AND n.nombre = 'Intermedio' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('DOM básico'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'APIs Fetch' AS titulo,
  'Consumiendo APIs REST en JavaScript' AS descripcion,
  1 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'JavaScript' AND n.nombre = 'Avanzado' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('APIs Fetch'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Async/Await' AS titulo,
  'Programación asíncrona moderna' AS descripcion,
  2 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'JavaScript' AND n.nombre = 'Avanzado' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Async/Await'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Módulos' AS titulo,
  'Importando y exportando módulos ES6' AS descripcion,
  3 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'JavaScript' AND n.nombre = 'Avanzado' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Módulos'));

INSERT INTO unidades (curso_id, nivel_id, titulo, descripcion, orden, activo)
SELECT
  c.id AS curso_id,
  n.id AS nivel_id,
  'Proyecto final' AS titulo,
  'Construyendo una aplicación completa' AS descripcion,
  4 AS orden,
  true AS activo
FROM cursos c, niveles n
WHERE c.nombre = 'JavaScript' AND n.nombre = 'Avanzado' AND c.id = n.curso_id
  AND NOT EXISTS (SELECT 1 FROM public.unidades ux WHERE ux.nivel_id=n.id AND lower(ux.titulo)=lower('Proyecto final'));


INSERT INTO lecciones (unidad_id, titulo, descripcion, orden)
SELECT
  u.id AS unidad_id,
  'Variables y asignación',
  'Cómo declarar e inicializar variables en QBasic',
  1
FROM unidades u
WHERE u.titulo = 'Introducción a QBasic'
  AND NOT EXISTS (SELECT 1 FROM public.lecciones lx WHERE lx.unidad_id=u.id AND lower(lx.titulo)=lower('Variables y asignación'))
LIMIT 1;

INSERT INTO lecciones (unidad_id, titulo, descripcion, orden)
SELECT
  u.id AS unidad_id,
  'Tipos de datos numéricos',
  'Números enteros y de punto flotante en QBasic',
  1
FROM unidades u
WHERE u.titulo = 'Variables y tipos de datos'
  AND NOT EXISTS (SELECT 1 FROM public.lecciones lx WHERE lx.unidad_id=u.id AND lower(lx.titulo)=lower('Tipos de datos numéricos'))
LIMIT 1;

INSERT INTO lecciones (unidad_id, titulo, descripcion, orden)
SELECT
  u.id AS unidad_id,
  'Operaciones aritméticas',
  'Suma, resta, multiplicación y división en QBasic',
  1
FROM unidades u
WHERE u.titulo = 'Operaciones aritméticas'
  AND NOT EXISTS (SELECT 1 FROM public.lecciones lx WHERE lx.unidad_id=u.id AND lower(lx.titulo)=lower('Operaciones aritméticas'))
LIMIT 1;

INSERT INTO lecciones (unidad_id, titulo, descripcion, orden)
SELECT
  u.id AS unidad_id,
  'Tu primer programa',
  'Escribiendo y ejecutando tu primer código JavaScript',
  1
FROM unidades u
WHERE u.titulo = 'Introducción a JavaScript'
  AND NOT EXISTS (SELECT 1 FROM public.lecciones lx WHERE lx.unidad_id=u.id AND lower(lx.titulo)=lower('Tu primer programa'))
LIMIT 1;

INSERT INTO lecciones (unidad_id, titulo, descripcion, orden)
SELECT
  u.id AS unidad_id,
  'Variables y const',
  'Diferencia entre var, let y const en JavaScript',
  1
FROM unidades u
WHERE u.titulo = 'Variables y const'
  AND NOT EXISTS (SELECT 1 FROM public.lecciones lx WHERE lx.unidad_id=u.id AND lower(lx.titulo)=lower('Variables y const'))
LIMIT 1;

INSERT INTO preguntas (leccion_id, enunciado, tipo, orden)
SELECT
  l.id AS leccion_id,
  '¿Qué comando se usa para mostrar texto en pantalla en QBasic?',
  'multiple_choice',
  1
FROM lecciones l
WHERE l.titulo = 'Variables y asignación'
  AND NOT EXISTS (SELECT 1 FROM public.preguntas px WHERE px.leccion_id=l.id AND px.enunciado='¿Qué comando se usa para mostrar texto en pantalla en QBasic?')
LIMIT 1;

INSERT INTO opciones (pregunta_id, texto, es_correcta, texto_explicacion)
SELECT
  p.id AS pregunta_id,
  op.texto,
  op.es_correcta,
  op.explicacion
FROM preguntas p,
(SELECT 'PRINT' AS texto, true AS es_correcta, 'El comando PRINT muestra texto en pantalla' AS explicacion UNION ALL
 SELECT 'DISPLAY', false, 'DISPLAY no es un comando en QBasic' UNION ALL
 SELECT 'SHOW', false, 'SHOW no existe en QBasic') AS op(texto, es_correcta, explicacion)
WHERE p.enunciado = '¿Qué comando se usa para mostrar texto en pantalla en QBasic?'
  AND NOT EXISTS (SELECT 1 FROM public.opciones ox WHERE ox.pregunta_id=p.id AND ox.texto=op.texto);

INSERT INTO preguntas (leccion_id, enunciado, tipo, orden)
SELECT
  l.id AS leccion_id,
  '¿Cuál es el tipo de dato entero en QBasic?',
  'multiple_choice',
  2
FROM lecciones l
WHERE l.titulo = 'Tipos de datos numéricos'
  AND NOT EXISTS (SELECT 1 FROM public.preguntas px WHERE px.leccion_id=l.id AND px.enunciado='¿Cuál es el tipo de dato entero en QBasic?')
LIMIT 1;

INSERT INTO opciones (pregunta_id, texto, es_correcta, texto_explicacion)
SELECT
  p.id AS pregunta_id,
  op.texto,
  op.es_correcta,
  op.explicacion
FROM preguntas p,
(SELECT 'INTEGER' AS texto, true AS es_correcta, 'ENTERO es el tipo de dato entero en QBasic' AS explicacion UNION ALL
 SELECT 'FLOAT', false, 'FLOAT es de punto flotante' UNION ALL
 SELECT 'STRING', false, 'STRING es texto') AS op(texto, es_correcta, explicacion)
WHERE p.enunciado = '¿Cuál es el tipo de dato entero en QBasic?'
  AND NOT EXISTS (SELECT 1 FROM public.opciones ox WHERE ox.pregunta_id=p.id AND ox.texto=op.texto);

INSERT INTO preguntas (leccion_id, enunciado, tipo, orden)
SELECT
  l.id AS leccion_id,
  '¿Cuál de los siguientes es un nombre de variable válido en QBasic?',
  'multiple_choice',
  3
FROM lecciones l
WHERE l.titulo = 'Variables y asignación'
  AND NOT EXISTS (SELECT 1 FROM public.preguntas px WHERE px.leccion_id=l.id AND px.enunciado='¿Cuál de los siguientes es un nombre de variable válido en QBasic?')
LIMIT 1;

INSERT INTO opciones (pregunta_id, texto, es_correcta, texto_explicacion)
SELECT
  p.id AS pregunta_id,
  op.texto,
  op.es_correcta,
  op.explicacion
FROM preguntas p,
(SELECT 'mi_variable' AS texto, true AS es_correcta, 'Los nombres de variable pueden comenzar con letras' AS explicacion UNION ALL
 SELECT '123variable', false, 'Los nombres no pueden comenzar con números en QBasic' UNION ALL
 SELECT 'mi-variable', false, 'Los guiones bajos son permitidos, pero no guiones medios') AS op(texto, es_correcta, explicacion)
WHERE p.enunciado = '¿Cuál de los siguientes es un nombre de variable válido en QBasic?'
  AND NOT EXISTS (SELECT 1 FROM public.opciones ox WHERE ox.pregunta_id=p.id AND ox.texto=op.texto);


INSERT INTO preguntas (leccion_id, enunciado, tipo, orden)
SELECT
  l.id AS leccion_id,
  '¿Cuál es la forma correcta de declarar una variable constante en JavaScript?',
  'multiple_choice',
  1
FROM lecciones l
WHERE l.titulo = 'Tu primer programa'
  AND NOT EXISTS (SELECT 1 FROM public.preguntas px WHERE px.leccion_id=l.id AND px.enunciado='¿Cuál es la forma correcta de declarar una variable constante en JavaScript?')
LIMIT 1;

INSERT INTO opciones (pregunta_id, texto, es_correcta, texto_explicacion)
SELECT
  p.id AS pregunta_id,
  op.texto,
  op.es_correcta,
  op.explicacion
FROM preguntas p,
(SELECT 'const miVariable' AS texto, true AS es_correcta, 'const se usa para declarar constantes en JavaScript' AS explicacion UNION ALL
 SELECT 'let miVariable', false, 'let es para variables modificables' UNION ALL
 SELECT 'var miVariable', false, 'var es el estándar antiguo') AS op(texto, es_correcta, explicacion)
WHERE p.enunciado = '¿Cuál es la forma correcta de declarar una variable constante en JavaScript?'
  AND NOT EXISTS (SELECT 1 FROM public.opciones ox WHERE ox.pregunta_id=p.id AND ox.texto=op.texto);

INSERT INTO preguntas (leccion_id, enunciado, tipo, orden)
SELECT
  l.id AS leccion_id,
  '¿Cuál de los siguientes es un tipo de dato en JavaScript?',
  'multiple_choice',
  2
FROM lecciones l
WHERE l.titulo = 'Tipos de datos'
  AND NOT EXISTS (SELECT 1 FROM public.preguntas px WHERE px.leccion_id=l.id AND px.enunciado='¿Cuál de los siguientes es un tipo de dato en JavaScript?')
LIMIT 1;

INSERT INTO opciones (pregunta_id, texto, es_correcta, texto_explicacion)
SELECT
  p.id AS pregunta_id,
  op.texto,
  op.es_correcta,
  op.explicacion
FROM preguntas p,
(SELECT 'number' AS texto, true AS es_correcta, 'number es un tipo de dato primitivo en JavaScript' AS explicacion UNION ALL
 SELECT 'decimal', false, 'decimal no es un tipo estándar' UNION ALL
 SELECT 'float', false, 'float no es un tipo primitivo estándar') AS op(texto, es_correcta, explicacion)
WHERE p.enunciado = '¿Cuál de los siguientes es un tipo de dato en JavaScript?'
  AND NOT EXISTS (SELECT 1 FROM public.opciones ox WHERE ox.pregunta_id=p.id AND ox.texto=op.texto);

INSERT INTO preguntas (leccion_id, enunciado, tipo, orden)
SELECT
  l.id AS leccion_id,
  '¿Qué operador se usa para comparar estrictamente valores en JavaScript?',
  'multiple_choice',
  3
FROM lecciones l
WHERE l.titulo = 'Tipos de datos'
  AND NOT EXISTS (SELECT 1 FROM public.preguntas px WHERE px.leccion_id=l.id AND px.enunciado='¿Qué operador se usa para comparar estrictamente valores en JavaScript?')
LIMIT 1;

INSERT INTO opciones (pregunta_id, texto, es_correcta, texto_explicacion)
SELECT
  p.id AS pregunta_id,
  op.texto,
  op.es_correcta,
  op.explicacion
FROM preguntas p,
(SELECT '==' AS texto, false AS es_correcta, '== compara valores, ignoring type' AS explicacion UNION ALL
 SELECT '===', true, '=== compara valores y tipos estrictamente' UNION ALL
 SELECT '!=' AS texto, false, '!= compara desigualdad') AS op(texto, es_correcta, explicacion)
WHERE p.enunciado = '¿Qué operador se usa para comparar estrictamente valores en JavaScript?'
  AND NOT EXISTS (SELECT 1 FROM public.opciones ox WHERE ox.pregunta_id=p.id AND ox.texto=op.texto);

SELECT 'Script de datos iniciales ejecutado.' AS mensaje;
SELECT 'Se cargaron unidades y el contenido inicial disponible de QBasic y JavaScript.' AS resumen;
