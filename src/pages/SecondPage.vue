<template><div class="page">Volviendo a Duo Cod...</div></template>
<script setup>
import { onMounted } from 'vue'
import { useRouter } from 'vue-router'
const router = useRouter()
onMounted(() => router.replace('/'))
</script>
