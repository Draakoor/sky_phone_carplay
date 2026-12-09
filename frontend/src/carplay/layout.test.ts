import { describe, expect, it } from 'vitest'
import { fitLayout, fitMiniLayout } from './layout'

describe('CarPlay viewport layout', () => {
  it.each([
    [800, 600],
    [1280, 720],
    [1920, 1080],
    [2560, 1440],
    [3440, 1440],
    [3840, 2160],
    [1080, 1920],
  ])('keeps saved oversized/offscreen layouts usable at %dx%d', (width, height) => {
    const result = fitLayout({ x: 9999, y: -100, width: 999 }, width, height)
    expect((result.x * height) / 100).toBeGreaterThanOrEqual(0)
    expect(((result.x + result.width) * height) / 100).toBeLessThanOrEqual(width)
    expect(result.y).toBeGreaterThanOrEqual(0)
    expect(result.y + result.width / 2.4).toBeLessThanOrEqual(100)
  })
  it('recovers from corrupt saved settings', () => {
    expect(fitLayout(null, 1920, 1080)).toEqual(fitLayout({}, 1920, 1080))
    expect(fitLayout({ x: NaN, y: Infinity, width: NaN }, 1920, 1080)).toEqual(
      fitLayout({}, 1920, 1080),
    )
  })
})

describe('music widget viewport layout', () => {
  it.each([
    [800, 600],
    [1280, 720],
    [1920, 1080],
    [2560, 1440],
    [3440, 1440],
    [3840, 2160],
    [1080, 1920],
  ])('defaults to compact top center and clamps saved layouts at %dx%d', (width, height) => {
    const initial = fitMiniLayout({}, width, height)
    expect(((initial.x + initial.width / 2) * height) / 100).toBeCloseTo(width / 2)
    expect(initial.y).toBe(3)
    expect(initial.width).toBeLessThanOrEqual(42)
    const moved = fitMiniLayout({ x: 10000, y: 10000, width: 999 }, width, height)
    expect(moved.x).toBeGreaterThanOrEqual(0)
    expect(((moved.x + moved.width) * height) / 100).toBeLessThanOrEqual(width)
    expect(moved.y + moved.width / 5.6).toBeLessThanOrEqual(100)
  })
  it('recovers from corrupt widget preferences', () => {
    expect(fitMiniLayout(null, 1920, 1080)).toEqual(fitMiniLayout({}, 1920, 1080))
    expect(fitMiniLayout({ x: NaN, y: Infinity, width: NaN }, 1920, 1080)).toEqual(
      fitMiniLayout({}, 1920, 1080),
    )
  })
})
