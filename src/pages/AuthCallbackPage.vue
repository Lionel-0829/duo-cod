
<template>
  <div class="pagina">
    <h2>{{ mensaje }}</h2>
  </div>
</template>

<script setup>
import { onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { supabase } from '../services/supabase.js'

const router = useRouter()
const mensaje = ref('Confirmando tu correo...')

onMounted(async () => {
  try {
    const { error } = await supabase.auth.exchangeCodeForSession(
      window.location.href
    )

    if (error) throw error

    mensaje.value = '¡Correo confirmado correctamente!'

    setTimeout(() => {
      router.push('/cursos')
    }, 2000)
  } catch (error) {
    console.error('Error al confirmar correo:', error)
    mensaje.value = 'No se pudo confirmar el correo. Puede que el enlace haya expirado.'
  }
})
</script>

<style scoped>
.pagina {
  min-height: 70vh;
  display: flex;
  justify-content: center;
  align-items: center;
  text-align: center;
  padding: 30px;
}
</style>
