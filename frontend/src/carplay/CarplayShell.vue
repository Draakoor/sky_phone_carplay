<script setup lang="ts">
import { computed, onBeforeUnmount, ref, watch } from 'vue'
import { storeToRefs } from 'pinia'
import { useRoute, useRouter } from 'vue-router'
import {
  ArrowLeft,
  ChevronRight,
  Home,
  Power,
  Volume2,
  Play,
  Pause,
  SkipBack,
  SkipForward,
  Square,
  X,
  Sun,
  Moon,
  Move,
  RotateCcw,
  Maximize2,
  Fuel,
  Gauge,
  ShieldCheck,
  Lock,
  Unlock,
  Lightbulb,
  Lamp,
  TriangleAlert,
  Navigation,
  Camera,
  RefreshCw,
  Music2,
  Check,
  Armchair,
  ArrowUp,
  ArrowDown,
} from '@lucide/vue'
import { useCarplayStore } from './store'
import CarplayIcon from './CarplayIcon.vue'
import CarplayVolumeDial from './CarplayVolumeDial.vue'
import VehicleControlIcon from './VehicleControlIcon.vue'
import CarplaySongArtwork from './CarplaySongArtwork.vue'
import PlaylistArtwork from './PlaylistArtwork.vue'
import CarplayCameraView from './CarplayCameraView.vue'
import { fitLayout } from './layout'
import { formatTime } from '../lib/youtube'
import './carplay.css'
const store = useCarplayStore()
const route = useRoute()
const router = useRouter()
watch(
  () => route.meta.carplayApp,
  (app, previousApp) => {
    store.app = typeof app === 'string' ? app : 'home'
    if (store.app !== 'camera' && (store.camera || previousApp === 'camera'))
      void store.setCamera(false)
    if (store.app !== 'settings') store.miniEditing = false
  },
  { immediate: true },
)
onBeforeUnmount(() => {
  if (store.camera || store.app === 'camera') void store.setCamera(false)
})
const apps = [
  { id: 'music', label: 'Musik' },
  { id: 'info', label: 'Fahrzeuginfo' },
  { id: 'control', label: 'Steuerung' },
  { id: 'autopilot', label: 'Autopilot' },
  { id: 'camera', label: 'Kamera' },
  { id: 'settings', label: 'Einstellungen' },
]
const { layout } = storeToRefs(store)
const moving = ref(false)
const link = ref('')
const selectedPlaylist = computed(() => route.params.playlistId)
const musicTab = computed(() => (route.meta.musicPage === 'library' ? 'library' : 'player'))
watch(
  musicTab,
  (tab) => {
    if (tab === 'library') void store.loadLibrary()
  },
  { immediate: true },
)
const playlist = computed(() => store.playlists.find((p) => p.id === selectedPlaylist.value))
const track = computed(() => store.radio.data.track)
const title = computed(() => apps.find((a) => a.id === store.app)?.label || 'CarPlay')
const style = computed(() => ({
  left: `${layout.value.x}vh`,
  top: `${layout.value.y}vh`,
  width: `${layout.value.width}vh`,
  height: `${layout.value.width / 2.4}vh`,
  fontSize: `${layout.value.width / 2.4 / 30}vh`,
}))
function reset() {
  layout.value = fitLayout({ theme: layout.value.theme }, innerWidth, innerHeight)
  moving.value = false
}
let drag: { x: number; y: number; left: number; top: number } | undefined
function pointerDown(event: PointerEvent) {
  if (!moving.value) return
  drag = { x: event.clientX, y: event.clientY, left: layout.value.x, top: layout.value.y }
  ;(event.currentTarget as HTMLElement).setPointerCapture(event.pointerId)
}
function pointerMove(event: PointerEvent) {
  if (!drag) return
  layout.value = fitLayout(
    {
      ...layout.value,
      x: drag.left + ((event.clientX - drag.x) * 100) / innerHeight,
      y: drag.top + ((event.clientY - drag.y) * 100) / innerHeight,
    },
    innerWidth,
    innerHeight,
  )
}
function open(app: string) {
  moving.value = false
  void router.push({ name: `carplay-${app}` })
}
async function playLink() {
  if (link.value.trim() && (await store.control('play', { link: link.value.trim() })))
    link.value = ''
}
async function playFromLibrary(action: string, extra: Record<string, unknown>) {
  if (await store.control(action, extra)) await router.push('/carplay/music')
}
function togglePlayback() {
  void store.control(
    store.radio.data.playing ? 'pause' : store.radio.data.paused ? 'resume' : 'play',
  )
}
function volume(value: number) {
  void store.control('volume', { value: Math.max(0, Math.min(1, value)) })
}
function size(event: Event) {
  layout.value = fitLayout(
    { ...layout.value, width: Number((event.target as HTMLInputElement).value) },
    innerWidth,
    innerHeight,
  )
}
const doorNames = [
  'Vorne links',
  'Vorne rechts',
  'Hinten links',
  'Hinten rechts',
  'Motorhaube',
  'Kofferraum',
]
function seatName(index: number) {
  return index === -1 ? 'Fahrer' : index === 0 ? 'Beifahrer' : `Sitz ${index + 2}`
}
</script>

