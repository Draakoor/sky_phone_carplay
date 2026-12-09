<script setup lang="ts">
import { computed } from 'vue'
import { useRouter } from 'vue-router'
import {
  Music2,
  Pause,
  Play,
  SkipBack,
  SkipForward,
  Square,
  Volume2,
  Maximize2,
  Move,
} from '@lucide/vue'
import { useCarplayStore } from './store'
const store = useCarplayStore()
const router = useRouter()
const track = computed(() => store.radio.data.track)
const style = computed(() => ({
  left: `${store.miniLayout.x}vh`,
  top: `${store.miniLayout.y}vh`,
  width: `${store.miniLayout.width}vh`,
  height: `${store.miniLayout.width / 5.6}vh`,
  fontSize: `${store.miniLayout.width / 42}vh`,
}))
let drag:
  { x: number; y: number; left: number; top: number; width: number; resize: boolean } | undefined
function down(event: PointerEvent, resize = false) {
  if (!store.miniEditing || !store.focused || event.button !== 0) return
  drag = {
    x: event.clientX,
    y: event.clientY,
    left: store.miniLayout.x,
    top: store.miniLayout.y,
    width: store.miniLayout.width,
    resize,
  }
  ;(event.currentTarget as HTMLElement).setPointerCapture(event.pointerId)
}
function move(event: PointerEvent) {
  if (!drag) return
  const dx = ((event.clientX - drag.x) * 100) / innerHeight
  const dy = ((event.clientY - drag.y) * 100) / innerHeight
  store.updateMini(
    drag.resize ? { width: drag.width + dx } : { x: drag.left + dx, y: drag.top + dy },
  )
}
async function open() {
  await store.openMain()
  if (store.visible) await router.replace('/carplay/music')
}
function play() {
  void store.control(
    store.radio.data.playing ? 'pause' : store.radio.data.paused ? 'resume' : 'play',
  )
}
</script>

<template>
  <section
    class="cp-mini"
    :class="[
      'cp-' + store.layout.theme,
      { 'cp-passive': !store.focused, 'cp-mini-editing': store.miniEditing },
    ]"
    :style="style"
    :inert="!store.focused"
    aria-label="CarPlay Musik-Widget"
  >
    <svg
      class="cp-mini-frame"
      viewBox="0 162 2098 423"
      preserveAspectRatio="none"
      aria-hidden="true"
    >
      <image :href="'./assets/carplay-mini-frame.png'" width="2098" height="750" />
    </svg>
    <div
      class="cp-mini-cover"
      :title="store.miniEditing ? 'Widget verschieben' : undefined"
      @pointerdown="down"
      @pointermove="move"
      @pointerup="drag = undefined"
      @pointercancel="drag = undefined"
    >
      <img v-if="track?.thumbnail" :src="track.thumbnail" alt="" draggable="false" /><Music2
        v-else
      />
      <span v-if="store.miniEditing"><Move /></span>
    </div>
    <div class="cp-mini-content">
      <div class="cp-mini-title">
        <div>
          <strong>{{ track?.title || 'Musik auswählen' }}</strong
          ><small>{{ track?.author || 'Dein Sound für unterwegs' }}</small>
        </div>
        <kbd :title="store.focused ? 'Alt: zurück zum Fahren' : 'Alt: Widget bedienen'">ALT</kbd
        ><button aria-label="CarPlay öffnen" title="CarPlay öffnen" @click="open">
          <Maximize2 />
        </button>
      </div>
      <div class="cp-mini-controls">
        <button
          aria-label="Vorheriger Song"
          title="Vorheriger Song"
          :disabled="
            store.busy || !(store.radio.data.queueIndex && store.radio.data.queueIndex > 1)
          "
          @click="store.control('previous')"
        >
          <SkipBack />
        </button>
        <button
          class="cp-mini-play"
          :aria-label="store.radio.data.playing ? 'Pausieren' : 'Abspielen'"
          :disabled="store.busy || !track"
          @click="play"
        >
          <Pause v-if="store.radio.data.playing" /><Play v-else />
        </button>
        <button
          aria-label="Nächster Song"
          title="Nächster Song"
          :disabled="
            store.busy ||
            !store.radio.data.queueLength ||
            (store.radio.data.queueIndex || 0) >= store.radio.data.queueLength
          "
          @click="store.control('next')"
        >
          <SkipForward />
        </button>
        <button
          aria-label="Musik stoppen"
          title="Musik stoppen"
          :disabled="store.busy || !track"
          @click="store.control('stop')"
        >
          <Square />
        </button>
        <label class="cp-mini-volume"
          ><Volume2 /><input
            type="range"
            min="0"
            max="1"
            step=".01"
            :value="store.radio.data.volume"
            :disabled="store.busy"
            aria-label="Widget-Lautstärke"
            @change="
              store.control('volume', { value: Number(($event.target as HTMLInputElement).value) })
            "
          /><output>{{ Math.round(store.radio.data.volume * 100) }}%</output></label
        >
      </div>
    </div>
    <button
      v-if="store.miniEditing"
      class="cp-mini-resize"
      aria-label="Widget-Größe ziehen"
      title="Ziehen zum Vergrößern"
      @pointerdown="down($event, true)"
      @pointermove="move"
      @pointerup="drag = undefined"
      @pointercancel="drag = undefined"
    >
      <Maximize2 />
    </button>
    <p v-if="store.error" class="cp-mini-error" role="alert">{{ store.error }}</p>
  </section>
</template>
