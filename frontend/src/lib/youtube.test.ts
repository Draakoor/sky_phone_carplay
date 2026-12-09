import { describe, expect, it } from 'vitest'
import { youtubeId, formatTime } from './youtube'
describe('YouTube links', () => {
  it.each([
    'https://www.youtube.com/watch?v=5qap5aO4i9A',
    'https://youtu.be/5qap5aO4i9A?t=30',
    'https://m.youtube.com/watch?feature=share&v=5qap5aO4i9A',
    'https://www.youtube.com/shorts/5qap5aO4i9A',
    'https://www.youtube.com/live/5qap5aO4i9A',
  ])('accepts supported links: %s', (link) => expect(youtubeId(link)).toBe('5qap5aO4i9A'))
  it.each([
    'https://youtube.com.evil.test/watch?v=5qap5aO4i9A',
    'https://youtube.com@evil.test/watch?v=5qap5aO4i9A',
    'https://youtube.com:8080/watch?v=5qap5aO4i9A',
    'javascript:alert(1)',
    'https://youtu.be/not-an-id',
    '',
  ])('rejects invalid or spoofed links: %s', (link) => expect(youtubeId(link)).toBeNull())
})
it('formats the timeline including hour-long tracks', () => {
  expect(formatTime(0)).toBe('0:00')
  expect(formatTime(83.9)).toBe('1:23')
  expect(formatTime(3725)).toBe('1:02:05')
})
