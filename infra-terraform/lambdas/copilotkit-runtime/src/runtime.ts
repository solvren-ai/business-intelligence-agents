/**
 * Shared CopilotKit runtime — the single source of truth.
 * Imported by index.ts (Lambda) and server.ts (local dev).
 */
import { EventType, HttpAgent, type BaseEvent } from "@ag-ui/client";
import { MCPAppsMiddleware } from "@ag-ui/mcp-apps-middleware";
import {
  CopilotRuntime,
  createCopilotEndpoint,
  InMemoryAgentRunner,
} from "@copilotkit/runtime/v2";
import { concatMap, of } from "rxjs";
import { randomUUID } from "node:crypto";
import { Hono, type MiddlewareHandler } from "hono";
import { jwk } from "hono/jwk";

// --- Per-user rate limiting -------------------------------------------------
// Keyed by the sub claim of the *verified* JWT (see cognitoAuth), falling back
// to source IP only when auth is disabled for local dev.
// ponytail: in-memory, per-Lambda-instance window; the API Gateway stage
// throttle is the global backstop — move to DynamoDB if a strict global
// per-user limit is ever needed.
const RATE_LIMIT_MAX = 20; // requests
const RATE_LIMIT_WINDOW_MS = 60_000;
const requestLog = new Map<string, number[]>();

export function allowRequest(key: string, now: number = Date.now()): boolean {
  const hits = (requestLog.get(key) ?? []).filter(
    (t) => now - t < RATE_LIMIT_WINDOW_MS,
  );
  if (hits.length >= RATE_LIMIT_MAX) {
    requestLog.set(key, hits);
    return false;
  }
  hits.push(now);
  requestLog.set(key, hits);
  // Drop stale keys so the map doesn't grow unbounded
  if (requestLog.size > 1000) {
    for (const [k, v] of requestLog) {
      if (v.length === 0 || now - v[v.length - 1] > RATE_LIMIT_WINDOW_MS) {
        requestLog.delete(k);
      }
    }
  }
  return true;
}

export function rateLimitKey(
  verifiedSub: string | undefined,
  sourceIp: string,
): string {
  return verifiedSub ? `sub:${verifiedSub}` : `ip:${sourceIp}`;
}

function requireEnv(name: string): string {
  const value = process.env[name];
  if (!value) throw new Error(`${name} environment variable is required`);
  return value;
}

// --- Cognito JWT verification ----------------------------------------------
// A Lambda Function URL cannot take a Cognito authorizer, so it is deployed as
// authorization_type = NONE and this middleware IS the auth boundary for a
// publicly reachable endpoint. It verifies the RS256 signature against the user
// pool's JWKS and pins the issuer, then checks the token belongs to our app
// client. Accepts either token the frontend may send: Cognito access tokens
// carry the client id in `client_id`, id tokens carry it in `aud`.
export function cognitoAuth(): MiddlewareHandler[] {
  const userPoolId = requireEnv("COGNITO_USER_POOL_ID");
  const clientId = requireEnv("COGNITO_CLIENT_ID");
  // Pool ids are always "<region>_<suffix>".
  const region = userPoolId.split("_")[0];
  const issuer = `https://cognito-idp.${region}.amazonaws.com/${userPoolId}`;

  const verifySignature = jwk({
    jwks_uri: `${issuer}/.well-known/jwks.json`,
    alg: ["RS256"],
    verification: { iss: issuer },
  });

  const checkClaims: MiddlewareHandler = async (c, next) => {
    const payload = c.get("jwtPayload") as Record<string, unknown> | undefined;
    const tokenUse = payload?.token_use;
    const audience = tokenUse === "access" ? payload?.client_id : payload?.aud;
    if ((tokenUse !== "access" && tokenUse !== "id") || audience !== clientId) {
      return c.json({ error: "Unauthorized" }, 401);
    }
    await next();
  };

  return [verifySignature, checkClaims];
}

export function buildAgents(): Record<string, HttpAgent> {
  const agents: Record<string, HttpAgent> = {};

  const agentUrls = {
    "langgraph-single-agent": process.env.LANGGRAPH_AGENTCORE_AG_UI_URL,
    "strands-single-agent": process.env.STRANDS_AGENTCORE_AG_UI_URL,
  };

  const mcpServerUrl =
    process.env.MCP_SERVER_URL || "https://mcp.excalidraw.com";

  for (const [name, url] of Object.entries(agentUrls)) {
    if (url) {
      const agent = new HttpAgent({ url, headers: {} });
      agent.use(
        new MCPAppsMiddleware({
          mcpServers: [
            { type: "http", url: mcpServerUrl, serverId: "example_mcp_app" },
          ],
        }),
      );
      agents[name] = agent;
    }
  }

  if (Object.keys(agents).length === 0) {
    agents.default = new HttpAgent({
      url: requireEnv("AGENTCORE_AG_UI_URL"),
      headers: {},
    });
  }

  return agents;
}

/**
 * AgentCore stores conversation history in its own memory layer (AgentCoreMemorySaver /
 * AgentCoreMemorySessionManager). When CopilotKit reconnects to an existing thread
 * (e.g. page refresh), it calls `connect()` which replays that stored history as a
 * MESSAGES_SNAPSHOT event. Two issues arise from this that this runner fixes:
 *
 * 1. Unknown threads — CopilotKit may call `connect()` for a thread it has never
 *    `run()` against (e.g. on first load). The base runner would error; instead we
 *    return an empty snapshot so the UI initialises cleanly.
 *
 * 2. Missing tool-call results — AgentCore's snapshot includes assistant messages
 *    with tool calls, but the corresponding TOOL_CALL_RESULT events are absent.
 *    CopilotKit needs those results to reconcile its internal message state. We
 *    synthesise empty results for every past tool call before emitting the snapshot.
 */
