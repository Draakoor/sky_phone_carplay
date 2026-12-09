<script setup lang="ts">
import {
  Music2,
  Car,
  SlidersHorizontal,
  Navigation,
  Camera,
  Settings,
  LayoutGrid,
} from '@lucide/vue'
defineProps<{ app: string }>()
const icons = {
  music: Music2,
  info: Car,
  control: SlidersHorizontal,
  autopilot: Navigation,
  camera: Camera,
  settings: Settings,
  home: LayoutGrid,
}
</script>
<template>
  <span class="cp-icon" :class="'cp-icon-' + app"
    ><component :is="icons[app as keyof typeof icons] || LayoutGrid" :stroke-width="1.8"
  /></span>
</template>
