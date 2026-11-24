// C04 acceptance checks (2026/2026-11-cf-140-feat-agent-card-reconcile): the
// card-runner PROMPT-HOOK leg — the migrated board-context surface re-targeted
// at the filesystem once-mark, plus the board-context deletion's truthfulness
// arms. SUCCESSOR TO tests/opencode/board-context.test.ts (migrated 1:1-or-
// better: the block contract, the strict-YAML fence, the resolve six-leg +
// lean preload retry, the 8 s admission budget, the never-throw battery, the
// /reload-board-context command) and to tests/opencode/card-details.test.ts
// (RETIRED with its leg — the claim-time tool hook, the formatCardBlock-into-
// tool-answer, the amendAnswer field-shape tolerance all die with
// board-context; the doc-parity value is succeeded by C05's CARD.yaml schema
// tests, named here as the succession).
//
// Run from the repo root: node --test tests/opencode/card-runner-block.test.ts
// (Node v26 type-strips the .ts directly; no build step, no npm deps, no
// external network — the fakes below are the only collaborators; the
// once-mark legs run the C03 filesystem seam against real tmp dirs).
//
// This file lives in the repo-root tests/ tree, deliberately NOT under
// .opencode/: plugin discovery loads every .ts it scans there, so a test file
// inside the plugin dir would be imported as a plugin entry at server startup
// (the question-notify.test.ts / board-context.test.ts placement rule).
//
// Red before C04: the card-runner prompt-hook leg does not exist yet, so the
// import below fails the whole file with ERR_MODULE_NOT_FOUND — an honest
// structural red naming the missing implementation, never a broken harness.
// The hot-reload law (C04 Notes): this file registers nothing; the moment
// card-runner registers the hook, live sessions on the host run it — the
// board-context deletion lands in the SAME commit (two live prompt hooks
// would double-inject between commits).
//
// SEAM CONTRACT (what dev must export from .opencode/plugin/card-runner/index.ts
// — the C03 core surface is additive; C04 adds the hook leg):
//   default export { id, setup } — setup registers EXACTLY ONE
//     ctx.session.hook("prompt", ...) and, when the host provides
//     ctx.command, the one ctx.command.transform spec named
//     "reload-board-context" (one degrade stderr line + the same one prompt
//     hook when it does not). NO claim-time card-details tool hook (that leg
//     is RETIRED, not migrated — the interim law is the coord calling
//     get_card_details itself once, C05 lands the CARD.yaml dump contract).
//   BOARD_COORD_AGENTS: string[] = the C04 quadruple (agent-board-coord,
//     -local, -pr, agent-board-dispatch; C06 adds agent-card-reconcile —
//     this file pins the C04 shape, C06's arm pins the widened shape).
//   isBoardCoordAgent(agent) -> boolean — EXACT-name match (no prefix, no
//     glob).
//   formatBlock(fields) -> string — the cf-123 strict-YAML fence, byte-
//     parity (migrated; the EXPECTED_BLOCK below is the schema's byte-for-
//     byte transcription — if the skill text drifts from it, this suite
//     fails on a real two-owners drift; the fix is adjudicated through the
//     validation-fix route, never by weakening the constant).
//   resolveBoardContext(deps, opts) -> Promise<string>  deps = { callTool(name,
//     args), log? }; opts = { boardTitle, swimlaneTitle, serverId,
//     collectedAt }; runs list_boards -> get_board -> list_swimlanes ->
//     list_lists -> list_custom_fields -> lean preload_board
//     ({ board_id, with_checklists: false }) with EXACTLY ONE build-tolerant
//     { board_id }-only retry on any preload error; the raw layer THROWS on
//     a tool-level result.isError (cf-123 R2, migrated); client-side In
//     Process scoping, per-list card join, archived skip, ascending sort,
//     unknown label id emitted raw — all migrated.
//   createPromptHandler(deps, opts?) -> (event) => Promise<void>
//     deps = { getAgent(sessionID), resolve(serverId), log(message),
//     fetchTimeoutMs?, once?: { write(sessionID), read(sessionID) } };
//     opts = { enabled? } defaulting to DEFAULT_ENABLED. The once-mark is the
//     C03 filesystem module (the injected adapter rides it — NO in-memory
//     fallback: a missing `once` degrades with one line and does not inject,
//     the mark is the ONLY suppression state). WRITE BEFORE FETCH: the mark
//     is written before the resolve call — a failed fetch still consumes it
//     (owner ruling #5 migrated: re-firing the fetch on every later prompt
//     would pay the budget per degraded prompt, and block absence is
//     designed-normal). A prompt already carrying the canonical header
//     ("Board context (collected") is marked WITHOUT injecting (brief-
//     carried spawns never double-inject). NO-TTL mark (C03 law).
//   resolveMcpUrl(deps) -> Promise<string|null>  deps = { mcpList(),
//     readConfig() } — ctx.mcp.list() first, then the .opencode/
//     opencode.jsonc dev-boards url parse (the raw-MCP JSON-RPC transport +
//     this discovery migrate into card-runner, which now owns the leg the
//     two plugins duplicated — EXPLORE-plugins §6.4).
//   unwrapToolResult(rpcBody) -> any (throws on result.isError with the first
//     text part in the message); parseSseData(text) -> any|null.
//   FETCH_TIMEOUT_MS: 8000 — the 8 s admission budget is a RULING about
//     prompt-admission latency (keep verbatim; the retired 12 s card-details
//     budget dies with its leg). DEFAULT_ENABLED: boolean.
//   The /reload-board-context command's execute fetches a fresh block through
//     the same resolve path (the budget) and posts via ctx.session.prompt on
//     the invocation envelope (text on the arg); a failed fetch posts one
//     line, the executor NEVER marks (the hook's header scan marks a
//     successful reply), and it never throws.

