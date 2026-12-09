export interface Track {
  id?: string
  source: 'server' | 'youtube'
  videoId?: string
  link: string
  title: string
  author: string
  thumbnail?: string
}

export interface Playback {
  queueIndex?: number
  queueLength?: number
  playing: boolean
  paused: boolean
  volume: number
  position: number
  duration: number
  playbackId: number
  track?: Track
}

export interface RadioSnapshot {
  netId: number
  data: Playback
}

export interface LibrarySong extends Track {
  id: string
}

export interface Playlist {
  id: string
  name: string
  cover?: string
  songs: LibrarySong[]
}

export interface NuiResponse {
  focused?: boolean
  ok: boolean
  error?: string
  radio?: RadioSnapshot
  songs?: LibrarySong[]
  playlists?: Playlist[]
}
