// card-runner board-block fetch leg: the six-leg board context
// resolution and the MCP-over-HTTP transport (formatBlock through
// makeCallTool) — pure resolution over injected seams. Star shape: this
// leg imports the core leg only, never a sibling leg.
import { FETCH_TIMEOUT_MS, MCP_SERVER_KEY } from "./core.ts";

// --- The C04 board-block leg (migrated; the retired prefetch plugin's
// prompt-hook surface re-targeted at the C03 filesystem once-mark) -------

// Mirrors the schema fence byte-for-byte: the body under the header line is
// one strict YAML document (the header itself is not part of the document),
// card_number is quoted in both derive states so the parsed type stays a
// string across the key-absent degrade, and the footer is `#` comment lines —
// the schema (wekan-mcp skill) declares all three part of the block. Pure —
// the collection stamp comes from the input, never a clock read, so tests and
// callers own the timestamp.
export function formatBlock(fields: any): string {
  const boardKey = fields.boardKey ? String(fields.boardKey) : "";
  const pair = (entry: any) => `  ${JSON.stringify(entry.name)}: ${entry.id}`;
  const cardNumber = (card: any) =>
    JSON.stringify(boardKey ? `${boardKey}-${card.cardNumber}` : String(card.cardNumber));
  const cardsBlock = (cards: any[]) =>
    cards.length === 0
      ? "    cards: []"
      : [
          "    cards:",
          ...cards.map(
            (card: any) =>
              `      - card_number: ${cardNumber(card)}\n` +
              `        card_id: ${card.cardId}\n` +
              `        labels: [${(Array.isArray(card.labels) ? card.labels : [])
                .map((name: any) => JSON.stringify(name))
                .join(", ")}]`,
          ),
        ].join("\n");
  return [
    `Board context (collected ${fields.collectedAt}, ${fields.serverId})`,
    `board_id: ${fields.boardId}`,
    `swimlane_id: ${fields.swimlaneId}`,
    "lists:",
    ...(fields.lists ?? []).map(
      (list: any) =>
        `  - title: ${JSON.stringify(list.name)}\n` +
        `    id: ${list.id}\n` +
        cardsBlock(Array.isArray(list.cards) ? list.cards : []),
    ),
    "custom_fields:",
    ...(fields.customFields ?? []).map(pair),
    "labels:",
    ...(fields.labels ?? []).map(pair),
    ...(boardKey
      ? []
      : [
          "# card_number values are bare: the get_board projection carried no board key at collection time.",
        ]),
    "# Cards are a collection-time snapshot — the walk's get_card confirmation",
    "# and claim-before-move absorb drift. Checklist ids are not included — they",
    "# are live per-card data, resolved at use time. On any id-shaped call",
    "# error, re-resolve this block against the live board before retrying.",
  ].join("\n");
}

// WeKan MCP payloads arrive as an array or wrapped under an envelope key
// ({boards: [...]}, {result: [...]}) — the two result shapes are pinned in
// wekan-mcp-ops.md, the envelope key name is not, so unwrap the first array.
function asArray(value: any): any[] {
  if (Array.isArray(value)) return value;
  if (value && typeof value === "object") {
    const found = Object.values(value).find((entry) => Array.isArray(entry));
    if (Array.isArray(found)) return found;
  }
  return [];
}

