// BI: opt-in flow tracing for the CopilotKit round trip.
//
// Enable in the browser console with:
//   localStorage.setItem("bi:debug", "1"); location.reload()
// Disable with:
//   localStorage.removeItem("bi:debug"); location.reload()
//
// Off by default — this logs on the request path, and a permanently chatty
// console makes real errors harder to spot. Never log the bearer token itself;
// presence and expiry are enough to diagnose auth, and a token pasted into a
// bug report is a live credential.

const KEY = "bi:debug"

function enabled(): boolean {
  try {
    return typeof window !== "undefined" && window.localStorage.getItem(KEY) === "1"
  } catch {
    return false // private browsing / storage disabled
  }
}

function stamp(): string {
  return new Date().toISOString().slice(11, 23)
}

export function biLog(event: string, detail?: unknown): void {
  if (!enabled()) return
  if (detail === undefined) console.log(`%c[BI ${stamp()}] ${event}`, "color:#4285f4")
  else console.log(`%c[BI ${stamp()}] ${event}`, "color:#4285f4", detail)
}

export function biError(event: string, detail?: unknown): void {
  // Errors log regardless of the flag — if something broke you want to see it.
  console.error(`%c[BI ${stamp()}] ${event}`, "color:#ea4335", detail ?? "")
}

/** Describe a JWT without exposing it: expiry, subject, and how long is left. */
export function describeToken(token: string | undefined): Record<string, unknown> {
  if (!token) return { present: false }
  const parts = token.split(".")
  if (parts.length !== 3) return { present: true, malformed: true }
  try {
    const claims = JSON.parse(atob(parts[1].replace(/-/g, "+").replace(/_/g, "/")))
    const secondsLeft =
      typeof claims.exp === "number" ? claims.exp - Math.floor(Date.now() / 1000) : null
    return {
      present: true,
      sub: claims.sub,
      token_use: claims.token_use,
      client_id: claims.client_id ?? claims.aud,
      tenant_id: claims.tenant_id ?? "(none)",
      secondsLeft,
      expired: secondsLeft !== null && secondsLeft <= 0,
    }
  } catch {
    return { present: true, undecodable: true }
  }
}

/** Reports are large — log their shape, not their content. */
export function summarize(markdown: unknown): Record<string, unknown> {
  if (typeof markdown !== "string") return { type: typeof markdown }
  return {
    chars: markdown.length,
    lines: markdown.split("\n").length,
    head: markdown.slice(0, 120),
  }
}
