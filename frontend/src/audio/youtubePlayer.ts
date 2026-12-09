export interface YouTubePlayer {
  cueVideoById(options: { videoId: string; startSeconds?: number }): void
  loadVideoById(options: { videoId: string; startSeconds?: number }): void
  playVideo(): void
  pauseVideo(): void
  stopVideo(): void
  seekTo(seconds: number, allowSeekAhead: boolean): void
  setVolume(volume: number): void
  getDuration(): number
  getPlayerState(): number
  destroy(): void
}
interface YouTubeApi {
  Player: new (
    element: HTMLElement,
    options: {
      width: number
      height: number
      videoId?: string
      playerVars: Record<string, string | number>
      events: {
        onReady(event: { target: YouTubePlayer }): void
        onStateChange(): void
        onError(event: { data: number }): void
        onAutoplayBlocked(): void
      }
    },
  ) => YouTubePlayer
}
declare global {
  interface Window {
    YT?: YouTubeApi
    onYouTubeIframeAPIReady?: () => void
  }
}
let apiPromise: Promise<YouTubeApi> | undefined
function loadApi(): Promise<YouTubeApi> {
  if (window.YT?.Player) return Promise.resolve(window.YT)
  if (apiPromise) return apiPromise
  apiPromise = new Promise<YouTubeApi>((resolve, reject) => {
    const script = document.createElement('script')
    const previousReady = window.onYouTubeIframeAPIReady
    const timeout = window.setTimeout(() => fail(), 15000)
    function fail() {
      clearTimeout(timeout)
      script.remove()
      window.onYouTubeIframeAPIReady = previousReady
      reject(new Error('YouTube konnte nicht geladen werden.'))
    }
    window.onYouTubeIframeAPIReady = () => {
      clearTimeout(timeout)
      window.onYouTubeIframeAPIReady = previousReady
      previousReady?.()
      if (window.YT?.Player) resolve(window.YT)
      else fail()
    }
    script.src = 'https://www.youtube.com/iframe_api'
    script.onerror = fail
    document.head.append(script)
  }).catch((error) => {
    apiPromise = undefined
    throw error
  })
  return apiPromise
}
export class XSoundYouTube {
  readonly ready: Promise<YouTubePlayer>
  private player?: YouTubePlayer
  private timer?: ReturnType<typeof setInterval>
  private readyTimer?: ReturnType<typeof setTimeout>
  private disposed = false
  private rejectReady?: (error: Error) => void
  constructor(
    element: HTMLElement,
    callbacks: {
      update(player: YouTubePlayer): void
      error(): void
      blocked(): void
    },
    videoId: string,
  ) {
    this.ready = loadApi().then(
      (api) =>
        new Promise<YouTubePlayer>((resolve, reject) => {
          if (this.disposed) return reject(new Error('Audioplayer geschlossen.'))
          this.rejectReady = reject
          this.readyTimer = setTimeout(() => {
            reject(new Error('Der YouTube-Player antwortet nicht. Bitte neu laden.'))
            this.destroy()
          }, 15000)
          const update = () => {
            if (!this.disposed && this.player) callbacks.update(this.player)
          }
          this.player = new api.Player(element, {
            width: 320,
            height: 200,
            videoId,
            playerVars: {
              origin: window.location.origin,
              playsinline: 1,
              autoplay: 0,
              controls: 0,
            },
            events: {
              onReady: ({ target }) => {
                clearTimeout(this.readyTimer)
                if (this.disposed) return target.destroy()
                this.timer = setInterval(update, 250)
                resolve(target)
              },
              onStateChange: update,
              onAutoplayBlocked: () => {
                if (!this.disposed) callbacks.blocked()
              },
              onError: () => {
                if (!this.disposed) callbacks.error()
              },
            },
          })
        }),
    )
  }
  destroy() {
    this.disposed = true
    clearInterval(this.timer)
    clearTimeout(this.readyTimer)
    this.rejectReady?.(new Error('Audioplayer geschlossen.'))
    this.player?.destroy()
  }
}
