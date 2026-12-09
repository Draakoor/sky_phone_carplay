<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { Music2 } from '@lucide/vue'
import { youtubeId } from '../lib/youtube'

const props = defineProps<{ link?: string; thumbnail?: string }>()
const failed = ref(false)
const image = computed(() => {
  const id = youtubeId(props.link || '')
  return props.thumbnail || (id ? `https://i.ytimg.com/vi/${id}/default.jpg` : undefined)
})
watch(image, () => {
  failed.value = false
})
</script>

<template>
  <span class="cp-song-artwork" aria-hidden="true">
    <img
      v-if="image && !failed"
      :src="image"
      alt=""
      loading="lazy"
      decoding="async"
      @error="failed = true"
    />
    <Music2 v-else />
  </span>
</template>