<template>
  <CarplayCameraView v-if="store.camera" />
  <section
    v-show="!store.camera"
    class="cp-device"
    :class="['cp-' + layout.theme, { 'cp-moving': moving, 'cp-passive': !store.focused }]"
    :inert="!store.focused"
    :style="style"
    aria-label="HomeStory CarPlay"
  >
    <svg class="cp-frame" viewBox="0 178 1536 640" preserveAspectRatio="none" aria-hidden="true">
      <defs>
        <clipPath id="carplay-chassis">
          <rect x="15" y="185" width="1502" height="621" rx="91" />
        </clipPath>
      </defs>
      <image
        :href="'./assets/carplay-frame.png'"
        width="1536"
        height="1024"
        clip-path="url(#carplay-chassis)"
      />
    </svg>
    <aside class="cp-hardware-left">
      <span class="cp-indicator"></span
      ><button aria-label="Startseite" @click="open('home')"><Home /></button
      ><button aria-label="Musik öffnen" @click="open('music')"><Music2 /></button
      ><button aria-label="Einstellungen öffnen" @click="open('settings')">
        <CarplayIcon app="settings" /></button
      ><span class="cp-rail-spacer" aria-hidden="true"></span>
    </aside>
    <aside class="cp-hardware-right">
      <CarplayVolumeDial
        :value="store.radio.data.volume"
        :disabled="store.busy || !store.focused"
        @change="volume"
      />
      <button class="cp-power" aria-label="CarPlay schließen" @click="store.close">
        <Power />
      </button>
    </aside>
    <div class="cp-screen">
      <nav class="cp-dock" aria-label="Schnellzugriff">
        <strong>{{ store.vehicle.time }}</strong
        ><span class="cp-connection">● LTE</span>
        <div>
          <button
            v-for="id in ['music', 'autopilot', 'control']"
            :key="id"
            :aria-label="apps.find((a) => a.id === id)?.label"
            @click="open(id)"
          >
            <CarplayIcon :app="id" />
          </button>
        </div>
        <button class="cp-home-button" aria-label="Alle Apps" @click="open('home')">
          <CarplayIcon app="home" />
        </button>
      </nav>
      <div class="cp-main">
        <header
          class="cp-topbar"
          @pointerdown="pointerDown"
          @pointermove="pointerMove"
          @pointerup="drag = undefined"
          @pointercancel="drag = undefined"
        >
          <div>
            <button
              v-if="store.app !== 'home'"
              aria-label="Zurück zur Startseite"
              @click="open('home')"
            >
              <ArrowLeft /></button
            ><span>{{ moving ? 'Hier ziehen, um CarPlay zu verschieben' : title }}</span>
          </div>
          <Move v-if="moving" />
        </header>

        <div v-if="store.app === 'home'" class="cp-dashboard">
          <div class="cp-app-grid">
            <button v-for="app in apps" :key="app.id" @click="open(app.id)">
              <CarplayIcon :app="app.id" /><span>{{ app.label }}</span>
            </button>
          </div>
          <div class="cp-widgets">
            <button class="cp-widget cp-route-widget" @click="open('autopilot')">
              <span class="cp-eyebrow"><Navigation /> DEINE FAHRT</span
              ><strong>{{ store.vehicle.street || 'Bereit für die nächste Fahrt' }}</strong
              ><span
                >{{
                  store.vehicle.autopilot
                    ? 'Autopilot aktiv'
                    : store.vehicle.waypoint
                      ? 'Wegpunkt gesetzt'
                      : 'Wohin geht’s?'
                }}<ChevronRight
              /></span></button
            ><button class="cp-widget cp-music-widget" @click="open('music')">
              <img v-if="track" :src="track.thumbnail" alt="" /><CarplayIcon v-else app="music" />
              <div>
                <small>JETZT LÄUFT</small
                ><strong>{{ track?.title || 'Dein Sound. Deine Fahrt.' }}</strong
                ><span>{{ track?.author || 'Musik auswählen' }}</span>
              </div>
              <span class="cp-equalizer" :class="{ playing: store.radio.data.playing }"
                ><i /><i /><i
              /></span>
            </button>
          </div>
        </div>

        <div v-else-if="store.app === 'music'" class="cp-page cp-music">
          <div class="cp-tabs">
            <button
              :class="{ active: musicTab === 'player' }"
              @click="router.push('/carplay/music')"
            >
              Jetzt läuft</button
            ><button
              :class="{ active: musicTab === 'library' }"
              @click="router.push('/carplay/music/library')"
            >
              Mediathek
            </button>
          </div>
          <template v-if="musicTab === 'player'"
            ><div class="cp-player">
              <div class="cp-cover">
                <CarplaySongArtwork :link="track?.link" :thumbnail="track?.thumbnail" />
              </div>
              <div class="cp-track">
                <small>{{ track?.source === 'youtube' ? 'YOUTUBE' : 'SKY PHONE' }}</small>
                <h2>{{ track?.title || 'Keine Wiedergabe' }}</h2>
                <p>{{ track?.author || 'YouTube-Link einfügen oder deine Mediathek öffnen.' }}</p>
                <div class="cp-transport">
                  <button
                    aria-label="Vorheriger Song"
                    :disabled="
                      store.busy ||
                      !(store.radio.data.queueIndex && store.radio.data.queueIndex > 1)
                    "
                    @click="store.control('previous')"
                  >
                    <SkipBack /></button
                  ><button
                    class="cp-play"
                    :aria-label="store.radio.data.playing ? 'Pausieren' : 'Abspielen'"
                    :disabled="store.busy || !track"
                    @click="togglePlayback"
                  >
                    <Pause v-if="store.radio.data.playing" /><Play v-else /></button
                  ><button
                    aria-label="Nächster Song"
                    :disabled="
                      store.busy ||
                      !store.radio.data.queueLength ||
                      (store.radio.data.queueIndex || 0) >= store.radio.data.queueLength
                    "
                    @click="store.control('next')"
                  >
                    <SkipForward /></button
                  ><button
                    aria-label="Musik stoppen"
                    :disabled="store.busy || !track"
                    @click="store.control('stop')"
                  >
                    <Square />
                  </button>
                </div>
              </div>
            </div>
            <div class="cp-seek">
              <span>{{ formatTime(store.progress) }}</span
              ><input
                type="range"
                min="0"
                :max="store.radio.data.duration || 1"
                :value="store.progress"
                :disabled="store.busy || !store.radio.data.duration"
                aria-label="Wiedergabeposition"
                @change="
                  store.control('seek', {
                    value: Number(($event.target as HTMLInputElement).value),
                  })
                "
              /><span>{{ formatTime(store.radio.data.duration) }}</span>
            </div>
            <form class="cp-link-form" @submit.prevent="playLink">
              <input
                v-model="link"
                type="url"
                required
                placeholder="YouTube-Link einfügen …"
                aria-label="YouTube-Link"
              /><button :disabled="store.busy || !link.trim()" aria-label="YouTube-Link abspielen">
                <Play />
              </button>
            </form>
            <label class="cp-volume"
              ><Volume2 /><input
                type="range"
                min="0"
                max="1"
                step=".01"
                :value="store.radio.data.volume"
                :disabled="store.busy"
                aria-label="Lautstärke"
                @change="volume(Number(($event.target as HTMLInputElement).value))"
              /><span>{{ Math.round(store.radio.data.volume * 100) }} %</span></label
            ></template
          >
          <div v-else class="cp-library">
            <div class="cp-library-heading">
              <button v-if="selectedPlaylist" @click="router.push('/carplay/music/library')">
                <ArrowLeft /> Playlists</button
              ><PlaylistArtwork v-if="playlist" :playlist="playlist" class="cp-playlist-artwork" />
              <strong>{{ playlist?.name || 'Deine Mediathek' }}</strong
              ><button
                aria-label="Mediathek aktualisieren"
                :disabled="store.busy"
                @click="store.loadLibrary"
              >
                <RefreshCw />
              </button>
            </div>
            <template v-if="playlist"
              ><button
                class="cp-primary"
                :disabled="store.busy || !playlist.songs.length"
                @click="playFromLibrary('playlist', { playlistId: playlist.id })"
              >
                <Play /> Playlist abspielen</button
              ><button
                v-for="song in playlist.songs"
                :key="song.id"
                class="cp-song"
                :disabled="store.busy"
                @click="playFromLibrary('play', { playlistId: playlist.id, songId: song.id })"
              >
                <CarplaySongArtwork :link="song.link" :thumbnail="song.thumbnail" /><span
                  ><strong>{{ song.title }}</strong
                  ><small>{{ song.author }}</small></span
                ><Play /></button
            ></template>
            <p v-else-if="selectedPlaylist">
              {{ store.busy ? 'Playlist wird geladen …' : 'Playlist nicht gefunden.' }}
            </p>
            <template v-else
              ><button
                v-for="p in store.playlists"
                :key="p.id"
                class="cp-song"
                @click="router.push({ name: 'carplay-playlist', params: { playlistId: p.id } })"
              >
                <PlaylistArtwork :playlist="p" class="cp-playlist-artwork" /><span
                  ><strong>{{ p.name }}</strong
                  ><small>{{ p.songs.length }} Songs</small></span
                ><ChevronRight /></button
              ><button
                v-for="song in store.songs"
                :key="song.id"
                class="cp-song"
                :disabled="store.busy"
                @click="playFromLibrary('play', { songId: song.id })"
              >
                <CarplaySongArtwork :link="song.link" :thumbnail="song.thumbnail" /><span
                  ><strong>{{ song.title }}</strong
                  ><small>{{ song.author }}</small></span
                ><Play />
              </button>
              <p v-if="!store.playlists.length && !store.songs.length">
                {{ store.busy ? 'Mediathek wird geladen …' : 'Noch keine Songs vorhanden.' }}
              </p></template
            >
            <p class="cp-note">Playlists bearbeitest du in der Musik-App von Sky Phone.</p>
          </div>
        </div>

        <div v-else-if="store.app === 'info'" class="cp-page">
          <div class="cp-vehicle-heading">
            <CarplayIcon app="info" />
            <div>
              <small>DEIN FAHRZEUG</small>
              <h2>{{ store.vehicle.model }}</h2>
              <span class="cp-plate">{{ store.vehicle.plate }}</span>
            </div>
          </div>
          <div class="cp-health-grid">
            <article
              v-for="item in [
                {
                  label: 'Karosserie',
                  value: store.vehicle.body,
                  icon: ShieldCheck,
                  color: 'blue',
                },
                { label: 'Tankfüllung', value: store.vehicle.fuel, icon: Fuel, color: 'green' },
                {
                  label: 'Motorzustand',
                  value: store.vehicle.engine,
                  icon: Gauge,
                  color: 'orange',
                },
              ]"
              :key="item.label"
              class="cp-health"
              :class="item.color"
            >
              <component :is="item.icon" /><strong
                >{{ Math.round(item.value) }}<small>%</small></strong
              ><span>{{ item.label }}</span
              ><meter min="0" max="100" :value="item.value" :aria-label="item.label" />
            </article>
          </div>
        </div>

        <div v-else-if="store.app === 'control'" class="cp-page cp-controls">
          <div class="cp-toggle-grid">
            <button
              v-for="item in [
                {
                  action: 'lock',
                  label: store.vehicle.locked ? 'Verriegelt' : 'Entriegelt',
                  enabled: store.vehicle.locked,
                  icon: store.vehicle.locked ? Lock : Unlock,
                },
                {
                  action: 'lights',
                  label: 'Außenlicht',
                  enabled: store.vehicle.lights,
                  icon: Lamp,
                },
                {
                  action: 'interior',
                  label: 'Innenlicht',
                  enabled: store.vehicle.interior,
                  icon: Lightbulb,
                },
                {
                  action: 'hazards',
                  label: 'Warnblinker',
                  enabled: store.vehicle.hazards,
                  icon: TriangleAlert,
                },
              ]"
              :key="item.action"
              :class="{ active: item.enabled }"
              :disabled="store.busy"
              @click="store.action(item.action, !item.enabled)"
            >
              <component :is="item.icon" /><span>{{ item.label }}</span
              ><i />
            </button>
          </div>
          <h3>Türen</h3>
          <div class="cp-control-grid">
            <button
              v-for="door in store.vehicle.doors"
              :key="door.index"
              :class="{ active: door.open }"
              :disabled="store.busy"
              :aria-label="`${doorNames[door.index]} ${door.open ? 'schließen' : 'öffnen'}`"
              :title="`${doorNames[door.index]} ${door.open ? 'schließen' : 'öffnen'}`"
              :aria-pressed="door.open"
              @click="store.action('door', !door.open, door.index)"
            >
              <VehicleControlIcon :index="door.index" :open="door.open" />
              <span>{{ ['VL', 'VR', 'HL', 'HR', 'Haube', 'Heck'][door.index] }}</span>
            </button>
          </div>
          <h3>Fenster</h3>
          <div class="cp-control-grid">
            <button
              v-for="window in store.vehicle.windows"
              :key="window.index"
              :class="{ active: window.open }"
              :disabled="store.busy"
              :aria-label="`Fenster ${doorNames[window.index]} ${window.open ? 'hoch' : 'runter'}`"
              :title="`Fenster ${doorNames[window.index]} ${window.open ? 'hoch' : 'runter'}`"
              :aria-pressed="window.open"
              @click="store.action('window', !window.open, window.index)"
            >
              <VehicleControlIcon :index="window.index" :open="window.open" window />
              <span
                >{{ ['VL', 'VR', 'HL', 'HR'][window.index] }}
                <ArrowUp v-if="window.open" /><ArrowDown v-else
              /></span>
            </button>
          </div>
          <h3>Sitz wechseln <small>Im Stand</small></h3>
          <div class="cp-control-grid">
            <button
              v-for="seat in store.vehicle.seats"
              :key="seat.index"
              :class="{ active: seat.own }"
              :disabled="store.busy || seat.occupied || store.vehicle.speed > 1"
              :aria-label="`${seatName(seat.index)}: ${seat.own ? 'Dein Sitz' : seat.occupied ? 'Belegt' : 'Wechseln'}`"
              :title="`${seatName(seat.index)}: ${seat.own ? 'Dein Sitz' : seat.occupied ? 'Belegt' : 'Wechseln'}`"
              @click="store.action('seat', undefined, seat.index)"
            >
              <Armchair /><span
                >{{ seatName(seat.index) }} <Check v-if="seat.own" /><Lock
                  v-else-if="seat.occupied"
              /></span>
            </button>
          </div>
          <button
            class="cp-engine-off"
            :disabled="store.busy || !store.vehicle.driver"
            @click="store.action('engine', false)"
          >
            <Power /><span
              >Motor ausschalten<small>Beendet CarPlay und die Musikwiedergabe.</small></span
            >
          </button>
          <p class="cp-note">
            Den Motor startest du über die normale Fahrzeugsteuerung. Danach ist CarPlay wieder
            verfügbar.
          </p>
        </div>

        <div v-else-if="store.app === 'autopilot'" class="cp-page cp-autopilot">
          <button
            class="cp-map-art"
            aria-label="GTA-Karte öffnen"
            :disabled="store.busy"
            @click="store.openMap()"
          >
            <span class="cp-map-label"
              ><Navigation /> {{ store.vehicle.street || 'Karte öffnen' }}</span
            ><span class="cp-map-badge">{{ store.vehicle.maxSpeed }} <small>km/h max.</small></span>
          </button>
          <div class="cp-pilot-details">
            <div>
              <small>{{
                store.vehicle.autopilot ? 'AUTOPILOT AKTIV' : 'ENTSPANNT ANKOMMEN'
              }}</small>
              <h2>
                {{
                  store.vehicle.autopilot
                    ? 'Unterwegs zu deinem Ziel.'
                    : 'Dein Wegpunkt. Dein Ziel.'
                }}
              </h2>
              <p>
                {{
                  store.vehicle.autopilot
                    ? `${store.vehicle.distance ?? '—'} m bis zum Ziel · Lenken oder bremsen beendet die Fahrt.`
                    : 'Setze einen Wegpunkt auf der normalen Karte und starte die automatische Fahrt.'
                }}
              </p>
            </div>
            <button
              class="cp-primary"
              :disabled="
                store.busy ||
                !store.vehicle.driver ||
                !store.vehicle.autopilotEnabled ||
                (!store.vehicle.waypoint && !store.vehicle.autopilot)
              "
              @click="store.action('autopilot')"
            >
              <Square v-if="store.vehicle.autopilot" /><Navigation v-else />{{
                store.vehicle.autopilot ? 'Fahrt beenden' : 'Autopilot starten'
              }}</button
            ><span v-if="!store.vehicle.driver" class="cp-note"
              >Der Autopilot wird vom Fahrer gestartet.</span
            >
          </div>
        </div>

        <div v-else-if="store.app === 'camera'" class="cp-page cp-camera-picker">
          <div class="cp-camera-title">
            <Camera />
            <h2>Alles im Blick.</h2>
            <p>Wähle eine Fahrzeugkamera.</p>
          </div>
          <div class="cp-camera-options">
            <button :disabled="store.busy" @click="store.setCamera('front')">
              <Camera /><strong>Frontkamera</strong
              ><span>Der Blick nach vorn <ChevronRight /></span></button
            ><button :disabled="store.busy" @click="store.setCamera('rear')">
              <RotateCcw /><strong>Rückfahrkamera</strong
              ><span>Mit Orientierungslinien <ChevronRight /></span>
            </button>
          </div>
        </div>

        <div v-else-if="store.app === 'settings'" class="cp-page cp-settings">
          <h3>Dein CarPlay. Dein Stil.</h3>
          <div class="cp-theme-options">
            <button :class="{ active: layout.theme === 'light' }" @click="layout.theme = 'light'">
              <Sun /><span>Hell</span><Check v-if="layout.theme === 'light'" /></button
            ><button :class="{ active: layout.theme === 'dark' }" @click="layout.theme = 'dark'">
              <Moon /><span>Dunkel</span><Check v-if="layout.theme === 'dark'" />
            </button>
          </div>
          <div class="cp-setting-row">
            <Move />
            <div>
              <strong>Position anpassen</strong
              ><span>{{
                moving
                  ? 'Ziehe die obere Titelleiste.'
                  : 'Platziere CarPlay dort, wo es zu dir passt.'
              }}</span>
            </div>
            <button :class="{ active: moving }" @click="moving = !moving">
              {{ moving ? 'Fertig' : 'Verschieben' }}
            </button>
          </div>
          <div class="cp-setting-row">
            <Maximize2 />
            <div>
              <strong>Größe</strong
              ><label
                ><input
                  type="range"
                  min="82"
                  max="150"
                  step="1"
                  :value="layout.width"
                  aria-label="CarPlay-Größe"
                  @input="size"
                /><span>{{ Math.round((layout.width / 116) * 100) }} %</span></label
              >
            </div>
          </div>
          <button class="cp-reset" @click="reset">
            <RotateCcw /> Position & Größe zurücksetzen
          </button>
          <div class="cp-setting-row cp-mini-setting">
            <Music2 />
            <div>
              <strong>Musik-Widget</strong
              ><span>Bleibt beim Fahren sichtbar. Mit Alt bedienen.</span>
            </div>
            <button
              role="switch"
              :aria-checked="store.miniEnabled"
              aria-label="Musik-Widget aktivieren"
              :class="{ active: store.miniEnabled }"
              :disabled="store.busy"
              @click="store.setMiniEnabled(!store.miniEnabled)"
            >
              {{ store.miniEnabled ? 'An' : 'Aus' }}
            </button>
          </div>
          <template v-if="store.miniEnabled">
            <div class="cp-setting-row">
              <Move />
              <div>
                <strong>Widget anpassen</strong
                ><span>Am Cover verschieben, an der Ecke vergrößern.</span>
              </div>
              <button
                :class="{ active: store.miniEditing }"
                @click="store.miniEditing = !store.miniEditing"
              >
                {{ store.miniEditing ? 'Fertig' : 'Anpassen' }}
              </button>
            </div>
            <div class="cp-setting-row">
              <Maximize2 />
              <div>
                <strong>Widget-Größe</strong
                ><label
                  ><input
                    type="range"
                    min="32"
                    max="64"
                    step="1"
                    :value="store.miniLayout.width"
                    aria-label="Musik-Widget-Größe"
                    @input="
                      store.updateMini({ width: Number(($event.target as HTMLInputElement).value) })
                    "
                  /><span>{{ Math.round((store.miniLayout.width / 42) * 100) }} %</span></label
                >
              </div>
            </div>
            <button class="cp-reset" @click="store.resetMini">
              <RotateCcw /> Widget zurücksetzen
            </button>
          </template>
          <p class="cp-note">Alt wechselt zwischen Bedienung und Fahren.</p>
          <p class="cp-note">Deine Darstellung wird auf diesem Gerät gespeichert.</p>
        </div>
      </div>
      <div v-if="store.error" class="cp-error" role="alert">
        <TriangleAlert /><span>{{ store.error }}</span
        ><button aria-label="Fehlermeldung schließen" @click="store.error = ''"><X /></button>
      </div>
    </div>
  </section>
</template>
