<script setup lang="ts">
defineProps<{ index: number; open: boolean; window?: boolean }>()
</script>

<template>
  <svg
    viewBox="0 0 32 32"
    fill="none"
    stroke="currentColor"
    stroke-width="1.6"
    stroke-linecap="round"
    stroke-linejoin="round"
    aria-hidden="true"
  >
    <template v-if="window">
      <path d="M5 25V13l8-7h14v19Z" />
      <path :d="open ? 'M7 21h18' : 'M8 14l6-5h10v12H8Z'" :opacity="open ? 1 : 0.6" />
      <path d="M5 27h22" />
    </template>
    <template v-else>
      <rect x="10" y="4" width="12" height="24" rx="4" opacity=".35" />
      <path d="m12 10 1-3h6l1 3ZM12 23h8M11 13v7m10-7v7" opacity=".35" />
      <path v-if="index === 0" :d="open ? 'M10 11 4 8v7l6 3' : 'M10 11v7'" stroke-width="2.5" />
      <path
        v-else-if="index === 1"
        :d="open ? 'M22 11 28 8v7l-6 3' : 'M22 11v7'"
        stroke-width="2.5"
      />
      <path
        v-else-if="index === 2"
        :d="open ? 'M10 19 4 17v6l6 3' : 'M10 19v6'"
        stroke-width="2.5"
      />
      <path
        v-else-if="index === 3"
        :d="open ? 'M22 19 28 17v6l-6 3' : 'M22 19v6'"
        stroke-width="2.5"
      />
      <path
        v-else-if="index === 4"
        :d="open ? 'm10 8 1-6h10l1 6Z' : 'M12 5h8v5h-8Z'"
        stroke-width="2"
      />
      <path v-else :d="open ? 'm10 24 1 6h10l1-6Z' : 'M12 23h8v4h-8Z'" stroke-width="2" />
    </template>
  </svg>
</template>
