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
