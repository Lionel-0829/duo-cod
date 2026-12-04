<template><div class="page">Abriendo los niveles de JavaScript...</div></template>
<script setup>
import { onMounted } from 'vue'
import { useRouter } from 'vue-router'
const router = useRouter()
onMounted(() => router.replace('/cursos/javascript'))
</script>