export class AgentCoreRunner extends InMemoryAgentRunner {
  private readonly knownThreadIds = new Set<string>();

  override run(
    request: Parameters<InMemoryAgentRunner["run"]>[0],
  ): ReturnType<InMemoryAgentRunner["run"]> {
    if (request.threadId) this.knownThreadIds.add(request.threadId);
    return super.run(request);
  }

  override connect(
    request: Parameters<InMemoryAgentRunner["connect"]>[0],
  ): ReturnType<InMemoryAgentRunner["connect"]> {
    if (!request.threadId || !this.knownThreadIds.has(request.threadId)) {
      // Unknown thread — return an empty snapshot instead of erroring.
      const runId =
        typeof (request as { runId?: unknown }).runId === "string"
          ? ((request as { runId?: string }).runId ?? randomUUID())
          : randomUUID();

      return of(
        {
          type: EventType.RUN_STARTED,
          threadId: request.threadId ?? randomUUID(),
          runId,
        } as BaseEvent,
        { type: EventType.MESSAGES_SNAPSHOT, messages: [] } as BaseEvent,
        {
          type: EventType.RUN_FINISHED,
          threadId: request.threadId ?? randomUUID(),
          runId,
        } as BaseEvent,
      ) as unknown as ReturnType<InMemoryAgentRunner["connect"]>;
    }

    // Known thread — replay synthetic tool-call results before the snapshot so
    // CopilotKit can reconcile its message state correctly.
    return (super.connect(request) as any).pipe(
      concatMap((event: any) => {
        if (
          event.type !== EventType.MESSAGES_SNAPSHOT ||
          !("messages" in event)
        )
          return of(event);
        const replayedResults = event.messages.flatMap((message: any) => {
          if (message.role !== "assistant" || !message.toolCalls?.length)
            return [];
          return message.toolCalls.map(
            (toolCall: any) =>
              ({
                type: EventType.TOOL_CALL_RESULT,
                toolCallId: toolCall.id,
                messageId: `${toolCall.id}-result`,
                content: "",
                role: "tool",
              }) satisfies BaseEvent,
          );
        });
        return of(...replayedResults, event);
      }),
    ) as ReturnType<InMemoryAgentRunner["connect"]>;
  }
}

export function buildApp() {
  const agents = buildAgents();
  const agentName = process.env.COPILOTKIT_AGENT_NAME ?? "default";
  const defaultAgent =
    agents[agentName] ?? agents.default ?? Object.values(agents)[0];

  if (!defaultAgent)
    throw new Error("At least one CopilotKit agent URL must be configured");

  const runtime = new CopilotRuntime({
    agents: { ...agents, default: defaultAgent },
    runner: new AgentCoreRunner(),
  });

  // CORS has exactly one owner: this endpoint. createCopilotEndpoint always
  // emits Access-Control-Allow-Origin and cannot be told not to — internally it
  // does `cors: corsConfig ? toFetchCorsConfig(corsConfig) : true`, so a falsy
  // value turns the permissive default *on*. If the Function URL also declares
  // CORS, the browser sees two values ("contains multiple values '*, https://…'")
  // and rejects the response, so the Function URL declares none.
  // Pinning the origin here is what replaces that.
  const endpoint = createCopilotEndpoint({
    runtime,
    basePath: "/copilotkit",
    cors: { origin: requireEnv("FRONTEND_ORIGIN") },
  });

  // Verify the caller first, then rate limit, then serve.
  const app = new Hono<{
    Variables: { jwtPayload?: Record<string, unknown> };
  }>();

  // CORS preflight carries no Authorization header by design, so it has to reach
  // the endpoint's CORS handler instead of being rejected by auth. Safe: an
  // OPTIONS request returns headers only, never data or agent behaviour.
  const skipPreflight =
    (middleware: MiddlewareHandler): MiddlewareHandler =>
    async (c, next) =>
      c.req.method === "OPTIONS" ? next() : middleware(c, next);

  // Fails closed: without the Cognito env vars the Lambda refuses to start,
  // rather than silently serving an unauthenticated public endpoint.
  if (process.env.COPILOTKIT_DEV_NO_AUTH === "true") {
    console.warn(
      "[SECURITY] JWT verification disabled via COPILOTKIT_DEV_NO_AUTH — local development only, never deploy this way",
    );
  } else {
    for (const middleware of cognitoAuth())
      app.use("*", skipPreflight(middleware));
  }

  app.use("*", async (c, next) => {
    // Preflight is unauthenticated and returns no data — don't spend a user's
    // request budget on it.
    if (c.req.method === "OPTIONS") return next();
    const payload = c.get("jwtPayload") as Record<string, unknown> | undefined;
    const sub = typeof payload?.sub === "string" ? payload.sub : undefined;
    const key = rateLimitKey(
      sub,
      c.req.header("x-forwarded-for")?.split(",")[0]?.trim() ?? "unknown",
    );
    if (!allowRequest(key)) {
      return c.json(
        { error: "Rate limit exceeded. Please wait and retry." },
        429,
      );
    }
    await next();
  });
  app.route("/", endpoint);
  return app;
}
