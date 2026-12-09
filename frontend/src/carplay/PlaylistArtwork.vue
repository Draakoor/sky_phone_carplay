<script setup lang="ts">
import { ref, watch } from 'vue'
import { ListMusic } from '@lucide/vue'
import type { Playlist } from '../types/carplay'

const props = defineProps<{ playlist: Playlist }>()
const failed = ref(false)
watch(
  () => props.playlist.cover,
  () => {
    failed.value = false
  },
)
</script>

<template>
  <span class="cp-playlist-artwork" aria-hidden="true">
    <img v-if="playlist.cover && !failed" :src="playlist.cover" alt="" @error="failed = true" />
    <ListMusic v-else />
  </span>
</template>
