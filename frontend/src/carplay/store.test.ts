import { beforeEach, afterEach, describe, expect, it, vi } from 'vitest'
import { createPinia, setActivePinia } from 'pinia'
vi.mock('../lib/nui', () => ({ isPreview: false, nui: vi.fn() }))
import { nui } from '../lib/nui'
import { useCarplayStore } from './store'

beforeEach(() => {
  setActivePinia(createPinia())
  vi.stubGlobal('innerWidth', 1920)
  vi.stubGlobal('innerHeight', 1080)
  vi.stubGlobal('localStorage', { getItem: () => null, setItem: vi.fn() })
  vi.mocked(nui).mockReset().mockResolvedValue({ ok: true })
})
afterEach(() => vi.unstubAllGlobals())

describe('CarPlay focus and mini-player session', () => {
  it('hides both interfaces on the native map and returns only the mini-player afterwards', () => {
    const store = useCarplayStore()
    store.receive({ event: 'carplay:open', focused: true })
    store.camera = 'rear'
    store.receive({ event: 'carplay:map', open: true })
    expect(store.visible).toBe(false)
    expect(store.focused).toBe(false)
    expect(store.camera).toBe(false)
    expect(store.miniVisible).toBe(false)
    store.receive({ event: 'carplay:map', open: false })
    expect(store.miniVisible).toBe(true)
    expect(store.visible).toBe(false)
  })
  it('discards a late camera start after route teardown and stops without focus', async () => {
    const store = useCarplayStore()
    store.receive({ event: 'carplay:open', focused: true })
    let finish!: (value: { ok: boolean }) => void
    vi.mocked(nui).mockImplementationOnce(
      () =>
        new Promise((resolve) => {
          finish = resolve
        }),
    )
    const opening = store.setCamera('rear')
    store.focused = false
    await store.setCamera(false)
    finish({ ok: true })
    await opening
    expect(store.camera).toBe(false)
    expect(nui).toHaveBeenCalledWith('carplayCamera', { mode: false })
    store.receive({ event: 'carplay:camera', mode: 'rear' })
    expect(store.camera).toBe(false)
  })
  it('shows a passive widget on vehicle attach and keeps it after main UI closes', async () => {
    const store = useCarplayStore()
    expect(store.miniVisible).toBe(false)
    store.receive({ event: 'carplay:session', active: true, miniEnabled: true, focused: false })
    expect(store.miniVisible).toBe(true)
    expect(store.focused).toBe(false)
    store.receive({ event: 'carplay:open', focused: true })
    expect(store.miniVisible).toBe(false)
    store.miniEditing = true
    expect(store.miniVisible).toBe(true)
    await store.close()
    expect(store.miniVisible).toBe(true)
    expect(store.miniEditing).toBe(false)
    expect(store.focused).toBe(false)
  })
  it('uses the game focus response for Alt and hides both surfaces on engine/driver shutdown', async () => {
    const store = useCarplayStore()
    store.receive({ event: 'carplay:session', active: true, miniEnabled: true, focused: false })
    vi.mocked(nui).mockResolvedValueOnce({ ok: true, focused: true })
    await store.toggleFocus()
    expect(store.focused).toBe(true)
    store.receive({ event: 'carplay:session', active: false, focused: false })
    expect(store.miniVisible).toBe(false)
    expect(store.visible).toBe(false)
    expect(store.focused).toBe(false)
    vi.mocked(nui).mockClear()
    await store.toggleFocus()
    expect(nui).not.toHaveBeenCalled()
  })
  it('honors the persistent preference and rejects late requests from a stopped vehicle', async () => {
    const store = useCarplayStore()
    store.receive({ event: 'carplay:session', active: true, miniEnabled: false, focused: false })
    expect(store.miniVisible).toBe(false)
    store.receive({ event: 'carplay:open', focused: true })
    await store.setMiniEnabled(true)
    expect(nui).toHaveBeenCalledWith('carplayPreferences', { enabled: true })
    let finish!: (value: { ok: boolean; focused: boolean }) => void
    vi.mocked(nui).mockImplementationOnce(
      () =>
        new Promise((resolve) => {
          finish = resolve
        }),
    )
    const request = store.toggleFocus()
    store.receive({ event: 'carplay:session', active: false })
    finish({ ok: true, focused: true })
    await request
    expect(store.focused).toBe(false)
    expect(store.miniVisible).toBe(false)
  })
  it('accepts progress while the main screen is closed and normalizes empty Lua collections', async () => {
    const store = useCarplayStore()
    store.receive({ event: 'carplay:session', active: true, miniEnabled: true })
    store.receive({ event: 'carplay:telemetry', position: 42 })
    expect(store.progress).toBe(42)
    vi.mocked(nui).mockResolvedValueOnce({
      ok: true,
      playlists: {},
      songs: {},
    } as unknown as Awaited<ReturnType<typeof nui>>)
    await store.loadLibrary()
    expect(store.playlists).toEqual([])
    expect(store.songs).toEqual([])
  })
})
