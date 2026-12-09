import type { Track } from '../types/carplay'
import { XSoundYouTube } from './youtubePlayer'

export type SoundState = {
  event: 'carplay:audio'
  token: number
  seekId?: number
  paused: boolean
  volume: number
  position: number
  track: Track
}

type SoundStatus = { token: number; duration?: number; error?: 'media' | 'autoplay' }
type Backend = {
  volume(value: number): void
  transport(position: number, paused: boolean): void
}

interface Sound {
  state: SoundState
  receivedAt: number
  measured: boolean
  error?: SoundStatus['error']
  backend?: Backend
  cleanup?: () => void
}

export function createXSound(report: (status: SoundStatus) => void) {
  let current: Sound | undefined

  function stop() {
    const previous = current
    current = undefined
    previous?.cleanup?.()
  }

  function reportDuration(sound: Sound, duration: number) {
    if (current !== sound || sound.measured || !Number.isFinite(duration) || duration <= 0) return
    sound.measured = true
    report({ token: sound.state.token, duration })
  }

  function reportError(sound: Sound, error: SoundStatus['error']) {
    if (current !== sound || sound.error === error) return
    sound.error = error
    report({ token: sound.state.token, error })
  }

  function syncTransport(sound: Sound) {
    const elapsed = sound.state.paused ? 0 : (performance.now() - sound.receivedAt) / 1000
    sound.backend?.transport(sound.state.position + elapsed, sound.state.paused)
  }

  function ready(sound: Sound, backend: Backend) {
    if (current !== sound) return
    sound.backend = backend
    backend.volume(sound.state.volume)
    syncTransport(sound)
  }

  function loadFile(sound: Sound) {
    const audio = new Audio()
    audio.preload = 'auto'
    audio.addEventListener('error', () => reportError(sound, 'media'))
    audio.addEventListener('loadedmetadata', () =>
      ready(sound, {
        volume: (value) => {
          audio.volume = value
        },
        transport: (position, paused) => {
          if (paused) audio.pause()
          audio.currentTime = Math.min(position, audio.duration || position)
          if (!paused) {
            void audio.play().catch((error: DOMException) => {
              if (error.name !== 'AbortError')
                reportError(sound, error.name === 'NotAllowedError' ? 'autoplay' : 'media')
            })
          }
        },
      }),
    )
    audio.addEventListener('durationchange', () => reportDuration(sound, audio.duration))
    audio.src = sound.state.track.link
    sound.cleanup = () => {
      audio.pause()
      audio.removeAttribute('src')
      audio.load()
    }
  }

  function loadYouTube(sound: Sound, videoId: string) {
    const host = document.createElement('div')
    host.className = 'cp-audio-host'
    const mount = document.createElement('div')
    host.append(mount)
    document.body.append(host)
    const player = new XSoundYouTube(
      mount,
      {
        update: (api) => reportDuration(sound, api.getDuration()),
        error: () => reportError(sound, 'media'),
        blocked: () => reportError(sound, 'autoplay'),
      },
      videoId,
    )
    sound.cleanup = () => {
      player.destroy()
      host.remove()
    }
    let started = false
    void player.ready
      .then((api) => {
        ready(sound, {
          volume: (value) => api.setVolume(value * 100),
          transport: (position, paused) => {
            if (paused) {
              const state = api.getPlayerState()
              if (!started || state === 5 || state === -1)
                api.cueVideoById({ videoId, startSeconds: position })
              else {
                api.pauseVideo()
                api.seekTo(position, true)
              }
            } else if (started) {
              api.seekTo(position, true)
              api.playVideo()
            } else {
              api.loadVideoById({ videoId, startSeconds: position })
            }
            started = true
          },
        })
      })
      .catch(() => reportError(sound, 'media'))
  }

  function apply(state: SoundState) {
    if (current?.state.token !== state.token) {
      stop()
      const sound: Sound = { state, receivedAt: performance.now(), measured: false }
      current = sound
      if (state.track.source === 'youtube' && state.track.videoId)
        loadYouTube(sound, state.track.videoId)
      else if (state.track.source === 'server') loadFile(sound)
      return
    }
    const transportChanged =
      current.state.seekId !== state.seekId || current.state.paused !== state.paused
    const volumeChanged = current.state.volume !== state.volume
    current.state = state
    current.receivedAt = performance.now()
    if (volumeChanged) current.backend?.volume(state.volume)
    if (transportChanged) syncTransport(current)
  }

  return { apply, stop }
}
