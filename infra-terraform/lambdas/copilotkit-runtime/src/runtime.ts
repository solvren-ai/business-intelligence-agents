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
import { Hono } from "hono";

// --- Per-user rate limiting -------------------------------------------------
// Keyed by the JWT sub claim (decoded WITHOUT verification — AgentCore Runtime
// is the auth boundary and rejects invalid tokens downstream; this limiter is
// a cost control, not an auth control), falling back to source IP.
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
  authHeader: string | undefined,
  sourceIp: string,
): string {
  if (authHeader) {
    const token = authHeader.replace(/^Bearer\s+/i, "");
    const parts = token.split(".");
    if (parts.length === 3) {
      try {
        const payload = JSON.parse(
          Buffer.from(parts[1], "base64url").toString("utf-8"),
        );
        if (typeof payload.sub === "string" && payload.sub) {
          return `sub:${payload.sub}`;
        }
      } catch {
        // fall through to IP
      }
    }
  }
  return `ip:${sourceIp}`;
}

function requireEnv(name: string): string {
  const value = process.env[name];
  if (!value) throw new Error(`${name} environment variable is required`);
  return value;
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

  const endpoint = createCopilotEndpoint({ runtime, basePath: "/copilotkit" });

  // Wrap the endpoint so the rate limiter runs before every route.
  const app = new Hono();
  app.use("*", async (c, next) => {
    const key = rateLimitKey(
      c.req.header("authorization") ?? c.req.header("Authorization"),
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