// The collector's resolution sequence (wekan-mcp skill): board by title ->
// get_board (labels + the board key, the card_number prefix source) ->
// swimlane by title -> lists filtered by swimlane id (titles repeat across
// swimlanes; list_lists items carry swimlane_id) -> custom fields keyed on
// `name` -> preload_board, asked lean ({ board_id, with_checklists: false }
// — the arg contract's home is the wekan-mcp skill, cited not restated) with
// exactly ONE build-tolerant board_id-only retry: a deployed pre-bump build
// answers the unknown lean arg with a deterministic validation error
// (measured, cf-123 R2 D14), and the block's fence never renders checklist
// state, so the lean ask only bounds the payload. The In Process scope is
// applied client-side: a server-side title filter would answer an empty
// grouping on a renamed swimlane, and every list rendering cards: [] reads as
// an empty board — the throw here degrades to no block instead. A successful
// preload whose swimlane grouping is absent renders every list empty cards +
// one stderr line, never a throw. Unknown titles throw — the caller's failure
// policy turns that into an untouched prompt.
export async function resolveBoardContext(deps: any, opts: any): Promise<string> {
  const { callTool, log } = deps;
  const { boardTitle, swimlaneTitle, serverId, collectedAt } = opts;

  const boards = asArray(await callTool("list_boards", {}));
  const board = boards.find((b: any) => b?.title === boardTitle);
  if (!board) throw new Error(`board not found: ${boardTitle}`);

  const boardInfo = await callTool("get_board", { board_id: board.id });
  const swimlanes = asArray(await callTool("list_swimlanes", { board_id: board.id }));
  const swimlane = swimlanes.find((s: any) => s?.title === swimlaneTitle);
  if (!swimlane) throw new Error(`swimlane not found: ${swimlaneTitle}`);

  const lists = asArray(await callTool("list_lists", { board_id: board.id }));
  const laneLists = lists.filter((l: any) => l?.swimlane_id === swimlane.id);
  const customFields = asArray(await callTool("list_custom_fields", { board_id: board.id }));
  let preload: any;
  try {
    preload = await callTool("preload_board", { board_id: board.id, with_checklists: false });
  } catch {
    // Exactly ONE build-tolerant retry of an idempotent read; the second
    // failure propagates — a failed preload rejects the whole resolve (the
    // outer never-throw budget turns that into an untouched prompt), never
    // a half-shaped block.
    preload = await callTool("preload_board", { board_id: board.id });
  }

  const laneGrouping = asArray(preload?.swimlanes).find((s: any) => s?.id === swimlane.id);
  if (!laneGrouping) {
    (typeof log === "function" ? log : console.error)(
      "board context: the preload carried no swimlane grouping for the target lane — every list renders empty cards",
    );
  }
  const labelNames =
    preload?.label_names && typeof preload.label_names === "object" ? preload.label_names : {};
  const cardsFor = (listId: any) => {
    const entry = asArray(laneGrouping?.lists).find((l: any) => l?.id === listId);
    if (!entry) return [];
    return asArray(entry.cards)
      .filter((card: any) => card?.archived !== true)
      .sort(
        (a: any, b: any) =>
          (typeof a?.sort === "number" ? a.sort : 0) - (typeof b?.sort === "number" ? b.sort : 0),
      )
      .map((card: any) => ({
        cardNumber: card?.card_number,
        cardId: card?.id,
        labels: asArray(card?.label_ids).map((id: any) => labelNames[id] ?? id),
      }));
  };

  return formatBlock({
    collectedAt,
    serverId,
    boardId: board.id,
    swimlaneId: swimlane.id,
    boardKey: boardInfo?.key,
    lists: laneLists.map((l: any) => ({ name: l.title, id: l.id, cards: cardsFor(l.id) })),
    customFields: customFields.map((f: any) => ({ name: f.name, id: f.id })),
    labels: asArray(boardInfo?.labels).map((l: any) => ({ name: l.name, id: l.id })),
  });
}

// AD-381 C06 (owner ruling Q9): the expanded sessions:/prs: sections. They
// ride BEHIND the board-shape core (lists/cards/custom_fields/labels) as
// summary rows only — the full opencode session-call shapes and the forgejo
// API detail live ONLY in the on-demand reference doc
// (skills/wekan/wekan-mcp/references/reconcile-context.md), never in the block.
// The TRIMMING LAW is binding here: one compact line per item, fixed
// per-section caps with a single `+N more` overflow line, and per-section
// degrade — a failed fetch leg renders one `unavailable` line, never a
// raise, never a blocking or empty prompt. The caps are the whole-block
// byte-budget mechanism: bounded rows keep the expanded block inside the
// 2x-today bound the block test pins.

export const SESSIONS_SECTION_CAP = 6;
export const PRS_SECTION_CAP = 6;
// The prs leg's own budget: bounded parallel forge lookups behind one race —
// a slow forge costs the section its `unavailable` line, never the prompt
// (the hook's admission budget stays the outer bound).
export const PRS_SECTION_BUDGET_MS = 3_000;