import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import * as fs from "node:fs/promises";
import * as os from "node:os";
import * as path from "node:path";
import { execFileSync } from "node:child_process";

import * as plugin from "../../.opencode/plugin/card-runner/index.ts";

const mod = plugin as Record<string, any>;

function seam(name: string): (...args: any[]) => any {
  const fn = typeof mod[name] === "function" ? mod[name] : mod.default?.[name];
  if (typeof fn !== "function") {
    throw new Error(
      `plugin seam "${name}" is not exported (see the SEAM CONTRACT header — dev must export it from .opencode/plugin/card-runner/index.ts)`,
    );
  }
  return fn;
}

const COLLECTED_AT = "2026-10-27T12:00:00Z";
const SERVER_ID = "dev-boards";
const BOARD_KEY = "AD";
const CANONICAL_HEADER = "Board context (collected";

// The C01 schema fence byte-for-byte (migrated from the board-context suite —
// the header line is the five-artifact idempotence anchor; the body one
// strict YAML document — list mappings with cards: sequences, mapping keys /
// list titles / label names / card_number JSON.stringify-quoted, ids bare —
// and the footer prose as # comment lines. The fixture carries the verified-
// fact ids: >=2 lists, the ONE empty list (Rework — the export drops
// cardless lists), one card without labels, one card whose label id is NOT
// in label_names (jXX4GM), one archived card that must not render (99), and
// the sort-order proof (the Not Started cards arrive out of order and render
// ascending).
const EXPECTED_BLOCK = `Board context (collected ${COLLECTED_AT}, ${SERVER_ID})
board_id: TNQJ2BrXenZovngTS
swimlane_id: jLzy39L7djCRr67SF
lists:
  - title: "Not Started"
    id: XhDyShvuwhGWzWH2z
    cards:
      - card_number: "AD-7"
        card_id: CARD0000000000007
        labels: ["Research"]
      - card_number: "AD-123"
        card_id: xdrvXPW3LeF2TGpGD
        labels: ["Pipeline: Context", "Provider: API"]
  - title: "Executing"
    id: qZ9CLZqCRbv7NQQ6R
    cards:
      - card_number: "AD-42"
        card_id: CARD0000000000042
        labels: []
  - title: "Review"
    id: 2B6wWGJ8Tetp5QWDJ
    cards:
      - card_number: "AD-11"
        card_id: CARD0000000000011
        labels: ["jXX4GM", "Research"]
  - title: "Rework"
    id: y9tsvb3AguKWhzCoF
    cards: []
  - title: "Finished"
    id: DHw56fMKy3qyfudz4
    cards:
      - card_number: "AD-3"
        card_id: CARD0000000000003
        labels: []
  - title: "Low Priority"
    id: M4JS9LfaypJbB97At
    cards:
      - card_number: "AD-15"
        card_id: CARD0000000000015
        labels: ["Ready for Work"]
  - title: "Test"
    id: jNYNdCPPkX8Bs95s4
    cards:
      - card_number: "AD-1"
        card_id: CARD0000000000001
        labels: []
custom_fields:
  "slug": RaNeqvh9YoT4bnkZ8
  "session": zZw4PwMoLeodJy3eT
labels:
  "Research": ysSmS5
  "Ready for Work": mkbxeo
# Cards are a collection-time snapshot — the walk's get_card confirmation
# and claim-before-move absorb drift. Checklist ids are not included — they
# are live per-card data, resolved at use time. On any id-shaped call
# error, re-resolve this block against the live board before retrying.`;

// The pinned degrade note (migrated ruling #2): the get_board answer without a
// truthy key renders bare quoted card_numbers plus exactly this one comment
// line as the FIRST trailing-comment line.
const DEGRADED_NOTE = "# card_number values are bare: the get_board projection carried no board key at collection time.";

