<script setup lang="ts">
import { ArrowUp, ArrowDown, Camera, X } from '@lucide/vue'
import { isPreview } from '../lib/nui'
import { useCarplayStore } from './store'
const store = useCarplayStore()
</script>

<template>
  <section
    class="cp-camera-overlay"
    :class="{ 'cp-passive': !store.focused }"
    :inert="!store.focused"
    aria-label="Fahrzeugkamera im Vollbild"
  >
    <!-- The native scripted camera renders behind this transparent NUI overlay. -->
    <div v-if="isPreview" class="cp-camera-preview">
      <Camera />
      <span>Das Kamerabild ist im Spiel verfügbar.</span>
    </div>
    <div class="cp-camera-bezel" aria-hidden="true"></div>
    <button class="cp-camera-close" aria-label="Kamera schließen" @click="store.setCamera(false)">
      <X />
    </button>
    <div class="cp-camera-toolbar">
      <div role="group" aria-label="Fahrzeugkamera wählen">
        <button
          :aria-pressed="store.camera === 'front'"
          :disabled="store.busy"
          @click="store.setCamera('front')"
        >
          <ArrowUp />Vorne
        </button>
        <button
          :aria-pressed="store.camera === 'rear'"
          :disabled="store.busy"
          @click="store.setCamera('rear')"
        >
          <ArrowDown />Hinten
        </button>
      </div>
      <span>Alt · Fahren / Bedienen · Esc · Zurück</span>
    </div>
  </section>
</template>