export function renderSessionsSection(rows: any[]): string {
  const list = Array.isArray(rows) ? rows.filter((r: any) => r && typeof r === "object") : [];
  if (list.length === 0) return "sessions: []";
  const lines = list.slice(0, SESSIONS_SECTION_CAP).map((r: any) =>
    `  - ${String(r.cardId ?? "?")} ${String(r.slug ?? "")} ${String(r.status ?? "?")} session=${String(r.sessionID ?? "?")}`.replace(/\s+/g, " "),
  );
  if (list.length > SESSIONS_SECTION_CAP) lines.push(`  +${list.length - SESSIONS_SECTION_CAP} more`);
  return ["sessions:", ...lines].join("\n");
}

export function renderPrsSection(entries: Array<{ cardId: string; obs: any }>): string {
  const list = Array.isArray(entries) ? entries : [];
  if (list.length === 0) return "prs: []";
  const lines = list.slice(0, PRS_SECTION_CAP).map((e: any) => {
    const obs = e?.obs && typeof e.obs === "object" ? e.obs : {};
    const state = String(obs.state ?? "unknown");
    const pr = obs.pr_number != null ? `pr #${obs.pr_number}` : "no pr";
    const merge = obs.merge_state != null ? ` merge=${obs.merge_state}` : "";
    return `  - ${String(e?.cardId ?? "?")}: ${pr} ${state}${merge}`;
  });
  if (list.length > PRS_SECTION_CAP) lines.push(`  +${list.length - PRS_SECTION_CAP} more`);
  // The CI verdict is NOT answered by the plugin forge leg (the PR route
  // carries no commit-status field and the leg builds no other route) — the
  // section says so instead of fabricating one; the reference doc names the
  // agent-tier carrier.
  lines.push("  # ci verdicts: not answered by the plugin forge leg — resolve via the agent-tier forge read (references/reconcile-context.md)");
  return ["prs:", ...lines].join("\n");
}

async function withinSectionBudget<T>(work: Promise<T>, ms: number): Promise<T> {
  // The section's own bounded race — the same discipline as the hook's
  // admission race, one layer down: a slow leg costs the section, never the
  // prompt. The work promise keeps a race handler either way, so a late
  // rejection after the timer fires stays handled (no unhandled rejection).
  let timer: ReturnType<typeof setTimeout> | undefined;
  try {
    return await Promise.race([
      work,
      new Promise<T>((_, reject) => {
        timer = setTimeout(() => reject(new Error(`section budget ${ms} ms exceeded`)), ms);
      }),
    ]);
  } finally {
    clearTimeout(timer);
  }
}

// The two sections composed behind one board block. deps: listRows() answers
// the RUN REGISTRY rows; lookupPr(slug) answers one forge observation
// (never throws — the forge leg's own law). Per-section degrade: a failed
// leg renders its `unavailable` line and the other section still renders.
export async function renderExpandedSections(deps: any): Promise<string> {
  const log = typeof deps?.log === "function" ? deps.log : () => undefined;
  let rows: any[] = [];
  let rowsOk = true;
  try {
    const listed = await deps.listRows();
    rows = Array.isArray(listed) ? listed.filter((r: any) => r && typeof r === "object") : [];
  } catch (err: any) {
    rowsOk = false;
    log(`block-expand: sessions leg degraded (${String(err?.message ?? err)})`);
  }
  const sessions = rowsOk ? renderSessionsSection(rows) : "sessions: unavailable";
  let prs: string;
  if (!rowsOk) {
    prs = "prs: unavailable"; // no rows, no slugs to look up — the honest degrade
  } else {
    try {
      const tracked = rows.slice(0, PRS_SECTION_CAP);
      const entries = await withinSectionBudget(
        Promise.all(
          tracked.map(async (r: any) => ({
            cardId: String(r?.cardId ?? "?"),
            obs: await deps.lookupPr(String(r?.slug ?? "")),
          })),
        ),
        PRS_SECTION_BUDGET_MS,
      );
      prs = renderPrsSection(entries);
    } catch (err: any) {
      log(`block-expand: prs leg degraded (${String(err?.message ?? err)})`);
      prs = "prs: unavailable";
    }
  }
  return `${sessions}\n${prs}`;
}

