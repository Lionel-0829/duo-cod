import { javascriptUnits } from './javascriptCourse.js'
import { qbasicUnits } from './qbasicCourse.js'

const course = (id, name, description, label, caption, category, units) => ({
  id, name, description, publicationStatus: 'published', visual: { label, caption }, category,
  status: 'available', entryRoute: '/cursos/' + id, units
})

export const courses = [
  course('qbasic', 'QBasic', 'Aprendé los fundamentos de la programación con instrucciones, variables, condiciones y repeticiones.', 'QB', 'Tus primeros programas', 'Programación', qbasicUnits),
  course('javascript', 'JavaScript', 'Aprendé a programar para la web con variables, operadores, condiciones, bucles y funciones.', 'JS', 'Dale vida a la web', 'Programación', javascriptUnits)
]
