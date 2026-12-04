import { question as q, makeLesson, publishUnits } from './contentFactory.js'

const lesson = (slug, title, description, content, code, questions) =>
  makeLesson('qbasic', `qbasic-${slug}`, title, description, content, code, questions)

export const qbasicUnits = publishUnits('qbasic', [
  {
    id: 'qbasic-inicio',
    title: 'Primeros pasos',
    description: 'Conocé el entorno, los mensajes y las variables.',
    icon: 'terminal',
    lessons: [
      lesson('hola-mundo', 'Tu primer programa', 'Mostrá mensajes con PRINT.', [
        'QBasic es un lenguaje de programación utilizado para aprender instrucciones básicas. Un programa se ejecuta siguiendo sus instrucciones en orden.',
        'PRINT muestra un texto o un valor en pantalla. Los textos se escriben entre comillas dobles.'
      ], 'PRINT "Hola, mundo!"\nPRINT "Estoy aprendiendo QBasic"', [
        q('qbasic-print-text', '¿Qué instrucción muestra un mensaje en pantalla?', ['INPUT', 'PRINT', 'LET'], 1, 'PRINT muestra textos o valores en la pantalla.'),
        q('qbasic-quotes', '¿Cómo se escribe un texto para PRINT?', ['Entre comillas dobles', 'Entre corchetes', 'Sin ningún signo'], 0, 'Los textos se escriben entre comillas dobles.'),
        q('qbasic-order', '¿En qué orden se ejecutan estas instrucciones?', ['De abajo hacia arriba', 'En orden aleatorio', 'De arriba hacia abajo'], 2, 'En un programa sencillo, QBasic ejecuta las instrucciones en el orden en que aparecen.')
      ]),
      lesson('variables', 'Guardá información en variables', 'Usá variables para conservar valores.', [
        'Una variable permite guardar un dato para volver a utilizarlo. En QBasic se puede asignar un valor con LET o directamente usando el nombre de la variable.',
        'Las variables numéricas guardan cantidades. Las variables de texto terminan con el signo $.'
      ], 'LET edad = 17\nnombre$ = "Luz"\nPRINT edad\nPRINT nombre$', [
        q('qbasic-variable-value', '¿Qué valor guarda edad después de LET edad = 17?', ['17', 'edad', '0'], 0, 'La asignación guarda el número 17 en la variable edad.'),
        q('qbasic-string-variable', '¿Qué indica el signo $ al final de nombre$?', ['Que es una constante', 'Que guarda texto', 'Que guarda una fecha'], 1, 'El signo $ identifica una variable de cadena de texto.'),
        q('qbasic-let', '¿Para qué se utiliza LET?', ['Para mostrar un mensaje', 'Para repetir instrucciones', 'Para asignar un valor'], 2, 'LET asigna un valor a una variable.')
      ])
    ]
  },
  {
    id: 'qbasic-datos',
    title: 'Datos y decisiones',
    description: 'Pedí datos, realizá operaciones y tomá decisiones.',
    icon: 'calculate',
    lessons: [
      lesson('entrada-datos', 'Pedí datos con INPUT', 'Recibí información escrita por quien usa el programa.', [
        'INPUT permite solicitar un dato y guardarlo en una variable. Se puede mostrar un mensaje antes de esperar la respuesta.',
        'El nombre de la variable indica dónde queda almacenado el dato ingresado.'
      ], 'INPUT "Como te llamas? "; nombre$\nPRINT "Hola "; nombre$', [
        q('qbasic-input-purpose', '¿Para qué sirve INPUT?', ['Para recibir un dato', 'Para borrar una variable', 'Para cerrar el programa'], 0, 'INPUT espera que se ingrese un dato y lo guarda en una variable.'),
        q('qbasic-input-store', '¿Dónde queda guardado el dato ingresado?', ['En PRINT', 'En la variable indicada', 'En el nombre del programa'], 1, 'La variable escrita después de INPUT recibe el valor ingresado.'),
        q('qbasic-input-text', '¿Qué tipo de variable usarías para guardar un nombre?', ['Una variable numérica', 'Una etiqueta', 'Una variable terminada en $'], 2, 'Los nombres son textos, por eso se utiliza una variable de cadena como nombre$.')
      ])
    ]
  },
  {
    id: 'qbasic-control',
    title: 'Repeticiones y lógica',
    description: 'Controlá el flujo del programa con condiciones y ciclos.',
    icon: 'repeat',
    lessons: [
      lesson('condicionales', 'Tomá decisiones con IF', 'Ejecutá instrucciones según una condición.', [
        'IF permite comprobar una condición. THEN indica qué hacer cuando se cumple y ELSE permite definir una alternativa.',
        'END IF cierra el bloque condicional. Los operadores de comparación permiten evaluar números o expresiones.'
      ], 'IF nota >= 6 THEN\n  PRINT "Aprobado"\nELSE\n  PRINT "A seguir practicando"\nEND IF', [
        q('qbasic-if', '¿Qué palabra inicia una condición?', ['PRINT', 'IF', 'INPUT'], 1, 'IF inicia la evaluación de una condición.'),
        q('qbasic-then', '¿Qué indica THEN?', ['El bloque que se ejecuta si se cumple la condición', 'El final del programa', 'Una variable de texto'], 0, 'THEN introduce las instrucciones que se ejecutan cuando la condición es verdadera.'),
        q('qbasic-else', '¿Cuándo se ejecuta ELSE?', ['Siempre antes de IF', 'Cuando el programa inicia', 'Cuando la condición no se cumple'], 2, 'ELSE define la alternativa para cuando la condición resulta falsa.')
      ]),
      lesson('bucles', 'Repetí instrucciones', 'Conocé FOR, NEXT y WHILE.', [
        'FOR y NEXT permiten repetir un bloque una cantidad determinada de veces mediante una variable de control.',
        'WHILE repite instrucciones mientras una condición sea verdadera. Es importante que la condición pueda dejar de cumplirse.'
      ], 'FOR numero = 1 TO 3\n  PRINT numero\nNEXT numero', [
        q('qbasic-for', '¿Qué estructura permite repetir una cantidad determinada de veces?', ['IF', 'FOR...NEXT', 'INPUT'], 1, 'FOR...NEXT repite el bloque usando un contador.'),
        q('qbasic-next', '¿Qué función cumple NEXT?', ['Avanza el ciclo FOR', 'Muestra un texto', 'Declara una variable de texto'], 0, 'NEXT cierra la vuelta del ciclo y avanza el contador.'),
        q('qbasic-while', '¿Cuándo continúa un ciclo WHILE?', ['Cuando se cierra la ventana', 'Una sola vez siempre', 'Mientras la condición sea verdadera'], 2, 'WHILE repite el bloque mientras la condición evaluada sea verdadera.')
      ])
    ]
  }
])
