<script setup lang="ts">
import { onMounted, onUnmounted } from 'vue'
import { useRouter } from 'vue-router'
import { createXSound, type SoundState } from './audio/xsound'
import { isPreview, nui } from './lib/nui'
import { useCarplayStore } from './carplay/store'
import CarplayMiniPlayer from './carplay/CarplayMiniPlayer.vue'
import './carplay/carplay.css'

const carplay = useCarplayStore()
const router = useRouter()
const audio = createXSound((status) => {
  void nui('carplayAudio', status).catch(() => undefined)
})

function receive(event: MessageEvent) {
  if (event.source && event.source !== window && event.source !== window.parent) return
  const payload = event.data
  if (!payload || typeof payload.event !== 'string' || !payload.event.startsWith('carplay:')) return
  if (payload.event === 'carplay:audio') {
    if (payload.stop) audio.stop()
    else audio.apply(payload as SoundState)
    return
  }
  if (payload.event === 'carplay:open') void router.replace('/carplay')
  carplay.receive(payload)
}

function keyboard(event: KeyboardEvent) {
  if (!carplay.visible && !carplay.miniVisible) return
  if (event.key === 'Alt' && !event.repeat) {
    event.preventDefault()
    void carplay.toggleFocus()
  } else if (event.key === 'Escape' && carplay.focused) {
    event.preventDefault()
    if (carplay.camera) void carplay.setCamera(false)
    else if (carplay.visible) void carplay.close()
    else void carplay.toggleFocus()
  }
}

onMounted(() => {
  document.body.classList.toggle('preview', isPreview)
  window.addEventListener('message', receive)
  window.addEventListener('keydown', keyboard)
  window.addEventListener('resize', carplay.fitLayouts)
  void carplay.request('carplayReady')
})

onUnmounted(() => {
  audio.stop()
  window.removeEventListener('message', receive)
  window.removeEventListener('keydown', keyboard)
  window.removeEventListener('resize', carplay.fitLayouts)
})
</script>

<template>
  <RouterView v-if="carplay.visible" />
  <CarplayMiniPlayer v-if="carplay.miniVisible" />
</template>
