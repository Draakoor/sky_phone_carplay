import type { LibrarySong, NuiResponse, Playlist, RadioSnapshot, Track } from '../types/carplay'
import { youtubeId } from '../lib/youtube'

const songs: LibrarySong[] = [
  {
    id: 'server:night-drive',
    source: 'server',
    title: 'Night Drive',
    author: 'Sky Records',
    link: 'https://cfx-nui-sky_phone/config/music/night-drive.ogg',
  },
  {
    id: 'youtube:highway',
    source: 'youtube',
    title: 'Highway Sessions',
    author: 'YouTube',
    link: 'https://www.youtube.com/watch?v=M7lc1UVf-VE',
    videoId: 'M7lc1UVf-VE',
  },
]
const playlists: Playlist[] = [{ id: 'preview-mix', name: 'Unterwegs', songs }]
const radio: RadioSnapshot = {
  netId: 1,
  data: { playing: false, paused: false, volume: 0.35, position: 0, duration: 0, playbackId: 0 },
}
let queue: Track[] = []

export async function carplayMock(event: string, payload: unknown): Promise<NuiResponse> {
  const data = payload as Record<string, unknown>
  if (event === 'carplay_getSongs') return { ok: true, playlists, songs }
  if (event !== 'carplay_control') return { ok: true }
  const action = data.action
  if (action === 'play' || action === 'playlist' || action === 'next' || action === 'previous') {
    let track: Track | undefined
    let index = 0
    if (action === 'previous' || action === 'next') {
      index = (radio.data.queueIndex ?? 1) - 1 + (action === 'next' ? 1 : -1)
      track = queue[index]
    } else {
      queue = playlists.find((playlist) => playlist.id === data.playlistId)?.songs || []
      if (data.songId !== undefined) {
        index = Math.max(
          0,
          queue.findIndex((song) => song.id === data.songId),
        )
        track = songs.find((song) => song.id === data.songId)
      } else if (typeof data.link === 'string') {
        const videoId = youtubeId(data.link)
        if (videoId)
          track = {
            link: data.link,
            source: 'youtube',
            videoId,
            title: 'YouTube-Vorschau',
            author: 'YouTube',
          }
      } else {
        track = queue[0] || radio.data.track
      }
    }
    if (!track) return { ok: false, error: 'Dieser Titel ist nicht verfügbar.' }
    Object.assign(radio.data, {
      track,
      playing: true,
      paused: false,
      duration: 208,
      position: 0,
      playbackId: radio.data.playbackId + 1,
      queueIndex: queue.length ? index + 1 : undefined,
      queueLength: queue.length,
    })
  } else if (action === 'pause' || action === 'resume') {
    radio.data.playing = action === 'resume'
    radio.data.paused = action === 'pause'
  } else if (action === 'stop') {
    queue = []
    Object.assign(radio.data, {
      playing: false,
      paused: false,
      position: 0,
      queueIndex: undefined,
      queueLength: 0,
    })
  } else if (action === 'seek') radio.data.position = Number(data.value)
  else if (action === 'volume') radio.data.volume = Number(data.value)
  return { ok: true, radio: structuredClone(radio) }
}
