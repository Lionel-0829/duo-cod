<script setup>
defineProps({ symbolOnly: Boolean })
</script>

<template>
  <span class="brand-logo">
    <svg class="brand-symbol" viewBox="0 0 48 48" fill="none" aria-hidden="true">
      <rect width="48" height="48" rx="14" fill="#145DA0" />
      <rect x="8" y="11" width="32" height="25" rx="8" fill="white" />
      <path d="m18 21-4 3 4 3m12-6 4 3-4 3" stroke="#145DA0" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" />
      <circle cx="24" cy="31" r="2" fill="#2D8FE3" />
      <path d="M17 8v3m14-3v3" stroke="#B9DCFF" stroke-width="2.5" stroke-linecap="round" />
    </svg>
    <span v-if="!symbolOnly" class="brand-wordmark">Duo Cod</span>
    <span v-else class="sr-only">Duo Cod</span>
  </span>
</template>
