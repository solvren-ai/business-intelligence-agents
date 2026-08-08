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

export function biLog(event: string, detail?: unknown): void {
  if (!enabled()) return
  const line = `%c[BI ${new Date().toISOString().slice(11, 23)}] ${event}`
  console.log(line, "color:#4285f4", ...(detail === undefined ? [] : [detail]))
}

/** Describe a JWT without exposing it: expiry, subject, and how long is left. */
export function describeToken(token: string | undefined): Record<string, unknown> {
  const parts = token?.split(".")
  if (!token) return { present: false }
  if (parts?.length !== 3) return { present: true, unreadable: true }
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
    return { present: true, unreadable: true }
  }
}

/** Reports are large — log their shape, not their content. */
export function summarize(markdown: string): Record<string, unknown> {
  return {
    chars: markdown.length,
    lines: markdown.split("\n").length,
    head: markdown.slice(0, 120),
  }
}
