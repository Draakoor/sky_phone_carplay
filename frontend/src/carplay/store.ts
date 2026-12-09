import { computed, ref, watch } from 'vue'
import { defineStore } from 'pinia'
import { isPreview, nui } from '../lib/nui'
import type { LibrarySong, NuiResponse, Playlist, RadioSnapshot } from '../types/carplay'
import { fitLayout, fitMiniLayout, type Layout } from './layout'
export interface VehicleState {
  plate: string
  model: string
  fuel: number
  body: number
  engine: number
  speed: number
  driver: boolean
  locked: boolean
  lights: boolean
  interior: boolean
  hazards: boolean
  doors: { index: number; open: boolean }[]
  windows: { index: number; open: boolean }[]
  seats: { index: number; occupied: boolean; own: boolean }[]
  autopilot: boolean
  autopilotEnabled: boolean
  maxSpeed: number
  waypoint: boolean
  street: string
  time: string
  distance?: number
}
const carplayPreview = isPreview
export const useCarplayStore = defineStore('carplay', () => {
  const visible = ref(carplayPreview)
  const active = ref(carplayPreview)
  const focused = ref(carplayPreview)
  const mapOpen = ref(false)
  const miniEnabled = ref(true)
  const miniEditing = ref(false)
  const miniVisible = computed(
    () =>
      active.value &&
      !mapOpen.value &&
      miniEnabled.value &&
      (!visible.value || miniEditing.value) &&
      !camera.value,
  )
  function savedLayout(key: string): Partial<Layout> {
    try {
      return JSON.parse(localStorage.getItem(key) || '{}') || {}
    } catch {
      return {}
    }
  }
  const layout = ref(fitLayout(savedLayout('sky_phone_carplay.layout.v1'), innerWidth, innerHeight))
  const miniLayout = ref(
    fitMiniLayout(savedLayout('sky_phone_carplay.mini.v1'), innerWidth, innerHeight),
  )
  watch(
    layout,
    (value) => {
      try {
        localStorage.setItem('sky_phone_carplay.layout.v1', JSON.stringify(value))
      } catch {}
    },
    { deep: true },
  )
  watch(
    miniLayout,
    (value) => {
      try {
        localStorage.setItem('sky_phone_carplay.mini.v1', JSON.stringify(value))
      } catch {}
    },
    { deep: true },
  )
  function fitLayouts() {
    layout.value = fitLayout(layout.value, innerWidth, innerHeight)
    miniLayout.value = fitMiniLayout(miniLayout.value, innerWidth, innerHeight)
  }
  function updateMini(value: Partial<Layout>) {
    miniLayout.value = fitMiniLayout({ ...miniLayout.value, ...value }, innerWidth, innerHeight)
  }
  function resetMini() {
    miniLayout.value = fitMiniLayout({}, innerWidth, innerHeight)
  }
  const app = ref('home')
  const camera = ref<false | 'front' | 'rear'>(false)
  let cameraRequest = 0
  let wantedCamera: false | 'front' | 'rear' = false
  const error = ref('')
  const pending = ref(0)
  const busy = computed(() => pending.value > 0)
  const playlists = ref<Playlist[]>([])
  const songs = ref<LibrarySong[]>([])
  const progress = ref(0)
  const radio = ref<RadioSnapshot>({
    netId: 0,
    data: {
      playing: false,
      paused: false,
      volume: 0.35,
      position: 0,
      duration: 0,
      playbackId: 0,
    },
  })
  const vehicle = ref<VehicleState>({
    plate: 'SKY CP',
    model: 'Übermacht Sentinel',
    fuel: 76,
    body: 98,
    engine: 94,
    speed: 0,
    driver: true,
    locked: false,
    lights: true,
    interior: false,
    hazards: false,
    doors: [0, 1, 2, 3, 4, 5].map((index) => ({ index, open: false })),
    windows: [0, 1, 2, 3].map((index) => ({ index, open: false })),
    seats: [-1, 0, 1, 2].map((index) => ({ index, occupied: index === -1, own: index === -1 })),
    autopilot: false,
    autopilotEnabled: true,
    maxSpeed: 100,
    waypoint: true,
    street: 'Vinewood Boulevard',
    time: '18:42',
  })
  let session = 0
  let libraryRequest = 0
  async function request(event: string, payload: unknown = {}): Promise<NuiResponse | null> {
    const current = session
    pending.value++
    error.value = ''
    try {
      const result = await nui(event, payload)
      if (current !== session) return null
      if (!result.ok) throw new Error(result.error || 'Die Aktion konnte nicht ausgeführt werden.')
      if (result.radio) radio.value = result.radio
      return result
    } catch (reason) {
      if (current === session)
        error.value = reason instanceof Error ? reason.message : 'CarPlay ist nicht erreichbar.'
      return null
    } finally {
      pending.value--
    }
  }
  function receive(payload: Record<string, unknown>) {
    if (payload.event === 'carplay:map') {
      mapOpen.value = payload.open === true
      if (mapOpen.value) {
        session++
        visible.value = false
        focused.value = false
        camera.value = false
        miniEditing.value = false
      }
      return
    }
    if (payload.event === 'carplay:open') {
      session++
      active.value = true
      visible.value = true
      mapOpen.value = false
      app.value = 'home'
      camera.value = false
      error.value = ''
      playlists.value = []
      songs.value = []
    }
    if (payload.event === 'carplay:close') {
      session++
      visible.value = false
      camera.value = false
      focused.value = false
      miniEditing.value = false
      return
    }
    if (typeof payload.miniEnabled === 'boolean') miniEnabled.value = payload.miniEnabled
    if (typeof payload.focused === 'boolean') focused.value = payload.focused
    if (payload.event === 'carplay:session') {
      active.value = payload.active === true
      if (!active.value) {
        session++
        visible.value = false
        focused.value = false
        camera.value = false
        miniEditing.value = false
        playlists.value = []
        songs.value = []
      }
    }
    if (!active.value) return
    if (payload.radio) radio.value = payload.radio as RadioSnapshot
    if (payload.vehicle) vehicle.value = payload.vehicle as VehicleState
    if (typeof payload.position === 'number') progress.value = payload.position
    if (payload.event === 'carplay:camera' && payload.mode === false) camera.value = false
  }
  async function control(action: string, extra: Record<string, unknown> = {}) {
    return request('carplay_control', { action, ...extra })
  }
  async function toggleFocus() {
    if (!visible.value && !miniVisible.value) return
    const result = await request('carplayFocus')
    if (result) focused.value = carplayPreview ? !focused.value : result.focused === true
  }
  async function setMiniEnabled(enabled: boolean) {
    if (await request('carplayPreferences', { enabled })) {
      miniEnabled.value = enabled
      if (!enabled) miniEditing.value = false
    }
  }
  async function openMain() {
    if (await request('carplayOpen')) {
      if (carplayPreview) {
        visible.value = true
        focused.value = true
      }
    }
  }
  async function action(name: string, enabled?: boolean, index?: number) {
    const result = await request('carplayVehicleAction', { action: name, enabled, index })
    if (result && carplayPreview) {
      if (['lights', 'interior', 'hazards', 'locked'].includes(name === 'lock' ? 'locked' : name))
        Object.assign(vehicle.value, { [name === 'lock' ? 'locked' : name]: enabled })
      if (name === 'autopilot') vehicle.value.autopilot = !vehicle.value.autopilot
      if (name === 'door' || name === 'window') {
        const entry = vehicle.value[name === 'door' ? 'doors' : 'windows'].find(
          (entry) => entry.index === index,
        )
        if (entry) entry.open = !!enabled
      }
      if (name === 'seat')
        vehicle.value.seats.forEach((seat) => {
          seat.own = seat.index === index
          seat.occupied = seat.own
        })
      if (name === 'engine') await close()
    }
    return result
  }
  async function loadLibrary() {
    const currentSession = session
    const currentRequest = ++libraryRequest
    const result = await request('carplay_getSongs')
    if (session !== currentSession || libraryRequest !== currentRequest) return
    playlists.value = Array.isArray(result?.playlists)
      ? result.playlists.map((playlist) => ({
          ...playlist,
          songs: Array.isArray(playlist.songs) ? playlist.songs : [],
        }))
      : []
    songs.value = Array.isArray(result?.songs) ? result.songs : []
  }
  async function setCamera(mode: false | 'front' | 'rear') {
    const current = ++cameraRequest
    wantedCamera = mode
    if (mode === false) camera.value = false
    if (await request('carplayCamera', { mode })) {
      if (current === cameraRequest && visible.value) camera.value = mode
      else if (mode && !wantedCamera) await request('carplayCamera', { mode: false })
    }
  }
  async function openMap() {
    // The native callback sends close/map messages before its response.
    // Do not use request(), whose session guard intentionally discards that response.
    try {
      const result = await nui('carplayMap')
      if (result.ok && carplayPreview) receive({ event: 'carplay:map', open: true })
    } catch {
      error.value = 'Die Karte konnte nicht geöffnet werden.'
    }
  }
  async function close() {
    session++
    visible.value = false
    focused.value = false
    miniEditing.value = false
    camera.value = false
    try {
      await nui('carplayClose')
    } catch {
      /* Game-side lifecycle also releases focus. */
    }
  }
  return {
    active,
    focused,
    miniEnabled,
    miniEditing,
    miniVisible,
    layout,
    miniLayout,
    fitLayouts,
    updateMini,
    resetMini,
    toggleFocus,
    setMiniEnabled,
    openMain,
    visible,
    app,
    camera,
    mapOpen,
    error,
    busy,
    playlists,
    songs,
    progress,
    radio,
    vehicle,
    receive,
    request,
    control,
    action,
    loadLibrary,
    setCamera,
    openMap,
    close,
  }
})
