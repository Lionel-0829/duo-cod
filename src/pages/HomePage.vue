<script setup>
const steps = [
  { number: '01', icon: 'auto_stories', title: 'Aprender', text: 'Elegí QBasic o JavaScript y avanzá con lecciones breves, ejemplos y actividades.' },
  { number: '02', icon: 'code', title: 'Practicar', text: 'Practicá lo aprendido y recibí una corrección con su explicación al instante.' },
  { number: '03', icon: 'trending_up', title: 'Progresar', text: 'Desbloqueá lecciones, ganá niveles y mejorá tu habilidad. Tu perfil y tus rachas quedan vinculados a tu identidad de Duo Cod.' }
]
</script>

<template>
  <q-page tabindex="-1" class="page-bg">
    <section class="hero container">
      <div class="hero-copy">
        <span class="welcome-badge"><span aria-hidden="true">✦</span> Un comienzo para tus ideas</span>
        <p class="eyebrow hero-name">APRENDÉ CON DUO COD</p>
        <h1>Aprendé a programar,<br /><span>paso a paso</span></h1>
        <p class="lead">Un camino para quienes empiezan de cero. Elegí QBasic o JavaScript y avanzá con lecciones cortas, ejemplos y dificultad progresiva.</p>
        <q-btn unelevated no-caps color="primary" class="hero-cta" label="Explorar cursos" icon-right="arrow_forward" to="/cursos" />
        <p class="hero-note"><q-icon name="explore" size="18px" aria-hidden="true" /> Dos cursos. Un camino para aprender a programar.</p>
      </div>
      <div class="hero-visual" aria-label="Ilustración de una primera página web">
        <div class="visual-orbit orbit-one" aria-hidden="true"></div><div class="visual-orbit orbit-two" aria-hidden="true"></div>
        <div class="floating-label"><q-icon name="lightbulb_outline" color="dark" size="19px" aria-hidden="true" /> Toda idea empieza con un paso</div>
        <div class="code-window">
          <div class="code-titlebar"><span class="window-dots" aria-hidden="true"><i></i><i></i><i></i></span><span>mi-primer-programa.bas</span><q-icon name="code" size="19px" aria-hidden="true" /></div>
          <div class="code-body"><span class="code-comment">' Tu camino empieza acá</span>
            <pre><code>PRINT "Hola, mundo!"
PRINT "Estoy aprendiendo QBasic"</code></pre>
          </div>
          <div class="code-preview"><span class="preview-label">VISTA PREVIA · EJEMPLO ILUSTRATIVO</span><strong>¡Hola, mundo! <span aria-hidden="true">✦</span></strong><span>Mi primer programa en Duo Cod.</span></div>
        </div>
        <div class="visual-caption"><span class="mini-symbol" aria-hidden="true">&lt;/&gt;</span><div><strong>No hace falta saber por dónde empezar.</strong><span>Para eso existe Duo Cod.</span></div></div>
      </div>
    </section>
    <section class="journey-section" aria-labelledby="journey-title">
      <div class="container">
        <div class="section-heading"><div><span class="eyebrow section-kicker">UN PASO A LA VEZ</span><h2 id="journey-title">Un recorrido pensado para vos</h2></div><span class="planned-label"><q-icon name="construction" size="17px" aria-hidden="true" /> En construcción</span></div>
        <p class="section-intro">Elegí un curso, completá sus lecciones y volvé a practicar para mejorar tu progreso.</p>
        <div class="steps-grid">
          <q-card v-for="item in steps" :key="item.number" flat bordered class="step-card">
            <div class="step-top"><span class="step-icon"><q-icon :name="item.icon" size="27px" aria-hidden="true" /></span><span class="step-number" aria-hidden="true">{{ item.number }}</span></div>
            <h3>{{ item.title }}</h3><p>{{ item.text }}</p>
          </q-card>
        </div>
        <div class="discover-banner"><div><span class="eyebrow">DOS CURSOS. MUCHAS POSIBILIDADES.</span><h2>Elegí tu primer lenguaje</h2><p>QBasic y JavaScript: dos caminos para aprender programación.</p></div><q-btn outline no-caps color="primary" label="Ver el catálogo" icon-right="arrow_forward" to="/cursos" /></div>
      </div>
    </section>
  </q-page>
</template>