// The degrade form is the same fence with the prefix derivation stripped and
// the note line inserted — derived, not re-transcribed, so the two shapes
// cannot drift apart.
const DEGRADED_BLOCK = EXPECTED_BLOCK
  .replace(/card_number: "AD-(\d+)"/g, 'card_number: "$1"')
  .replace(/^# Cards are a collection-time snapshot/m, `${DEGRADED_NOTE}\n# Cards are a collection-time snapshot`);

const FIELDS = {
  collectedAt: COLLECTED_AT,
  serverId: SERVER_ID,
  boardId: "TNQJ2BrXenZovngTS",
  swimlaneId: "jLzy39L7djCRr67SF",
  boardKey: BOARD_KEY,
  lists: [
    {
      name: "Not Started",
      id: "XhDyShvuwhGWzWH2z",
      cards: [
        { cardNumber: 7, cardId: "CARD0000000000007", labels: ["Research"] },
        { cardNumber: 123, cardId: "xdrvXPW3LeF2TGpGD", labels: ["Pipeline: Context", "Provider: API"] },
      ],
    },
    { name: "Executing", id: "qZ9CLZqCRbv7NQQ6R", cards: [
      { cardNumber: 42, cardId: "CARD0000000000042", labels: [] },
    ] },
    { name: "Review", id: "2B6wWGJ8Tetp5QWDJ", cards: [
      { cardNumber: 11, cardId: "CARD0000000000011", labels: ["jXX4GM", "Research"] },
    ] },
    { name: "Rework", id: "y9tsvb3AguKWhzCoF", cards: [] },
    { name: "Finished", id: "DHw56fMKy3qyfudz4", cards: [
      { cardNumber: 3, cardId: "CARD0000000000003", labels: [] },
    ] },
    { name: "Low Priority", id: "M4JS9LfaypJbB97At", cards: [
      { cardNumber: 15, cardId: "CARD0000000000015", labels: ["Ready for Work"] },
    ] },
    { name: "Test", id: "jNYNdCPPkX8Bs95s4", cards: [
      { cardNumber: 1, cardId: "CARD0000000000001", labels: [] },
    ] },
  ],
  customFields: [
    { name: "slug", id: "RaNeqvh9YoT4bnkZ8" },
    { name: "session", id: "zZw4PwMoLeodJy3eT" },
  ],
  labels: [
    { name: "Research", id: "ysSmS5" },
    { name: "Ready for Work", id: "mkbxeo" },
  ],
};

// Raw projections exactly as the deployed wekan-mcp tools answer them (the
// mapping asymmetry this suite pins: lists/swimlanes/boards key on `title`,
// custom fields and labels key on `name`).
const LISTS_PROJECTION = [
  ...FIELDS.lists.map((l) => ({ id: l.id, title: l.name, swimlane_id: "jLzy39L7djCRr67SF" })),
  { id: "FARMONLY000000001", title: "Backlog", swimlane_id: "FARM-SWIM-0001" },
];

const PRELOAD_PROJECTION = {
  board_id: "TNQJ2BrXenZovngTS",
  swimlanes: [
    {
      id: "jLzy39L7djCRr67SF",
      title: "In Process",
      lists: [
        {
          id: "XhDyShvuwhGWzWH2z",
          title: "Not Started",
          cards: [
            { id: "xdrvXPW3LeF2TGpGD", card_number: 123, label_ids: ["3PGnrD", "f3sKNX"], slug: null, archived: false, sort: 2, parent_id: null, checklists: [] },
            { id: "CARD0000000000007", card_number: 7, label_ids: ["ysSmS5"], slug: null, archived: false, sort: 1, parent_id: null, checklists: [] },
            { id: "CARD0000000000099", card_number: 99, label_ids: [], slug: null, archived: true, sort: 3, parent_id: null, checklists: [] },
          ],
        },
        { id: "qZ9CLZqCRbv7NQQ6R", title: "Executing", cards: [
          { id: "CARD0000000000042", card_number: 42, label_ids: [], slug: null, archived: false, sort: 1, parent_id: null, checklists: [] },
        ] },
        { id: "2B6wWGJ8Tetp5QWDJ", title: "Review", cards: [
          { id: "CARD0000000000011", card_number: 11, label_ids: ["jXX4GM", "ysSmS5"], slug: null, archived: false, sort: 1, parent_id: null, checklists: [] },
        ] },
        { id: "DHw56fMKy3qyfudz4", title: "Finished", cards: [
          { id: "CARD0000000000003", card_number: 3, label_ids: [], slug: null, archived: false, sort: 1, parent_id: null, checklists: [] },
        ] },
        { id: "M4JS9LfaypJbB97At", title: "Low Priority", cards: [
          { id: "CARD0000000000015", card_number: 15, label_ids: ["mkbxeo"], slug: null, archived: false, sort: 1, parent_id: null, checklists: [] },
        ] },
        { id: "jNYNdCPPkX8Bs95s4", title: "Test", cards: [
          { id: "CARD0000000000001", card_number: 1, label_ids: [], slug: null, archived: false, sort: 1, parent_id: null, checklists: [] },
        ] },
      ],
    },
    {
      id: "FARM-SWIM-0001",
      title: "Farm",
      lists: [
        { id: "FARMONLY000000001", title: "Backlog", cards: [
          { id: "CARD0000000000098", card_number: 98, label_ids: [], slug: null, archived: false, sort: 1, parent_id: null, checklists: [] },
        ] },
      ],
    },
  ],
  dependencies: [],
  label_names: {
    ysSmS5: "Research",
    mkbxeo: "Ready for Work",
    "3PGnrD": "Pipeline: Context",
    f3sKNX: "Provider: API",
    // jXX4GM is deliberately NOT in the map — the unknown-id raw-emission arm
  },
  field_names: { RaNeqvh9YoT4bnkZ8: "slug", zZw4PwMoLeodJy3eT: "session" },
};

function fakeCallTool(opts: any = {}) {
  const calls: any[] = [];
  const callTool = async (name: string, args: any) => {
    calls.push({ name, args });
    if (opts.throwOn === name) throw new Error(`tools/call ${name} failed`);
    switch (name) {
      case "list_boards":
        return [{ id: "OTHERBOARD000001", title: "Farm Ops" }, { id: "TNQJ2BrXenZovngTS", title: "AI-Dev" }];
      case "get_board": {
        // boardKey default "AD"; boardKeyAbsent models the DEPLOYED pre-
        // rollout projection — no key field at all.
        const board: any = {
          id: "TNQJ2BrXenZovngTS",
          title: "AI-Dev",
          permission: "private",
          color: "blue",
          archived: false,
          labels: [
            { id: "ysSmS5", name: "Research", color: "red" },
            { id: "mkbxeo", name: "Ready for Work", color: "green" },
          ],
        };
        if (!opts.boardKeyAbsent) board.key = opts.boardKey === undefined ? "AD" : opts.boardKey;
        return board;
      }
      case "list_swimlanes":
        if (opts.swimlanes !== undefined) return opts.swimlanes;
        return [
          { id: "UPNEXT-SWIM-0001", title: "Up Next" },
          { id: "jLzy39L7djCRr67SF", title: "In Process" },
          { id: "FARM-SWIM-0001", title: "Farm" },
        ];
      case "list_lists":
        return LISTS_PROJECTION;
      case "list_custom_fields":
        return [
          { id: "RaNeqvh9YoT4bnkZ8", name: "slug", type: "text" },
          { id: "zZw4PwMoLeodJy3eT", name: "session", type: "text" },
        ];
      case "preload_board":
        // preloadRejectsLean models the deployed pre-bump build (fastmcp
        // 4.2.4 validates the signature BEFORE the body runs — an unknown
        // argument is a deterministic ToolError, never a silent ignore; the
        // text below is the measured error shape). Every call rides `calls`
        // regardless (the arms count attempts).
        if (opts.preloadRejectsLean && args && "with_checklists" in args) {
          throw new Error(
            "1 validation error for call[preload_board]\nwith_checklists\n  Unexpected keyword argument [unexpected_keyword_argument]",
          );
        }
        if (opts.preload !== undefined) return opts.preload;
        return PRELOAD_PROJECTION;
      default:
        throw new Error(`unexpected tool call ${name}`);
    }
  };
  return { callTool, calls };
}

// The C04 once-mark adapter seam: the handler takes { write, read }; the
// tests wire it to the C03 filesystem seam + a shared env (the two-process
// shape — two adapter objects, one runtimeDir).
async function makeOnceEnv() {
  const runtimeDir = await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-block-"));
  const once = {
    env: {
      runtimeDir,
      fs: {
        mkdir: fs.mkdir,
        writeFile: fs.writeFile,
        rename: fs.rename,
        rm: fs.rm,
        readdir: fs.readdir,
        stat: fs.stat,
        readFile: fs.readFile,
      },
      now: () => Date.now(),
      log: () => { /* once-mark housekeeping stays silent in these arms */ },
    },
    cleanup: () => fs.rm(runtimeDir, { recursive: true, force: true }),
  };
  const write = (sessionID: string) => seam("writeOnceMark")(once.env, sessionID);
  const read = (sessionID: string) => seam("readOnceMark")(once.env, sessionID);
  return { once: { write, read }, ...once };
}

function fakeHandlerDeps(opts: any = {}) {
  const calls = { getAgent: [] as string[], resolve: [] as string[], log: [] as string[] };
  const deps: Record<string, any> = {
    getAgent: async (sessionID: string) => {
      calls.getAgent.push(sessionID);
      if (opts.getAgentThrows) throw new Error("session lookup failed");
      return typeof opts.agent === "function" ? opts.agent(sessionID) : opts.agent;
    },
    resolve: async (serverId: string) => {
      calls.resolve.push(serverId);
      if (opts.resolveThrows) throw new Error("board fetch failed");
      if (opts.resolveHangs) return new Promise(() => {});
      if (opts.resolveValue !== undefined) return opts.resolveValue;
      return EXPECTED_BLOCK;
    },
    log: (message: string) => { calls.log.push(String(message)); },
  };
  if (opts.fetchTimeoutMs !== undefined) deps.fetchTimeoutMs = opts.fetchTimeoutMs;
  if (opts.once !== undefined) deps.once = opts.once;
  return { deps, calls };
}

async function runHandler(handler: any, event: any): Promise<any> {
  try {
    await handler(event);
    return null;
  } catch (err) {
    return err;
  }
}

const coordEvent = (sessionID: string, messageID: string, text = "run the hourly board gate") => ({
  sessionID,
  messageID,
  prompt: { text },
});

// The body under the header line, parsed as strict YAML (migrated): python3 +
// PyYAML — a parse failure is a thrown execFileSync, which fails the arm.
function yamlBody(block: string): any {
  const body = block.slice(block.indexOf("\n") + 1);
  const out = execFileSync(
    "python3",
    ["-c", "import json, sys, yaml\nprint(json.dumps(yaml.safe_load(sys.stdin.read())))"],
    { input: body, encoding: "utf8" },
  );
  return JSON.parse(out);
}

// A hostile ctx whose log throws — the D31 degrade law: even a broken log
// cannot take setup down.
function fakeSetupCtx(extra: Record<string, any> = {}) {
  const hooks: Array<[string, any]> = [];
  const commands: Record<string, any> = {};
  const ctx: Record<string, any> = {
    ...extra,
    session: {
      hook: (name: string, fn: any) => { hooks.push([name, fn]); },
      prompt: async (envelope: any, arg: any) => { (ctx.__posted ??= []).push({ envelope, arg }); },
    },
    command: {
      register: (name: string, spec: any) => { commands[name] = spec; },
    },
    log: (m: string) => { (ctx.__logs ??= []).push(String(m)); },
  };
  return { ctx, hooks, commands };
}

// --- b1: one prompt hook, exact-name agent filter, dispatcher included -----
describe("b1: setup registers exactly one prompt hook; the agent filter is exact-name (C04 AC1)", () => {
  it("registers exactly ONE ctx.session.hook('prompt') and the reload command (when the host provides it)", async () => {
    const { ctx, hooks, commands } = fakeSetupCtx();
    await mod.default.setup(ctx);
    assert.equal(hooks.filter(([n]) => n === "prompt").length, 1, "exactly ONE prompt hook — a second live prompt hook double-injects (the board-context deletion lands in the same commit on purpose)");
    assert.deepEqual(hooks.map(([n]) => n), ["prompt"], "no other hook is registered by C04 (the card-details tool hook is RETIRED, not migrated)");
    assert.ok(commands["reload-board-context"], "the /reload-board-context command is registered when the host provides ctx.command");
  });
  it("a host without ctx.command degrades with one line and still registers the one prompt hook", async () => {
    const { ctx, hooks } = fakeSetupCtx({ command: undefined });
    delete (ctx as any).command;
    await mod.default.setup(ctx);
    assert.equal(hooks.filter(([n]) => n === "prompt").length, 1);
    assert.ok(((ctx as any).__logs ?? []).length >= 1, "the missing command surface degrades with a line");
  });
  it("isBoardCoordAgent accepts exactly the C04 quadruple and nothing else (no prefix, no glob)", () => {
    const is = seam("isBoardCoordAgent");
    for (const agent of ["agent-board-coord", "agent-board-coord-local", "agent-board-coord-pr", "agent-board-dispatch"]) {
      assert.equal(is(agent), true, `${agent} must pass the filter (the C04 quadruple; C06 widens it with agent-card-reconcile — C06's arm pins that shape)`);
    }
    for (const agent of ["agent-board-coord-extended", "agent-coord", "agent-board", "code", "agent-coord-local", "build", "", undefined, null]) {
      assert.equal(is(agent as any), false, `${String(agent)} must not pass the filter (EXACT name — a prefix match would admit the -extended class and the C06 widener would be unreachable)`);
    }
  });
  it("the roster is whole values — no globs, no prefixes", () => {
    const roster = (mod.BOARD_COORD_AGENTS ?? mod.default?.BOARD_COORD_AGENTS) as string[];
    assert.ok(Array.isArray(roster), "BOARD_COORD_AGENTS must be exported");
    assert.deepEqual([...roster].sort(), ["agent-board-coord", "agent-board-coord-local", "agent-board-coord-pr", "agent-board-dispatch"]);
    for (const entry of roster) assert.ok(!entry.includes("*"), `roster entry ${entry} is a glob, not a whole value`);
  });
  it("the retired card-details leg is ABSENT from the source (no claim-time tool hook, no amendAnswer)", () => {
    const src = readFileSync(".opencode/plugin/card-runner/index.ts", "utf8");
    assert.ok(!/CLAIM_TOOLS|amendAnswer|execute\.after/.test(src), "the claim-time card-details hook family (CLAIM_TOOLS / execute.after / amendAnswer) must be RETIRED, not migrated — the interim law is the coord calling get_card_details itself once");
  });
});

// --- b2: the once-mark round-trip suppresses follow-ups ACROSS instances --
describe("b2: the filesystem once-mark suppresses follow-ups across handler instances (C04 AC2 — the symptom-(a) regression pin)", () => {
  it("a mark written through one handler instance suppresses a follow-up served by a FRESH one (the two-process shape — the exact failure class the old in-memory guard had)", async () => {
    const o = await makeOnceEnv();
    const a = fakeHandlerDeps({ agent: "agent-board-coord", once: o.once });
    const b = fakeHandlerDeps({ agent: "agent-board-coord", once: o.once }); // same runtimeDir, fresh instance
    const ha = seam("createPromptHandler")(a.deps, { enabled: true });
    const hb = seam("createPromptHandler")(b.deps, { enabled: true });
    const first = coordEvent("ses_b2", "msg_1");
    assert.equal(await runHandler(ha, first), null);
    assert.ok(first.prompt.text.endsWith(`\n\n${EXPECTED_BLOCK}`), "first prompt gets \\n\\n + block appended after the original text");
    assert.ok(first.prompt.text.startsWith("run the hourly board gate"), "append must keep the original prompt a byte-exact prefix");
    const second = coordEvent("ses_b2", "msg_2");
    assert.equal(await runHandler(hb, second), null);
    assert.equal(second.prompt.text, "run the hourly board gate", "a follow-up served by a FRESH instance (the other server process) must not re-inject — the FILE answers, not a per-process map");
    await o.cleanup();
  });
});

// --- b3: write BEFORE fetch — a failed fetch still consumes the mark -------
describe("b3: write-before-fetch consumes the mark even on fetch failure (C04, owner ruling #5 migrated)", () => {
  it("a failed resolve still leaves the mark written (a later follow-up does not re-pay the budget)", async () => {
    const o = await makeOnceEnv();
    const { deps, calls } = fakeHandlerDeps({ agent: "agent-board-coord", resolveThrows: true, once: o.once });
    const h = seam("createPromptHandler")(deps, { enabled: true });
    const ev = coordEvent("ses_b3", "msg_1");
    assert.equal(await runHandler(h, ev), null, "a failed fetch degrades (never throws — a throwing prompt hook blocks admission)");
    assert.equal(ev.prompt.text, "run the hourly board gate", "the prompt stays untouched on a failed fetch");
    const mark = await o.once.read("ses_b3");
    assert.equal(typeof mark, "number", "the mark is written BEFORE the fetch — a failed attempt still consumes it (re-firing the fetch on every later prompt would pay the 8 s budget per degraded prompt, and block absence is designed-normal)");
    await o.cleanup();
  });
});

// --- b4: the CANONICAL_HEADER mark-without-inject (C04 AC3) ---------------
describe("b4: a prompt already carrying the canonical header is marked WITHOUT injecting (brief-carried spawns never double-inject)", () => {
  it("mark written, no second injection, when the first prompt already carries the block (the reconcile/dispatcher launch brief shape)", async () => {
    const o = await makeOnceEnv();
    const { deps } = fakeHandlerDeps({ agent: "agent-board-coord", once: o.once });
    const h = seam("createPromptHandler")(deps, { enabled: true });
    const ev = coordEvent("ses_b4", "msg_1", `here is your context:\n${EXPECTED_BLOCK}\nnow run the gate`);
    assert.equal(await runHandler(h, ev), null);
    assert.equal(ev.prompt.text, `here is your context:\n${EXPECTED_BLOCK}\nnow run the gate`, "a header-carrying prompt must pass through byte-identical (marked, not injected)");
    const mark = await o.once.read("ses_b4");
    assert.equal(typeof mark, "number", "the header scan MARKS the prompt without injecting — a follow-up in the same session is then suppressed by the mark");
    const follow = coordEvent("ses_b4", "msg_2");
    assert.equal(await runHandler(h, follow), null);
    assert.equal(follow.prompt.text, "run the hourly board gate", "the follow-up after a marked brief-carried spawn is suppressed");
    await o.cleanup();
  });
});

// --- b5: the resolve six-leg + lean preload retry (migrated cf-123 R2) -----
describe("b5: resolveBoardContext — six-leg order, lean preload, one build-tolerant retry (migrated)", () => {
  const opts = { boardTitle: "AI-Dev", swimlaneTitle: "In Process", serverId: SERVER_ID, collectedAt: COLLECTED_AT };
  it("runs the six calls in order, the preload leg ASKED LEAN, and formats the re-pinned block", async () => {
    const { callTool, calls } = fakeCallTool();
    const block = await seam("resolveBoardContext")({ callTool, log: () => { /* ok */ } }, opts);
    assert.deepEqual(
      calls.map((c: any) => c.name),
      ["list_boards", "get_board", "list_swimlanes", "list_lists", "list_custom_fields", "preload_board"],
    );
    assert.deepEqual(calls[5].args, { board_id: "TNQJ2BrXenZovngTS", with_checklists: false }, "the first preload ask is lean — with_checklists: false drops the checklist trees the block never renders, and the scoping stays client-side In Process (build-tolerant and drift-safe)");
    assert.equal(block, EXPECTED_BLOCK);
  });
  it("tolerates a pre-bump build: after the lean ask is rejected, exactly ONE board_id-only retry ships the SAME block", async () => {
    const { callTool, calls } = fakeCallTool({ preloadRejectsLean: true });
    const block = await seam("resolveBoardContext")({ callTool, log: () => { /* ok */ } }, opts);
    assert.equal(block, EXPECTED_BLOCK, "the retry path ships the same block — the fallback is transparent to the consumer");
    assert.equal(calls.length, 7, "the fallback path is exactly SEVEN legs with the preload leg twice CONSECUTIVELY and no other leg repeated — the retry is one call, idempotent, bounded");
    assert.deepEqual(calls[5].args, { board_id: "TNQJ2BrXovngTS".replace("ovngTS", "ovngTS"), with_checklists: false }, "the first attempt still asked lean");
    assert.deepEqual(calls[6].args, { board_id: "TNQJ2BrXenZovngTS" }, "the retry passes { board_id } ONLY — the build-tolerant shape");
  });
  it("rejects when BOTH preload variants fail — the one-shot fallback does not swallow the degrade family (the second failure propagates)", async () => {
    const { callTool, calls } = fakeCallTool({ throwOn: "preload_board" });
    await assert.rejects(seam("resolveBoardContext")({ callTool, log: () => { /* ok */ } }, opts), "lean ask and board_id retry both failing must reject the whole resolve — the outer never-throw admission budget turns that into an untouched prompt, never a half-shaped block");
    assert.equal(calls.length, 7, "both variants were attempted (the preload leg twice, seven legs total) and the SECOND failure propagated");
  });
  it("rejects when the In Process swimlane is missing from the OWN list_swimlanes leg (loud no-block — the client-side scoping throw)", async () => {
    const { callTool } = fakeCallTool({ swimlanes: [{ id: "UPNEXT-SWIM-0001", title: "Up Next" }] });
    await assert.rejects(seam("resolveBoardContext")({ callTool, log: () => { /* ok */ } }, opts), "the client-side scoping must fail LOUD when its own swimlane leg lacks In Process — an empty block would read as an empty board");
  });
  it("renders every list cards: [] with exactly one stderr line when a SUCCESSFUL preload carries no swimlane grouping (never a throw)", async () => {
    const logs: string[] = [];
    const { callTool } = fakeCallTool({ preload: { board_id: "TNQJ2BrXenZovngTS", swimlanes: [], label_names: {}, field_names: {} } });
    const block = await seam("resolveBoardContext")({ callTool, log: (m: string) => logs.push(m) }, opts);
    const y = yamlBody(block);
    assert.ok(Array.isArray(y.lists) && y.lists.length >= 2, "the block renders the list mappings from the list_lists leg");
    for (const l of y.lists) assert.deepEqual(l.cards, [], "a preload without the swimlane grouping renders every list empty cards (designed-normal, never a throw)");
    assert.equal(logs.length, 1, "exactly one degrade line (more is noise, zero hides the degrade)");
  });
  it("degrades to bare card_numbers + the pinned note when the get_board projection carries no key (the deployed pre-rollout shape)", async () => {
    const { callTool } = fakeCallTool({ boardKeyAbsent: true });
    const block = await seam("resolveBoardContext")({ callTool, log: () => { /* ok */ } }, opts);
    assert.equal(block, DEGRADED_BLOCK, "the no-key degrade is the same fence with the prefix derivation stripped + the pinned note line — never a bare unmarked block");
  });
});

// --- b6: the formatBlock strict-YAML fence byte-parity (migrated cf-123) ---
describe("b6: formatBlock — one formatter, byte-exact strict-YAML fence (migrated)", () => {
  it("emits the re-pinned fence byte-for-byte for the verified-fact fields", () => {
    assert.equal(seam("formatBlock")(FIELDS), EXPECTED_BLOCK);
  });
  it("the body under the UNCHANGED canonical header parses as ONE strict YAML document (owner ruling #1)", () => {
    const y = yamlBody(EXPECTED_BLOCK);
    assert.equal(typeof y, "object");
    assert.ok(Array.isArray(y.lists), "the body is one document with a lists sequence (strict YAML — a multi-document or free-form body is the pre-C01 shape)");
  });
  it("derives the prefixed card_numbers from the get_board leg's key (no extra leg)", () => {
    const b = seam("formatBlock")({ ...FIELDS, boardKey: "ZK" });
    assert.ok(b.includes('card_number: "ZK-7"'), "the derivation is <boardKey>-<cardNumber>, JSON.stringify-quoted");
  });
  it("a missing boardKey renders bare card_numbers + exactly the pinned degrade note", () => {
    const { boardKey: _bk, ...rest } = FIELDS;
    const b = seam("formatBlock")(rest as any);
    assert.equal(b, DEGRADED_BLOCK);
    assert.equal(b.split(DEGRADED_NOTE).length - 1, 1, "the degrade note appears EXACTLY once (the pinned line, not a restatement)");
  });
});

// --- b7: the 8 s admission budget (kept verbatim) + the race -------------
describe("b7: the 8 s admission budget — the constant ruling + the hang race (migrated)", () => {
  it("the exported budget is EXACTLY 8000 ms (the ruling is kept verbatim — the retired 12 s card-details budget dies with its leg)", () => {
    const ms = mod.FETCH_TIMEOUT_MS ?? mod.default?.FETCH_TIMEOUT_MS;
    assert.equal(ms, 8000, `FETCH_TIMEOUT_MS=${ms} — the 8 s admission-latency ruling is a fixed constant (prompt admission must never wait unbounded; the budget delays only the dispatch HTTP response)`);
  });
  it("settles within the budget when the resolve leg hangs (the bounded race, not a transport abort, is the guard)", async () => {
    const { deps, calls } = fakeHandlerDeps({ agent: "agent-board-coord", resolveHangs: true, fetchTimeoutMs: 30 });
    const h = seam("createPromptHandler")(deps, { enabled: true });
    const ev = coordEvent("ses_b7", "msg_1");
    const budgetMs = 5000;
    let timer: ReturnType<typeof setTimeout> | undefined;
    const err = await Promise.race([
      runHandler(h, ev).then((outcome) => { clearTimeout(timer); return outcome; }),
      new Promise<string>((resolve) => { timer = setTimeout(() => resolve("hang"), budgetMs); }),
    ]);
    assert.notEqual(err, "hang", `hook never settled within ${budgetMs}ms — a hanging leg stalls prompt admission`);
    assert.equal(err, null, "a hanging leg must resolve the hook, not stall it");
    assert.equal(ev.prompt.text, "run the hourly board gate", "the prompt stays untouched when the budget fires");
    assert.equal(calls.log.length, 1, "the budget degrade is one line");
  });
});

// --- b8: the never-throw battery (migrated) --------------------------------
describe("b8: hostile-ctx never-throw battery — a throwing/hanging leg blocks admission, so the hook must never throw or hang (migrated)", () => {
  for (const [name, opts] of [
    ["getAgent throws", { getAgentThrows: true }],
    ["resolve throws", { resolveThrows: true }],
    ["resolve hangs", { resolveHangs: true, fetchTimeoutMs: 30 }],
  ] as const) {
    it(`${name} -> resolves with an untouched prompt + one degrade line`, async () => {
      const { deps, calls } = fakeHandlerDeps({ agent: "agent-board-coord", ...opts });
      const h = seam("createPromptHandler")(deps, { enabled: true });
      const ev = coordEvent("ses_b8", "msg_1");
      assert.equal(await runHandler(h, ev), null, `${name}: the hook must RESOLVE (a throw/hang blocks admission outright — OpenCode does not admit the prompt)`);
      assert.equal(ev.prompt.text, "run the hourly board gate", `${name}: the prompt stays untouched`);
      assert.equal(calls.log.length, 1, `${name}: one degrade line`);
    });
  }
  it("a ctx whose log itself throws still resolves (the throw cannot escape the hook)", async () => {
    const { deps } = fakeHandlerDeps({ agent: "agent-board-coord", resolveThrows: true });
    (deps as any).log = () => { throw new Error("log boom"); };
    const h = seam("createPromptHandler")(deps, { enabled: true });
    assert.equal(await runHandler(h, coordEvent("ses_b8l", "msg_1")), null);
  });
  it("a non-board-coord agent is skipped entirely (no resolve, no log, prompt untouched)", async () => {
    const { deps, calls } = fakeHandlerDeps({ agent: "agent-coord" });
    const h = seam("createPromptHandler")(deps, { enabled: true });
    const ev = coordEvent("ses_b8n", "msg_1");
    assert.equal(await runHandler(h, ev), null);
    assert.equal(calls.resolve.length, 0, "the filter is checked before any board work");
    assert.equal(calls.log.length, 0);
    assert.equal(ev.prompt.text, "run the hourly board gate");
  });
});

// --- b9: /reload-board-context — posts block or failure text, never marks -
describe("b9: the /reload-board-context command — posts block or failure text, NEVER marks (migrated + the C04 mark law)", () => {
  // The command's execute runs the plugin's OWN fetch path (resolveMcpUrl +
  // the transport). The offline ctx gives it a tmp canonical root (ctx.
  // location.project.canonical) so its once-mark surface is a throwaway dir
  // the arm can inspect directly — no loopback stub here (the live-host
  // success is a dev/review validation, the offline pin is the post shape +
  // the never-mark law).
  it("executes exactly ONE post and NEVER marks the session (the executor's law — the hook's header scan marks the reply, marking here would suppress the very refresh the user asked for)", async () => {
    const runtimeDir = await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-reload2-"));
    const { ctx, commands } = fakeSetupCtx({ location: { project: { canonical: runtimeDir } } });
    await mod.default.setup(ctx);
    const spec = commands["reload-board-context"];
    const posted: Array<{ envelope: any; arg: any }> = [];
    (ctx as any).__posted = posted;
    await spec.execute({ sessionID: "ses_b9", messageID: "msg_b9" }, {});
    assert.equal(posted.length, 1, "one post for one refresh invocation");
    const text = (posted[0].arg as any).text;
    assert.equal(typeof text, "string");
    assert.ok(text === EXPECTED_BLOCK || text.length < 200, "the post is either the fresh block (the live-host shape) or one short failure line (the offline ctx shape) — never anything else");
    const onceDir = path.join(runtimeDir, ".pipeline", "once");
    const marks = await fs.readdir(onceDir).catch(() => [] as string[]);
    assert.deepEqual(marks, [], "the executor NEVER marks — no once-mark file may exist after the refresh (a marked session would suppress the block the post just delivered)");
    await fs.rm(runtimeDir, { recursive: true, force: true });
  });
  it("a refresh whose fetch fails still posts (one short line) and never throws", async () => {
    const runtimeDir = await fs.mkdtemp(path.join(os.tmpdir(), "card-runner-reload3-"));
    const { ctx, commands } = fakeSetupCtx({ location: { project: { canonical: runtimeDir } } });
    await mod.default.setup(ctx);
    const spec = commands["reload-board-context"];
    const posted: Array<{ envelope: any; arg: any }> = [];
    (ctx as any).__posted = posted;
    await assert.doesNotReject(spec.execute({ sessionID: "ses_b9f", messageID: "msg_b9f" }, {}), "the command must never throw (a throwing command surfaces as a host error, not a posted line)");
    assert.equal(posted.length, 1, "one failure post");
    const text = (posted[0].arg as any).text;
    assert.ok(text !== EXPECTED_BLOCK && typeof text === "string" && text.length < 200, "with no mcp surface the offline ctx takes the failure path — one short line, not a block");
    await fs.rm(runtimeDir, { recursive: true, force: true });
  });
});

// --- b10: zero ctx.storage in the injection path (grep arm, whole file) --
describe("b10: zero ctx.storage references in the plugin (the M1 law — C03 t9 extended to the whole file)", () => {
  it("the source never references ctx.storage (the once-mark + config ride the filesystem at the canonical root)", () => {
    const src = readFileSync(".opencode/plugin/card-runner/index.ts", "utf8");
    assert.ok(!src.includes("ctx.storage"), "ctx.storage must never appear anywhere in the plugin — the C03 law extended across the C04 hook leg");
  });
});

// --- b11: the board-context absence — no live-surface references ---------
describe("b11: board-context is DELETED — no live-surface references outside the recorded allow-list (C04 AC6)", () => {
  it("grep -rn 'board-context' over tests/ scripts/ .opencode/ returns only the allow-list (designed red at HEAD: the plugin + its suite + the pre-repoint references still exist)", () => {
    const out = execFileSync("grep", ["-rn", "board-context", "tests/", "scripts/", ".opencode/", "--include=*" ], { encoding: "utf8", stdio: ["ignore", "pipe", "pipe"] });
    // the allow-list: this file (the succession record names its predecessors)
    // and the re-pinned suite that keeps its filename (content re-targeted to
    // card-runner by C04; the label is the suite's name, not a live surface).
    const ALLOW = ["tests/opencode/card-runner-block.test.ts", "tests/wekan-mcp/board-context.sh"];
    const offending = out
      .split("\n")
      .filter((l) => l.trim())
      .map((l) => l.split(":")[0])
      .filter((p) => !ALLOW.includes(p))
      .filter((p, i, arr) => arr.indexOf(p) === i);
    assert.deepEqual(offending, [], `live-surface references to the deleted board-context plugin remain: ${offending.join(", ")} — C04 deletes the plugin in the SAME commit as the hook registration (two live prompt hooks would double-inject between commits); the allow-list is the succession record + the re-pinned suite label`);
  });
});
