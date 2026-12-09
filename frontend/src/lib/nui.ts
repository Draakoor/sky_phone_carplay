import type { NuiResponse } from '../types/carplay'

export const isPreview =
  typeof window !== 'undefined' && typeof window.GetParentResourceName !== 'function'

export async function nui(event: string, payload: unknown = {}): Promise<NuiResponse> {
  if (isPreview) {
    const { carplayMock } = await import('../carplay/preview')
    return carplayMock(event, payload)
  }
  const controller = new AbortController()
  const timeout = window.setTimeout(() => controller.abort(), 30000)
  try {
    const response = await fetch(`https://${window.GetParentResourceName!()}/${event}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json; charset=UTF-8' },
      body: JSON.stringify(payload),
      signal: controller.signal,
    })
    if (!response.ok) throw new Error('CarPlay ist gerade nicht erreichbar.')
    return (await response.json()) as NuiResponse
  } finally {
    window.clearTimeout(timeout)
  }
}
