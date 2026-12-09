export interface Layout {
  x: number
  y: number
  width: number
  theme: 'dark' | 'light'
}
export function fitMiniLayout(
  value: Partial<Layout> | null,
  viewportWidth: number,
  viewportHeight: number,
): Layout {
  if (!value || typeof value !== 'object') value = {}
  const ratio = Math.max(1, viewportWidth) / Math.max(1, viewportHeight)
  const finite = (n: unknown, fallback: number) =>
    typeof n === 'number' && Number.isFinite(n) ? n : fallback
  const width = Math.min(64, ratio * 96, Math.max(32, finite(value.width, 42)))
  const maxX = ratio * 98 - width
  return {
    width,
    x: Math.max(ratio * 2, Math.min(maxX, finite(value.x, (ratio * 100 - width) / 2))),
    y: Math.max(2, Math.min(98 - width / 5.6, finite(value.y, 3))),
    theme: value.theme === 'light' ? 'light' : 'dark',
  }
}
export function fitLayout(
  value: Partial<Layout> | null,
  viewportWidth: number,
  viewportHeight: number,
): Layout {
  if (!value || typeof value !== 'object') value = {}
  const ratio = Math.max(1, viewportWidth) / Math.max(1, viewportHeight)
  const finite = (n: unknown, fallback: number) =>
    typeof n === 'number' && Number.isFinite(n) ? n : fallback
  const width = Math.min(Math.max(finite(value.width, 116), 82), 150, ratio * 96)
  const maxX = Math.max(2 * ratio, ratio * 98 - width)
  const maxY = 98 - width / 2.4
  return {
    width,
    x: Math.min(maxX, Math.max(2 * ratio, finite(value.x, (ratio * 100 - width) / 2))),
    y: Math.min(maxY, Math.max(2, finite(value.y, (100 - width / 2.4) / 2))),
    theme: value.theme === 'light' ? 'light' : 'dark',
  }
}