// Streamable-HTTP answers as SSE frames or plain JSON; "data:" frames win when
// present. Anything unparseable is null — never a throw on the failure path.
export function parseSseData(text: string): any | null {
  try {
    if (text.includes("data:")) {
      const data = text
        .split("\n")
        .filter((line) => line.startsWith("data:"))
        .pop()
        ?.slice(5)
        .trim();
      return data ? JSON.parse(data) : null;
    }
    return text.trim() ? JSON.parse(text) : null;
  } catch {
    return null;
  }
}

// wekan-mcp-ops.md: tool results arrive in result.structuredContent.result or
// as a JSON string in result.content[].text needing a second parse — prefer
// structured, fall through to the text parts.
export function unwrapToolResult(rpcBody: any): any {
  if (rpcBody?.error) throw new Error(`MCP error ${rpcBody.error.code}: ${rpcBody.error.message}`);
  const result = rpcBody?.result;
  if (!result) throw new Error("MCP response carried no result");
  // A tool-level error result is not a payload: the pre-bump unknown-arg
  // rejection (measured, cf-123 R2 D14) arrives as an isError text part, and
  // parsing that text as data is how a failed preload would reach the caller
  // wearing the every-list cards: [] shape the resolve law above forbids. An
  // isError answer throws, like the protocol-error arm does.
  if (result.isError === true) {
    const firstText = asArray(result.content).find(
      (part: any) => part?.type === "text" && typeof part.text === "string",
    );
    throw new Error(`tool call reported isError: ${firstText?.text ?? "no text part"}`);
  }
  const structured = result.structuredContent;
  if (structured && typeof structured === "object") {
    return structured.result !== undefined ? structured.result : structured;
  }
  for (const part of asArray(result.content)) {
    if (part?.type === "text" && typeof part.text === "string") {
      try {
        return JSON.parse(part.text);
      } catch {
        return part.text;
      }
    }
  }
  return result;
}

// Named-server match, no credentials: the live catalog first, then the project
// config text (question-notify's parsing precedent — locate the quoted server
// key, take the first url after it). null means "no URL discovered", which the
// handler degrades; there is no invented default.
export async function resolveMcpUrl(deps: any): Promise<string | null> {
  try {
    const list = await deps.mcpList?.();
    const entries = Array.isArray(list) ? list : asArray(list?.servers);
    for (const entry of entries) {
      const [name, cfg] = Array.isArray(entry) ? entry : [entry?.name, entry];
      if (name === MCP_SERVER_KEY && typeof cfg?.url === "string") return cfg.url;
    }
  } catch {
    // catalog unavailable — fall through to the config arm
  }
  try {
    const raw = await deps.readConfig();
    if (typeof raw !== "string") return null;
    const idx = raw.indexOf(`"${MCP_SERVER_KEY}"`);
    if (idx < 0) return null;
    const match = raw.slice(idx).match(/"url"\s*:\s*"([^"]+)"/);
    return match ? match[1] : null;
  } catch {
    return null;
  }
}

// One MCP-over-HTTP session per resolve: initialize -> notifications/
// initialized -> tools/call (wekan-mcp-ops.md recipe). Transport failures
// throw into the handler's degrade arm.
export function makeCallTool(url: string): (name: string, args: any) => Promise<any> {
  let sessionId: string | null = null;
  let seq = 0;

  const post = async (method: string, params: any) => {
    const isNotification = method.startsWith("notifications/");
    const payload: any = { jsonrpc: "2.0", method, params };
    if (!isNotification) payload.id = ++seq;
    const headers: Record<string, string> = {
      "Content-Type": "application/json",
      Accept: "application/json, text/event-stream",
    };
    if (sessionId) headers["Mcp-Session-Id"] = sessionId;
    const res = await fetch(url, {
      method: "POST",
      headers,
      body: JSON.stringify(payload),
      signal: AbortSignal.timeout(FETCH_TIMEOUT_MS),
    });
    sessionId = res.headers.get("mcp-session-id") ?? sessionId;
    if (isNotification) return null;
    const body = parseSseData(await res.text());
    if (body === null) throw new Error(`unparseable ${method} response`);
    return body;
  };

  return async (name, args) => {
    if (!sessionId) {
      await post("initialize", {
        protocolVersion: "2025-06-18",
        capabilities: {},
        clientInfo: { name: "opencode-card-runner", version: "1.0.0" },
      });
      await post("notifications/initialized", {});
    }
    const body = await post("tools/call", { name, arguments: args });
    return unwrapToolResult(body);
  };
}
