<script setup lang="ts">
import { onUnmounted, ref, watch } from 'vue'
import { Volume2, VolumeX } from '@lucide/vue'
const props = defineProps<{ value: number; disabled?: boolean }>()
const emit = defineEmits<{ change: [value: number] }>()
const draft = ref(props.value)
const dragging = ref(false)
let startY = 0
let startVolume = 0
let timer: ReturnType<typeof setTimeout> | undefined
watch(
  () => props.value,
  (value) => {
    if (!dragging.value && !timer) draft.value = value
  },
)
function commit() {
  clearTimeout(timer)
  timer = undefined
  emit('change', draft.value)
}
function adjust(value: number) {
  draft.value = Math.round(Math.max(0, Math.min(1, value)) * 100) / 100
}
function deferred(value: number) {
  if (props.disabled) return
  adjust(value)
  clearTimeout(timer)
  timer = setTimeout(commit, 150)
}
function down(event: PointerEvent) {
  if (props.disabled || event.button !== 0) return
  clearTimeout(timer)
  timer = undefined
  dragging.value = true
  startY = event.clientY
  startVolume = draft.value
  const target = event.currentTarget as HTMLElement
  target.focus()
  target.setPointerCapture(event.pointerId)
}
function move(event: PointerEvent) {
  if (dragging.value) adjust(startVolume + (startY - event.clientY) / (innerHeight * 0.24))
}
function up() {
  if (!dragging.value) return
  dragging.value = false
  commit()
}
function cancel() {
  dragging.value = false
  draft.value = props.value
}
function key(event: KeyboardEvent) {
  if (!['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Home', 'End'].includes(event.key))
    return
  event.preventDefault()
  deferred(
    event.key === 'Home'
      ? 0
      : event.key === 'End'
        ? 1
        : draft.value + (['ArrowUp', 'ArrowRight'].includes(event.key) ? 0.05 : -0.05),
  )
}
onUnmounted(() => clearTimeout(timer))
</script>

<template>
  <div
    class="cp-dial"
    :class="{ 'cp-dial-dragging': dragging }"
    role="slider"
    aria-label="Lautstärkeregler"
    :tabindex="disabled ? -1 : 0"
    aria-valuemin="0"
    aria-valuemax="100"
    :aria-valuenow="Math.round(draft * 100)"
    :aria-valuetext="`${Math.round(draft * 100)} Prozent`"
    :aria-disabled="disabled"
    title="Lautstärke: ziehen oder Mausrad drehen"
    @pointerdown="down"
    @pointermove="move"
    @pointerup="up"
    @pointercancel="cancel"
    @lostpointercapture="dragging && cancel()"
    @wheel.prevent="deferred(draft + ($event.deltaY < 0 ? 0.05 : -0.05))"
    @keydown="key"
  >
    <span class="cp-dial-indicator" :style="{ transform: `rotate(${-135 + draft * 270}deg)` }"
      ><i
    /></span>
    <VolumeX v-if="draft === 0" /><Volume2 v-else />
    <output>{{ Math.round(draft * 100) }} %</output>
  </div>
</template>
