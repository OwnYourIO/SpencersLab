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
//   BOARD_COORD_AGENTS: string[] = the post-C10 triple (agent-board-coord-
//     local, -pr, agent-card-reconcile; C04 shipped coord-trio + dispatcher,
//     C06 added the reconciler, C17 Q-B = RETIRE dropped agent-board-dispatch,
//     cf-197 C10 Q-A = RETIRE dropped the agent-board-coord alias — a retired
//     name in a live injection filter keys on an unloadable agent).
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
//
// ── 85-arm succession ledger (C04 AC1: visible here + in the review notes) ──
// Retired with their legs: tests/opencode/board-context.test.ts (53 arms) +
// tests/opencode/card-details.test.ts (32 arms). Every arm is accounted for by
// name: MIGRATED (the value rides a named arm in this file — b1–b11 pre-
// written, M1–M9 added as the migrated remainder) or MECHANISM-RETIRED (the
// mechanism dies with the leg; the ruling is stated). Tally: 85 = 53
// MIGRATED + 32 MECHANISM-RETIRED. The registered count drops by exactly 85;
// the M-arm additions are the succession growth.
//
// board-context.test.ts — 53 arms (50 MIGRATED, 3 MECHANISM-RETIRED)
//   S1 formatBlock (8): fence byte-parity → b6a1 | purity (the stamp comes
//     from the input, never a clock read) → M1a1 (carries the card-details
//     N15a2/a3 value) | the unchanged canonical header anchor → b6a1 + b4 |
//     the strict-YAML single-document body → b6a2 | card_number stays a YAML
//     string in both derive states → M1a2 | boardKey prefix derivation →
//     b6a3 | the no-key pinned degrade form → b6a4 + b5a6 | the schema-owner
//     (wekan-mcp skill) fence-token cross-check → M1a3
//   S2 resolve (10): six-leg order + lean preload → b5a1 | name/title mapping
//     + In Process scope → M2a1 | per-list join (empty-list render, archived
//     skip, ascending sort, unknown label raw) → M2a2 | prefixed card_numbers
//     from the get_board key, no extra leg → b6a3 + b5a1 | the no-key degrade
//     → b5a6 | missing-swimlane loud reject → b5a4 | no-grouping cards:[] +
//     one line → b5a5 | the one board_id-only retry → b5a2 | mid-sequence
//     failure propagation → b5a3 + b8a2
//   S3 agent filter (3): the exact four ids → b1a3 | whole-value roster →
//     b1a4 | the claim-time card-details path keyed on the claim tool →
//     MECHANISM-RETIRED (the claim-time leg dies with the file — the interim
//     law is the coord calling get_card_details itself once; C05 lands the
//     CARD.yaml dump contract)
//   S4 once-guard (6): the cross-instance mark → b2 | the per-session guard →
//     M3a1 | fresh messageIDs → b2 (the follow-up rides a new messageID) |
//     non-coord skip without consuming the slot → M3a2 + b8a5 | the absent-
//     storage in-memory fallback → MECHANISM-RETIRED (NO in-memory fallback —
//     a missing once surface degrades with one line and does not inject; the
//     mark is the ONLY suppression state, the M1 law) | the 6 h TTL stale-
//     mark arm → MECHANISM-RETIRED (the NO-TTL ruling: a mark of any age
//     still suppresses; stale marks die by sweep, not by age — C14's state
//     source)
//   S5 idempotence (1): the header-carrying prompt untouched + marked → b4
//   S6 never-throw (6): rejecting resolve consumes the mark → b3 + b8a2 |
//     rejecting session lookup (tolerant dual-read) → b8a1 | event.agent
//     preferred over the session lookup → M4a1 | the garbage/empty block
//     never injects → M4a2 | the hang settles within the budget → b7a2 | the
//     bounded 8 s budget constant → b7a1
//   S7 URL discovery (4): all → M5 (re-targeted at card-runner's resolveMcpUrl
//     — the raw-MCP JSON-RPC transport migrates with the discovery)
//   S8 result unwrap (3): all → M6 (unwrapToolResult / parseSseData re-
//     targeted at card-runner)
//   S9 setup wiring (6): shipped shape + exactly one prompt hook → b1a1 | the
//     DEFAULT_ENABLED gate → M7a1 (inverted per C04 Notes: the live-fire
//     proof citations migrate into the card-runner header) | enabled:false →
//     M7a2 | no-opts default → M7a3 (inverted: the in-memory-fallback-era arm
//     becomes the no-once degrade arm) | the /reload-board-context command →
//     M7a4 + b1a1 | the missing-command degrade line → b1a2
//   C03 /reload (2): the success reply + the reply's header-scan mark →
//     b9a1 + b4 | the failure one-line reply, never marks → b9a2
//   S10 scope guards (3): the cards: projection presence → M8a1 | the six
//     legs + the list_cards_in_list ban → M8a2 | the ON-constant live-fire
//     runbook citation → M8a3
//   cf-96 C09 zone (1): the localIso stamp shapes in both geometries → M9
//     (the import re-homed to card-runner at C03; the arm re-targets its
//     seam)
//
// card-details.test.ts — 32 arms (3 MIGRATED, 29 MECHANISM-RETIRED)
//   seam presence (2): the tool name/budget/formatter/claim-handler exports →
//     MECHANISM-RETIRED (the claim-time tool hook dies; its 12 s budget
//     constant dies with the leg — the 8 s admission ruling rides b7a1) |
//     budget independence from the prompt-hook budget (AC4) →
//     MECHANISM-RETIRED (card-runner carries one admission budget, pinned by
//     b7a1)
//   predicate matrix (10): the three coord-agent fires, the five refusal
//     shapes, the non-board-coord no-fire, the no-double-fire →
//     MECHANISM-RETIRED (the claim-time tool hook dies with the leg; the
//     filter value rides b1a3/b8a5, the once-semantics value rides b2/b3)
//   degrade law (3): card-read throw / tool absent / budget overrun →
//     MECHANISM-RETIRED (the leg dies; the never-throw law rides b8)
//   block format one home (6): the formatter-append, the doc parity, and the
//     four doc-tamper responsiveness arms → MECHANISM-RETIRED as the
//     card-details doc parity (formatCardBlock-into-tool-answer dies with the
//     leg); the value is succeeded by C05's CARD.yaml schema pins (the
//     wekan-mcp skill's Card-details-block-schema section gains the producer-
//     retired note in the same commit)
//   collection stamp N15 (3): the footer stamp shape → MECHANISM-RETIRED
//     (the card-details footer dies with the leg; the stamp shape rides M9 +
//     the cf96-tz suite) | the per-payload byte-stability → M1a1 | the
//     fresh-read fresh stamp → M1a1
//   claim-time block (7): the execute.after registration plus the six answer-
//     shape amendments plus the refused-claim unchanged → MECHANISM-RETIRED
//     (the formatCardBlock-into-tool-answer + amendAnswer field-shape
//     tolerance die with the leg)
//   prompt-hook path (1): one prompt hook + the 8 s constant → b1a1 + b7a1

import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync, mkdtempSync, existsSync } from "node:fs";
import * as fs from "node:fs/promises";
import * as os from "node:os";
import * as path from "node:path";
import { execFileSync } from "node:child_process";

import * as plugin from "../../.opencode/plugin/card-runner/index.ts";

// cf-140 C21 re-scope (2026-11-26, pre-move): the plugin is being split
// into a module set under .opencode/plugin/card-runner/ (the C21 probe
// proved plugin discovery is dir-index-only — a nested .ts is never a
// plugin entry, so the split is safe). The claims below are about the
// plugin as a whole, so the read is the concatenation of every .ts in
// the directory (sorted, newline-joined). Pre-move the set is {index.ts}
// — byte-identical to the old single-file read; post-move it covers every
// leg module without a re-pin. Only the read's scope changed; every
// assertion is verbatim (change SCOPE, never the CLAIM).
function pluginSource(): string {
  const dir = ".opencode/plugin/card-runner";
  return readdirSync(dir)
    .filter((f: string) => f.endsWith(".ts"))
    .sort()
    .map((f: string) => readFileSync(path.join(dir, f), "utf8"))
    .join("\n");
}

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
// cannot take setup down. The command surface answers BOTH host shapes (the
// contract's ctx.command.transform spec and a plain register): whichever the
// plugin uses, the spec lands in one shared map so the b1/b9/M7 arms pin
// "exactly one spec named reload-board-context" on either implementation.
function fakeSetupCtx(extra: Record<string, any> = {}) {
  const hooks: Array<[string, any]> = [];
  const commands: Record<string, any> = {};
  const specs: any[] = [];
  // Location fixture (C15 AC11, registry F-2 shape): without a location the
  // plugin's root resolution falls back to process.cwd(), whose .git file
  // (a worktree) resolves to the MAIN checkout, and every .pipeline/ write
  // this suite drives lands in the main checkout's live .pipeline/
  // (verified by per-arm state diff, never local observation). Call sites
  // that pass their own location via extra keep precedence (the spread
  // order is the override law) and mint no fixture dir.
  const runtimeDir = extra.location ? null : mkdtempSync(path.join(os.tmpdir(), "card-runner-block-"));
  const ctx: Record<string, any> = {
    ...(runtimeDir
      ? { location: { directory: runtimeDir, project: { canonical: runtimeDir } } }
      : {}),
    ...extra,
    session: {
      hook: (name: string, fn: any) => { hooks.push([name, fn]); },
      prompt: async (envelope: any, arg: any) => { (ctx.__posted ??= []).push({ envelope, arg }); },
    },
    command: {
      register: (name: string, spec: any) => { commands[name] = spec; specs.push(spec); },
      transform: async (fn: (c: any) => void) => { await fn({ add: (s: any) => { commands[s.name] = s; specs.push(s); } }); },
    },
    log: (m: string) => { (ctx.__logs ??= []).push(String(m)); },
  };
  return { ctx, hooks, commands, specs };
}

// --- b1: one prompt hook, exact-name agent filter, C17 four-name roster -----
describe("b1: setup registers exactly one prompt hook; the agent filter is exact-name (C04 AC1)", () => {
  it("registers exactly ONE ctx.session.hook('prompt') and the reload command (when the host provides it)", async () => {
    const { ctx, hooks, commands } = fakeSetupCtx();
    await mod.default.setup(ctx);
    assert.equal(hooks.filter(([n]) => n === "prompt").length, 1, "exactly ONE prompt hook — a second live prompt hook double-injects (the board-context deletion lands in the same commit on purpose)");
    // PART-B RE-PIN: the compaction registration joined the roster (the
    // lease retired in the same commit), so the old exact-array pin is
    // stale BY DESIGN. Its law — no surprise hook types — migrates to a
    // closed SET plus per-name counts: a second "prompt" OR a second
    // "compaction" registration reddens here (both planted-duplicate cases
    // proven in the part-B mirror; array membership could not catch a
    // duplicate, which is why this counts).
    assert.equal(hooks.filter(([n]) => n === "compaction").length, 1, "exactly ONE compaction hook registered — the single-owner rule at the registration level (h5 owns the file level)");
    assert.deepEqual([...new Set(hooks.map(([n]) => n))].sort(), ["compaction", "prompt"], "no hook type beyond the two owners (the card-details tool hook stays RETIRED, not migrated — C04's law survives the roster growth)");
    assert.ok(commands["reload-board-context"], "the /reload-board-context command is registered when the host provides ctx.command");
  });
  it("a host without ctx.command degrades with one line and still registers the one prompt hook", async () => {
    const { ctx, hooks } = fakeSetupCtx({ command: undefined });
    delete (ctx as any).command;
    await mod.default.setup(ctx);
    assert.equal(hooks.filter(([n]) => n === "prompt").length, 1);
    assert.ok(((ctx as any).__logs ?? []).length >= 1, "the missing command surface degrades with a line");
  });
  it("isBoardCoordAgent accepts exactly the AD-386 C04 + AD-379 C04 roster and nothing else — the retired names REJECT (no prefix, no glob)", () => {
    const is = seam("isBoardCoordAgent");
    for (const agent of ["agent-board-coord", "agent-variant-coord", "agent-dep-coord", "agent-card-reconcile"]) {
      assert.equal(is(agent), true, `${agent} must pass the filter (the roster: the two coord survivors + dep-coord per Q11 + the reconciler)`);
    }
    for (const agent of ["agent-board-coord-extended", "agent-coord", "agent-board", "agent-board-dispatch", "agent-coord-local", "agent-coord-pr", "agent-board-coord-local", "agent-board-coord-pr", "agent-local-coord", "code", "build", "", undefined, null]) {
      assert.equal(is(agent as any), false, `${String(agent)} must not pass the filter (EXACT name — a prefix match would admit the -extended class; a retired coord name passing again would re-inject board blocks for an agent whose source is deleted)`);
    }
  });
  it("the roster is whole values — no globs, no prefixes", () => {
    const roster = (mod.BOARD_COORD_AGENTS ?? mod.default?.BOARD_COORD_AGENTS) as string[];
    assert.ok(Array.isArray(roster), "BOARD_COORD_AGENTS must be exported");
    assert.deepEqual([...roster].sort(), ["agent-board-coord", "agent-card-reconcile", "agent-dep-coord", "agent-variant-coord"]);
    for (const entry of roster) assert.ok(!entry.includes("*"), `roster entry ${entry} is a glob, not a whole value`);
  });
  it("the retired card-details leg is ABSENT from the source (no claim-time tool hook, no amendAnswer)", () => {
    const src = pluginSource();
    assert.ok(!/CLAIM_TOOLS|amendAnswer|execute\.after/.test(src), "the claim-time card-details hook family (CLAIM_TOOLS / execute.after / amendAnswer) must be RETIRED, not migrated — the interim law is the coord calling get_card_details itself once");
  });
});

// --- b2: cross-INSTANCE behavior for board-coord agents — RE-SPLIT by the ----
// 2026-12-20 owner ruling (scoped fix over AD-381 C06): the every-message
// block is for agent-card-reconcile ONLY; the rest of the roster is
// first-prompt-only again, so the once-mark's suppression leg revives and
// the arm's two-instance shape returns: a fresh handler instance (the other
// server process) must NOT re-inject — the filesystem mark is the shared
// suppression state. The every-message arm for the reconciler rides the
// ad381 block; the mark's other duties (header-scan belt b4,
// write-before-fetch b3, reload path) stay pinned by their own arms.
describe("b2: a FRESH handler instance does NOT re-inject for first-prompt-only board-coord agents (2026-12-20 re-split of the cross-instance arm)", () => {
  it("the two-process shape suppresses the second instance's prompt (once-mark suppression law, cross-instance)", async () => {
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
    assert.equal(second.prompt.text, "run the hourly board gate",
      "a follow-up served by a FRESH instance (the other server process) is SUPPRESSED — first-prompt-only class: the once-mark's suppression leg is the injection gate (owner ruling 2026-12-20; the every-message law is the reconciler's alone)");
    assert.equal(b.calls.resolve.length, 0, "the suppressed follow-up pays no fetch budget");
    await o.cleanup();
  });
});

// --- ad381: the expanded block + the 2026-12-20 per-agent injection split ---
// The FULL expanded board context rides EVERY prompt for the every-message
// class (agent-card-reconcile ONLY, owner ruling 2026-12-20 — AD-381 C06's
// scope narrowed from the whole roster); every other in-scope agent is
// FIRST-PROMPT-ONLY via the once-mark's suppression leg (b2 pins the
// cross-instance shape). sessions:/prs: compact sections inside the
// trimming law (one line per item, per-section caps with a single
// `+N more` overflow line, whole-block byte budget, per-section degrade —
// a failed leg renders one `unavailable` line, never a raise, never a
// blocking or empty prompt) are unchanged for both classes.
describe("ad381: reconciler every-message, board-coord first-prompt-only, degrade-to-last-good, the trimming law (C06 AC2/AC3 + 2026-12-20 split)", () => {
  it("a second prompt in the SAME agent-card-reconcile session also injects (the every-message law is the reconciler's alone)", async () => {
    const o = await makeOnceEnv();
    const { deps, calls } = fakeHandlerDeps({ agent: "agent-card-reconcile", once: o.once });
    const h = seam("createPromptHandler")(deps, { enabled: true });
    const first = coordEvent("ses_ad1", "msg_1");
    assert.equal(await runHandler(h, first), null);
    assert.ok(first.prompt.text.endsWith(`\n\n${EXPECTED_BLOCK}`), "first prompt injects");
    const second = coordEvent("ses_ad1", "msg_2");
    assert.equal(await runHandler(h, second), null);
    assert.ok(second.prompt.text.endsWith(`\n\n${EXPECTED_BLOCK}`),
      "the follow-up ALSO injects — the reconciler is the every-message class (owner ruling 2026-12-20 narrowing AD-381 C06's scope)");
    assert.ok(calls.resolve.length >= 2, "every-message means per-prompt fetch (the 8 s budget races each leg; a hung leg never blocks admission)");
    await o.cleanup();
  });

  it("a second prompt in the SAME agent-board-coord session does NOT inject (first-prompt-only, gated by the once-mark suppression leg)", async () => {
    const o = await makeOnceEnv();
    const { deps, calls } = fakeHandlerDeps({ agent: "agent-board-coord", once: o.once });
    const h = seam("createPromptHandler")(deps, { enabled: true });
    const first = coordEvent("ses_ad1f", "msg_1");
    assert.equal(await runHandler(h, first), null);
    assert.ok(first.prompt.text.endsWith(`\n\n${EXPECTED_BLOCK}`), "first prompt injects");
    const second = coordEvent("ses_ad1f", "msg_2");
    assert.equal(await runHandler(h, second), null);
    assert.equal(second.prompt.text, "run the hourly board gate",
      "the follow-up is SUPPRESSED — the mark's suppression leg is the injection gate for the first-prompt-only class (owner ruling 2026-12-20)");
    assert.equal(calls.resolve.length, 1, "the suppressed follow-up pays no fetch budget");
    await o.cleanup();
  });

  it("a failed fetch on a later every-message prompt injects the LAST-GOOD block, never an empty or blocking prompt (degrade-to-last-good)", async () => {
    const o = await makeOnceEnv();
    let n = 0;
    const deps: Record<string, any> = {
      getAgent: async () => "agent-card-reconcile",
      resolve: async () => {
        n++;
        if (n > 1) throw new Error("board fetch failed");
        return EXPECTED_BLOCK;
      },
      log: () => {},
      once: o.once,
    };
    const h = seam("createPromptHandler")(deps, { enabled: true });
    const first = coordEvent("ses_ad2", "msg_1");
    assert.equal(await runHandler(h, first), null);
    const second = coordEvent("ses_ad2", "msg_2");
    assert.equal(await runHandler(h, second), null, "a failed fetch never throws the prompt (a throwing hook blocks admission)");
    assert.ok(second.prompt.text.endsWith(`\n\n${EXPECTED_BLOCK}`),
      "the second prompt carries the last successfully-fetched block — degrade-to-last-good, never empty");
    await o.cleanup();
  });

  it("the trimming law's literals ride the source (per-section cap overflow + per-section degrade)", () => {
    const src = pluginSource();
    assert.ok(/\+\d* ?more|\+N more|\$\{[^}]*\} more/.test(src),
      "the `+N more` overflow line literal is absent from the plugin source (the trimming law's cap-overflow shape)");
    assert.ok(src.includes("unavailable"),
      "the per-section degrade renders an `unavailable` line — the literal is absent (C06 AC3: a failed leg renders one `unavailable` line, never a raise)");
  });

  it("the whole block stays within its byte budget (the BLOCK's own bound — starting bound: no more than 2x today's block; the ~1.2 KB/~3.0 KB SPAWN bounds are boards SKILL.md:250's, cite-only, never blended)", async () => {
    const o = await makeOnceEnv();
    const { deps } = fakeHandlerDeps({ agent: "agent-board-coord", once: o.once });
    const h = seam("createPromptHandler")(deps, { enabled: true });
    const ev = coordEvent("ses_ad3", "msg_1");
    assert.equal(await runHandler(h, ev), null);
    const appended = ev.prompt.text.slice("run the hourly board gate".length);
    const budget = EXPECTED_BLOCK.length * 2;
    assert.ok(appended.length <= budget,
      `the injected block is ${appended.length} bytes, over the 2x-today budget (${budget}) — the trimming law's caps + overflow must hold the block inside its bound`);
    await o.cleanup();
  });

  it("isBoardCoordAgent covers the post-ruling roster (agent-card-reconcile + agent-dep-coord per Q11; the AD-386 survivors; the topology ruling subsumed agent-local-coord; no zombie old name)", () => {
    const roster = (mod.BOARD_COORD_AGENTS ?? mod.default?.BOARD_COORD_AGENTS) as string[];
    assert.deepEqual([...roster].sort(),
      ["agent-board-coord", "agent-card-reconcile", "agent-dep-coord", "agent-variant-coord"],
      "BOARD_COORD_AGENTS is the post-ruling four-name set (Q11 adds agent-dep-coord; the AD-386 C04 survivors; the 2026-12-20 ruling subsumed agent-local-coord)");
    const is = seam("isBoardCoordAgent");
    assert.equal(is("agent-board-coord-local"), false,
      "the retired name is rejected — a zombie entry in a live injection filter is the stale-present-tense class");
  });

  it("the on-demand reference doc exists and the block carries summary rows only (the deepest shapes live in the doc, never the block)", async () => {
    assert.ok(existsSync("skills/wekan-mcp/references/reconcile-context.md"),
      "skills/wekan-mcp/references/reconcile-context.md is missing — the on-demand reference doc (C06 task 3) has not landed");
    const o = await makeOnceEnv();
    const { deps } = fakeHandlerDeps({ agent: "agent-board-coord", once: o.once });
    const h = seam("createPromptHandler")(deps, { enabled: true });
    const ev = coordEvent("ses_ad4", "msg_1");
    assert.equal(await runHandler(h, ev), null);
    assert.ok(!/notifications\/initialized|jsonrpc/.test(ev.prompt.text),
      "the block carries the compact summary rows — the full opencode session-call shapes live ONLY in the reference doc (C06 AC3)");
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
  it("mark written, no second injection, when the first prompt already carries the block (the reconciler's handed-off launch brief shape)", async () => {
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
    assert.equal(follow.prompt.text, "run the hourly board gate",
      "the follow-up AFTER a marked brief-carried spawn is SUPPRESSED — the header scan's mark-without-inject belt wrote the mark, and the first-prompt-only class gates injection on it (owner ruling 2026-12-20; the every-message reconciler class would still inject here)");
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
    assert.deepEqual(calls[5].args, { board_id: "TNQJ2BrXenZovngTS", with_checklists: false }, "the first attempt still asked lean");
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
    const o = await makeOnceEnv();
    const { deps, calls } = fakeHandlerDeps({ agent: "agent-board-coord", resolveHangs: true, fetchTimeoutMs: 30, once: o.once });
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
    await o.cleanup();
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
    const src = pluginSource();
    assert.ok(!src.includes("ctx.storage"), "ctx.storage must never appear anywhere in the plugin — the C03 law extended across the C04 hook leg");
  });
});

// --- b11: board-context absence - the AC6-corrected scope, FILE/COUNT/CLASS pin ---
// PIN CHOICE (2026-11-24 close-out direction, recorded here because it is the
// arm's contract): the arm's purpose is "no NEW live-surface reference
// appears", so the pin is class membership + count + file identity - NOT the
// line texts. The close-out lane reworded three of pipeline-locks' five
// provenance lines (present-tense -> past-tense, provenance re-pointed at
// card-runner) without changing the allow-list shape; a byte-pinned prose
// list reddens on any future wording fix (the arm-too-tight failure family,
// the mirror of the pin-defect class this ticket keeps hitting). What the
// triple pins: which files may carry the substring (class (a) file identity),
// that the class-(c) file carries EXACTLY five lines and every one is a
// comment, and that every other line classifies into a surviving-surface
// class - anything that classifies into no class is a live-surface reference
// to the deleted plugin and reddens. A new file carrying the substring, a
// sixth class-(c) line, or a non-comment class-(c) line all redden.
describe("b11: board-context is DELETED - no live surface treats it as existent (AC6 corrected scope, 2026-11-24 revision; file/count/class pin)", () => {
  it("grep -rn 'board-context' over tests/ scripts/ .opencode/ skills/ .rulesync/ classifies every hit into a recorded allow-list class (part-B closure: the class-(c) freeze expired with its file — the path must be ABSENT and its hits offend; the two former offenders were re-pointed in the repair round)", () => {
    const out = execFileSync("grep", ["-rn", "board-context", "tests/", "scripts/", ".opencode/", "skills/", ".rulesync/", "--include=*"], { encoding: "utf8", stdio: ["ignore", "pipe", "pipe"] });
    // Class (a) SUCCESSION RECORDS (file identity): this file's ledger names
    // its predecessors; the re-pinned suite keeps its filename by ruling (the
    // label is the suite's name, not a live surface).
    const SUCCESSION = ["tests/opencode/card-runner-block.test.ts", "tests/wekan-mcp/board-context.sh"];
    // Class (b) SURVIVING COMMAND NAMES: /reload-board-context is named in
    // AC6 (migrated into card-runner by this chunk's own design; the plain
    // literal spelling is required - a split-string disguise greps away, so
    // any non-command occurrence in the plugin still reddens); the
    // /wekan-board-context collector command is a surviving surface in the
    // same sense (AC6's stated rationale - "a surviving command whose name
    // happens to contain the substring is NOT a live surface referencing a
    // deleted plugin" - is name-agnostic).
    const COMMANDS = ["reload-board-context", "wekan-board-context"];
    // Class (b') THE SURVIVING SUITE FILENAME: board-context.sh (the
    // re-pinned suite, filename kept by ruling). Documentation must name the
    // suite BY its filename to be allowed - the bare possessive short form
    // stays ambiguous with the plugin and reddens until it says .sh.
    const SUITE = "board-context.sh";
    // Class (d) SURVIVING-SURFACE COMPOUND SHORTHAND: the two documentation
    // compounds that name the surviving artifact and its collection work.
    // Stripped as EXACT compounds - the plugin is never "collection" or
    // "block" (the block is the Board-context data block the wekan-mcp
    // schema defines), so a bare or backticked name, or a name followed by
    // "plugin", still reddens.
    const COMPOUNDS = ["board-context collection", "board-context block"];
    // Class (c) — CLOSED BY ITS OWN END CONDITION (part B, 2026-11-29): the
    // freeze read "exactly five provenance lines until C15 retires the
    // file"; part B retired the file. Post-retirement shape: the directory
    // must NOT EXIST, and the scan no longer class-exempts the path — any
    // hit under it (comment or live code) is a reference to a surface that
    // should be gone, and offending. This stays a falsifiable law, not a
    // tautology about a missing file: the part-B mirror recreates the path
    // with provenance comments AND a live line, and the arm reddens.
    // Class (e) — ANCHOR SLUGS AND PATH ENUMERATIONS (D79 re-pin, 2026-12-10;
    // b11 was green at the ticket base and reddened mid-ticket for two hits
    // that are not consumers): C04's documentation anchor
    // (#board-context-block-consumer-side, a heading slug in a markdown link)
    // and the cf194 harness comment brace-listing sibling suite filenames
    // (wekan-mcp/{board-context, create-card-position, slug-stack}). Neither
    // claims the deleted plugin exists — one is a slug, one is a path
    // fragment in a brace expansion — so neither is the live-surface class
    // this arm bars. Stripping is syntax-scoped, not substring-widened: a
    // bare or backticked name, a name followed by "plugin", or a path
    // segment followed by a slash (an import of a resurrected plugin) all
    // still redden — proven by the planted-offender runs recorded in the
    // C06-round-2 hand-back.
    const ANCHOR = /#[A-Za-z0-9_-]*board-context[A-Za-z0-9_-]*/g;
    // Brace/slash-opened, comma/close-ended only: "{board-context," and
    // "/board-context}" enumerate suite names; "/board-context/" is a path
    // segment (an import) and deliberately does NOT match.
    const BRACE_PATH = /[{/]board-context[,}]/g;
    const PLUG_PATH = ".opencode/plugin/pipeline-locks";
    assert.ok(!existsSync(PLUG_PATH), `the retired lease plugin directory must be ABSENT after part B — found ${PLUG_PATH} back on disk (a resurrected file is exactly the live surface class (c) used to freeze)`);
    const offending: string[] = [];
    for (const line of out.split("\n").filter((l) => l.trim())) {
      const parts = line.split(":");
      const path = parts[0];
      const text = parts.slice(2).join(":").trim(); // grep -rn output: path:line:text
      if (SUCCESSION.includes(path)) continue;
      if (path.startsWith(PLUG_PATH)) {
        offending.push(`${path}: ${text}`); // no class anymore: the path itself is the violation
        continue;
      }
      // AD-376 repair-wave fold (review-directed): an attribution comment —
      // a comment line citing the board-context suite as the pin's home —
      // is not a live-surface reference (the same class as the surviving
      // command names). The batch's own dated attribution comments join the
      // allow-list here; a CODE hit still offends.
      // A comment line citing board-context is attribution, never a live
      // reference (comments do not execute); the batch's dated attribution
      // comments fold here wholesale. Non-comment hits still offend.
      if (/^\s*(#|\/\/)/.test(text) && /board-context/.test(text)) continue;
      let minus = text.replace(ANCHOR, "").replace(BRACE_PATH, "");
      for (const s of [...COMMANDS, SUITE, ...COMPOUNDS]) minus = minus.split(s).join("");
      if (!minus.includes("board-context")) continue;
      offending.push(`${path}: ${text}`);
    }
    assert.deepEqual(offending, [], `a live surface treats board-context as existent (doctrine attribution, producer citation, permission row, schema home, plugin behavior — or a resurrected pipeline-locks path): ${offending.join(" | ")} - AC6's intent is live surfaces; a surviving surface whose name happens to contain the substring (the two surviving commands, the re-pinned suite filename, the artifact compounds) is NOT such a reference`);
  });
});
// ── M1–M9: the migrated remainder (succession arms not covered by b1–b11) ──
// Each arm is a 1:1-or-better re-target of a named arm in the two retired
// suites (the ledger above names the mapping). The fixtures are this file's
// (EXPECTED_BLOCK/DEGRADED_BLOCK/FIELDS/LISTS_PROJECTION, the once-env, the
// handler deps) — the migrated arms ride the C04 seams, never the storage-era
// fakes the old suites used.

// --- M1: formatBlock migrations — purity, type stability, schema owner ------
describe("M1: formatBlock migrated arms — stamp-from-input purity, YAML type stability, schema owner (succession of S1 + the N15 value)", () => {
  it("is pure: the collected stamp comes from the input, never a clock read (carries the N15 per-payload byte-stability value)", () => {
    const changed = seam("formatBlock")({ ...FIELDS, collectedAt: "2026-11-01T00:00:00Z", serverId: "admin-global-wekan" });
    assert.ok(changed.startsWith("Board context (collected 2026-11-01T00:00:00Z, admin-global-wekan)"), changed.split("\n")[0]);
    assert.equal(changed.slice(changed.indexOf("\n")), EXPECTED_BLOCK.slice(EXPECTED_BLOCK.indexOf("\n")));
    // N15a2/a3 value: re-rendering the same payload is byte-stable; a fresh
    // input stamp renders a fresh header (above).
    const again = seam("formatBlock")({ ...FIELDS, collectedAt: "2026-11-01T00:00:00Z", serverId: "admin-global-wekan" });
    assert.equal(again, changed, "re-rendering the same payload must not re-stamp it — the per-payload stamp is the input's, never a clock read");
  });
  it("card_number stays a YAML STRING in both derive states — the quoting keeps the type stable across the degrade", () => {
    const check = (body: string, state: string) => {
      const doc = yamlBody(body);
      for (const entry of doc.lists) {
        for (const card of entry.cards ?? []) {
          assert.equal(typeof card.card_number, "string", `(${state}) card_number ${card.card_number} parsed as ${typeof card.card_number} — a bare scalar would be an int (the DECISIONS type-unstable rejection)`);
        }
      }
    };
    // the recorded fixtures pin the shapes; the formatter renderings pin the
    // plugin itself (a quote dropped on the degrade path must red here, not
    // only in the byte-parity arms).
    check(DEGRADED_BLOCK, "fixture degrade");
    check(EXPECTED_BLOCK, "fixture derived");
    check(seam("formatBlock")({ ...FIELDS }), "formatter derived");
    const { boardKey: _bk, ...noKey } = FIELDS;
    check(seam("formatBlock")(noKey as any), "formatter degrade");
  });
  it("cross-checks the schema owner (the wekan-mcp skill) carries the same fence tokens and the degrade note bytes", () => {
    const skill = readFileSync("skills/wekan-mcp/SKILL.md", "utf8");
    assert.ok(skill.includes("Board context (collected"), "SKILL.md lost the canonical schema header");
    for (const label of ["board_id", "swimlane_id", "custom_fields", "labels"]) {
      assert.ok(skill.includes(label), `SKILL.md schema no longer names the ${label} field`);
    }
    for (const label of ["card_number", "card_id"]) {
      assert.ok(skill.includes(label), `SKILL.md schema no longer names the ${label} per-card field`);
    }
    assert.ok(skill.includes(DEGRADED_NOTE), "SKILL.md no longer documents the pinned degrade note bytes (the probe/degrade law must be visible to consumers)");
    assert.ok(/board.{0,12}key/i.test(skill), "SKILL.md no longer names the board key as the card_number derivation source");
  });
});

// --- M2: resolveBoardContext migrations — mapping/scope, per-list join ------
describe("M2: resolveBoardContext migrated arms — name/title mapping + swimlane scope, per-list card join (succession of S2)", () => {
  const opts = { boardTitle: "AI-Dev", swimlaneTitle: "In Process", serverId: SERVER_ID, collectedAt: COLLECTED_AT };
  it("maps custom fields by name, lists by title, and keeps the scope to the In Process swimlane", async () => {
    const { callTool } = fakeCallTool();
    const block = await seam("resolveBoardContext")({ callTool, log: () => { /* ok */ } }, opts);
    assert.ok(!block.includes("FARMONLY000000001"), "a Farm-swimlane list leaked into the In Process block");
    assert.ok(!block.includes("CARD0000000000098"), "a Farm-swimlane card leaked into the In Process block");
    assert.ok(block.includes('"slug": RaNeqvh9YoT4bnkZ8'), "custom fields must key on the JSON.stringify-quoted name field");
    assert.ok(block.includes('- title: "Not Started"') && block.includes("id: XhDyShvuwhGWzWH2z"), "lists must map title (quoted) = name, id bare");
  });
  it("joins per-list cards from the preload grouping: empty-list render, archived skip, sort ascending, unknown label raw", async () => {
    const { callTool } = fakeCallTool();
    const block = await seam("resolveBoardContext")({ callTool, log: () => { /* ok */ } }, opts);
    const reworkAt = block.indexOf('- title: "Rework"');
    assert.ok(reworkAt >= 0, "Rework (absent from the export) must still render from the list_lists leg");
    assert.ok(block.slice(reworkAt, reworkAt + 60).includes("cards: []"), "the list the preload grouping does not carry renders cards: []");
    assert.ok(!block.includes("AD-99") && !block.includes("CARD0000000000099"), "the archived card must not render");
    assert.ok(block.indexOf('card_number: "AD-7"') < block.indexOf('card_number: "AD-123"'),
      "cards render sort-ascending — the fixture preload delivers them out of order, so only the plugin's own sort explains the pin");
    assert.ok(block.includes('labels: ["jXX4GM", "Research"]'), "an unknown label id emits the raw id beside the resolved names");
  });
});

// --- M3: once-mark migrations — per-session guard, skip-without-consume ----
describe("M3: once-mark migrated arms — per-session (not global) guard, non-coord skip without consuming the slot (succession of S4)", () => {
  it("keeps the guard per-session (not global): a different session still gets its block", async () => {
    const o = await makeOnceEnv();
    const { deps } = fakeHandlerDeps({ agent: "agent-board-coord", once: o.once });
    const handler = seam("createPromptHandler")(deps, { enabled: true });
    await handler(coordEvent("ses_ma", "msg_1"));
    const b = coordEvent("ses_mb", "msg_2");
    assert.equal(await runHandler(handler, b), null);
    assert.ok(b.prompt.text.includes(EXPECTED_BLOCK), "the guard must key the sessionID, not be global");
    assert.equal(typeof await o.once.read("ses_mb"), "number", "the second session consumed its own mark");
    await o.cleanup();
  });
  it("skips non-coord sessions without consuming their once-slot", async () => {
    const o = await makeOnceEnv();
    const { deps, calls } = fakeHandlerDeps({ agent: "agent-coord", once: o.once });
    const handler = seam("createPromptHandler")(deps, { enabled: true });
    const plain = coordEvent("ses_p", "msg_1");
    assert.equal(await runHandler(handler, plain), null);
    assert.equal(plain.prompt.text, "run the hourly board gate");
    assert.equal(calls.resolve.length, 0, "a non-coord session must never be fetched for");
    assert.equal(await o.once.read("ses_p"), null, "a non-coord session must not consume the mark");
    await o.cleanup();
  });
});

// --- M4: handler migrations — dual-read, empty-resolve degrade --------------
describe("M4: handler migrated arms — event.agent dual-read, the empty-resolve degrade (succession of S6)", () => {
  it("prefers event.agent and only falls back to the session lookup", async () => {
    const o = await makeOnceEnv();
    const { deps, calls } = fakeHandlerDeps({ agent: "agent-coord", once: o.once });
    const handler = seam("createPromptHandler")(deps, { enabled: true });
    const ev = { sessionID: "ses_m4", messageID: "msg_1", agent: "agent-board-coord", prompt: { text: "hi" } };
    await handler(ev);
    assert.equal(calls.getAgent.length, 0, "the dual-read must not pay a lookup when the event carries the agent");
    assert.ok(ev.prompt.text.includes(EXPECTED_BLOCK), "the event-carried agent must admit the injection (without a once surface this arm would be vacuous — the injection pin needs the mark surface live)");
    await o.cleanup();
  });
  it("an empty resolve answer never injects (the prompt stays untouched, one degrade line)", async () => {
    const o = await makeOnceEnv();
    const { deps, calls } = fakeHandlerDeps({ agent: "agent-board-coord", resolveValue: "", once: o.once });
    const handler = seam("createPromptHandler")(deps, { enabled: true });
    const ev = coordEvent("ses_m4e", "msg_1");
    assert.equal(await runHandler(handler, ev), null);
    assert.equal(ev.prompt.text, "run the hourly board gate");
    assert.equal(calls.resolve.length, 1, "the empty-answer arm pays the fetch (the once surface is live) — the pin is on the empty answer, not on a missing surface");
    assert.equal(calls.log.length, 1);
    await o.cleanup();
  });
});

// --- M5: resolveMcpUrl migrations — discovery, config fallback, no creds ----
describe("M5: resolveMcpUrl migrated arms — named-server match, config fallback, no credentials (succession of S7; the raw-MCP JSON-RPC transport migrates with it)", () => {
  const BOARD_URL = "https://mcp.example.test/dev-boards/mcp";
  it("prefers a ctx.mcp.list hit for the dev-boards server", async () => {
    const url = await seam("resolveMcpUrl")({
      mcpList: async () => [{ name: "dev-playwright", url: "https://mcp.example.test/other/mcp" }, { name: "dev-boards", url: BOARD_URL }],
      readConfig: async () => null,
    });
    assert.equal(url, BOARD_URL);
  });
  it("falls back to parsing the project config, matching the named server only", async () => {
    const jsonc = `{
  "mcp": {
    "dev-playwright": { "type": "remote", "url": "https://mcp.example.test/playwright/mcp" },
    "dev-boards": { "type": "remote", "url": "${BOARD_URL}" }
  }
}`;
    const url = await seam("resolveMcpUrl")({
      mcpList: async () => [],
      readConfig: async () => jsonc,
    });
    assert.equal(url, BOARD_URL);
  });
  it("survives a throwing mcp.list via the config arm, and answers null with no source", async () => {
    const jsonc = `{ "mcp": { "dev-boards": { "url": "${BOARD_URL}" } } }`;
    const url = await seam("resolveMcpUrl")({ mcpList: async () => { throw new Error("catalog unavailable"); }, readConfig: async () => jsonc });
    assert.equal(url, BOARD_URL);
    const none = await seam("resolveMcpUrl")({ mcpList: async () => [], readConfig: async () => null });
    assert.equal(none, null, "no URL is the documented degrade, not an invented default");
  });
  it("carries no credentials and the plugin source hardcodes no ingress host (OIDC disabled — no token needed)", () => {
    // What the guard protects: BEHAVIOUR files must resolve their endpoints at
    // runtime — a behaviour module that learned a host by literal stops
    // degrading when the site moves, and credentials never live in the plugin
    // (wekan-mcp-ops.md: OIDC disabled on the wekan-mcp deployments). Narrowed
    // per AD-164 review m5: exactly one site, the board-origin config default
    // in core.ts (where the forge baseUrl default already lives), may carry the
    // WeKan URL literal — a config default is configuration, not behaviour.
    // Every other banned token binds every file, core.ts included.
    const dir = ".opencode/plugin/card-runner";
    const banned = ["mcp.dev.scifi.farm", "wekan.spencerslab.com", "WEKAN_TOKEN", "WEKAN_PASSWORD", "Authorization"];
    for (const f of readdirSync(dir).filter((n: string) => n.endsWith(".ts")).sort()) {
      const src = readFileSync(path.join(dir, f), "utf8");
      for (const token of banned) {
        if (f === "core.ts" && token === "wekan.spencerslab.com") continue;
        assert.ok(!src.includes(token), `${f} contains ${token} — discovery must resolve at runtime and credentials never live in the plugin; the single sanctioned site literal is the board-origin default in core.ts`);
      }
    }
  });
});

// --- M6: result-unwrap migrations — structuredContent vs text double-parse --
describe("M6: result-unwrap migrated arms — both SSE frame shapes, the double-parse, the isError throw (succession of S8)", () => {
  const PAYLOAD = { boards: [{ id: "TNQJ2BrXenZovngTS", title: "AI-Dev" }] };
  it("both SSE frame shapes answer", () => {
    const parse = seam("parseSseData");
    const sse = parse(`event: message\ndata: {"jsonrpc":"2.0","id":1,"result":{"ok":true}}\n`);
    assert.deepEqual(sse, { jsonrpc: "2.0", id: 1, result: { ok: true } });
    assert.deepEqual(parse(`{"jsonrpc":"2.0","id":2,"result":{"ok":"plain"}}`), { jsonrpc: "2.0", id: 2, result: { ok: "plain" } });
    assert.equal(parse("no json here"), null, "an unparseable frame degrades to null, never throws");
  });
  it("structuredContent and a JSON-encoded text part yield the same payload", () => {
    const unwrap = seam("unwrapToolResult");
    const structured = unwrap({ result: { content: [{ type: "text", text: "unrelated" }], structuredContent: { result: PAYLOAD } } });
    const doubleParsed = unwrap({ result: { content: [{ type: "text", text: JSON.stringify(PAYLOAD) }] } });
    assert.deepEqual(structured, PAYLOAD);
    assert.deepEqual(doubleParsed, PAYLOAD);
  });
  it("throws on an isError tool result carrying the tool's own text (the D14-measured pre-bump answer must reach the caller as a FAILURE, not a parseable payload)", () => {
    const unwrap = seam("unwrapToolResult");
    const toolText = "1 validation error for call[preload_board]\nwith_checklists\n  Unexpected keyword argument [unexpected_keyword_argument]";
    assert.throws(
      () => unwrap({ result: { content: [{ type: "text", text: toolText }], isError: true } }),
      (err: any) => String(err?.message ?? "").includes("1 validation error for call[preload_board]")
        && String(err?.message ?? "").includes("with_checklists"),
      "the throw message carries the tool's first text part",
    );
  });
});

// --- M7: setup-wiring migrations — the DEFAULT_ENABLED gate era (inverted) --
describe("M7: setup wiring migrated arms — DEFAULT_ENABLED gate, enabled:false, no-opts default, the command spec (succession of S9, inverted for C04)", () => {
  it("defaults follow DEFAULT_ENABLED — an explicit boolean gate; ON only ships with the live-fire proof recorded in the source", () => {
    const enabled = mod.DEFAULT_ENABLED ?? mod.default?.DEFAULT_ENABLED;
    assert.equal(typeof enabled, "boolean", "DEFAULT_ENABLED must be an explicit boolean gate");
    if (enabled === true) {
      const source = readFileSync(".opencode/plugin/card-runner/index.ts", "utf8");
      assert.match(source, /live-fire/i, "shipping the hook ON requires the live-fire proof recorded in the source (C04 Notes: the citation migrates into the card-runner header); no half-broken hook stays on");
    }
  });
  it("the enabled:false arm never touches the prompt and never fetches", async () => {
    const { deps, calls } = fakeHandlerDeps({ agent: "agent-board-coord" });
    const handler = seam("createPromptHandler")(deps, { enabled: false });
    const ev = coordEvent("ses_a", "msg_1");
    assert.equal(await runHandler(handler, ev), null);
    assert.equal(ev.prompt.text, "run the hourly board gate");
    assert.equal(calls.resolve.length, 0);
    assert.equal(calls.log.length, 0, "the OFF arm is the shipped degrade path — silent, not an error log per prompt");
  });
  it("with no opts the handler behaves exactly like the shipped default (C04 inversion: the in-memory-fallback era becomes the no-once degrade)", async () => {
    const { deps, calls } = fakeHandlerDeps({ agent: "agent-board-coord" });
    const handler = seam("createPromptHandler")(deps);
    const ev = coordEvent("ses_a", "msg_1");
    await handler(ev);
    const enabled = mod.DEFAULT_ENABLED ?? mod.default?.DEFAULT_ENABLED;
    if (enabled) {
      // No `once` injected: the mark is the ONLY suppression state (no
      // in-memory fallback — the M1 law), so the arm degrades with one line
      // and the block never injects.
      assert.equal(calls.log.length, 1, "the ON era without a once surface degrades with one line (the in-memory fallback is mechanism-retired)");
      assert.equal(ev.prompt.text, "run the hourly board gate", "a degraded prompt is untouched");
    } else {
      assert.equal(calls.resolve.length, 0, "the OFF era never fetches");
      assert.equal(calls.log.length, 0, "the OFF arm is silent");
    }
    assert.equal(ev.prompt.text.includes(EXPECTED_BLOCK), false, "without an injected once surface the block never injects — the mark is the ONLY suppression state");
  });
  it("registers the /reload-board-context command spec — exactly once, named, described — beside the two re-homed commands, with NO fourth (the C15 re-home grew the surface legitimately: pipeline-status + pipeline-tick; the arm's claim was always the reload SPEC's single registration through the host command surface, never sole ownership of it — but a fourth/unknown command still reddens here, and /pipeline-reap stays absent with it)", async () => {
    const { ctx, specs } = fakeSetupCtx();
    await mod.default.setup(ctx);
    const names = specs.map((s: any) => s.name).sort();
    assert.deepEqual(
      names,
      ["pipeline-status", "pipeline-tick", "reload-board-context"],
      `the command surface is the re-homed THREE exactly — a fourth command (or a revived /pipeline-reap) reddens here; the reap absence keeps its own negative-inventory arm in the commands suite too (h2) — this one is the BLOCK suite's succession pin, not a move (saw ${JSON.stringify(names)})`,
    );
    const reloads = specs.filter((s: any) => s.name === "reload-board-context");
    assert.equal(reloads.length, 1, "exactly ONE reload registration (the C04 shape law: direct register XOR transform — a host wiring both paths would double-register and the array would show it)");
    const spec = reloads[0];
    assert.ok(typeof spec.description === "string" && spec.description.length > 0, "the spec carries its description (the catalog text)");
  });
});

// --- M8: scope-guard migrations — cards projection, six legs, ON citation ---
describe("M8: scope guards migrated arms — the cards: projection, the six internalized legs, the ON-constant citation (succession of S10, re-targeted to the card-runner source/header)", () => {
  it("carries the cards: projection (the presence arm — the inversion of the old absence pin)", () => {
    const source = pluginSource();
    assert.ok((source.match(/cards:/g) ?? []).length >= 1,
      "the plugin source lost the cards: section marker — the per-list cards are the enabled surface (re-pinned deliberately, never weakened back to the absence shape)");
  });
  it("lists the six resolution legs it internalizes, preload_board included — and still bans list_cards_in_list", () => {
    const source = pluginSource();
    for (const leg of ["list_boards", "get_board", "list_swimlanes", "list_lists", "list_custom_fields", "preload_board"]) {
      assert.ok(source.includes(leg), `leg ${leg} vanished — the six-leg structure+cards prefetch is the enabled surface`);
    }
    assert.ok(!source.includes("list_cards_in_list"),
      "list_cards_in_list joined the prefetch — WeKan's by-list endpoint strips cardNumber/labelIds server-side; the cards come from preload_board's whole-board export (Option 1, the plan's MCP-tool evaluation)");
  });
  it("an ON constant only ships with the live-fire runbook citation beside it (era arm — the citation migrates into the card-runner header per C04 Notes)", () => {
    const enabled = mod.DEFAULT_ENABLED ?? mod.default?.DEFAULT_ENABLED;
    if (enabled !== true) return; // OFF era: nothing to certify yet
    const source = pluginSource();
    assert.match(source, /live-fire 2026-\d\d-\d\dT/,
      "the flip needs the runbook-shaped proof citation (C04 Notes: the live-fire proof citations migrate into the card-runner header) — no half-proven hook ships on");
    assert.match(source, /worktree probes/,
      "the citation must claim exactly what ran: worktree-instance evidence, not main-checkout proof (Notes for dev: do not claim location proof the run never had)");
  });
});

// --- M9: the cf-96 C09 zone — the stamp shapes in both geometries ----------
describe("cf-96 C09 zone coverage — the collection stamp header in both geometries (succession; the import re-homed to card-runner at C03, the seam re-targeted)", () => {
  it("stamps local-with-offset when $TZ resolves and UTC Z when it does not (cf-96 AC3)", () => {
    const STAMP_SHAPE = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}(?:Z|[+-]\d{2}:\d{2})$/;
    // The shape's own anchors must not survive embedding mid-pattern.
    const headerRe = new RegExp(`^Board context \\(collected ${STAMP_SHAPE.source.slice(1, -1)}, dev-boards\\)$`);
    const savedTZ = process.env.TZ;
    try {
      process.env.TZ = "America/Denver";
      assert.match(seam("formatBlock")({ ...FIELDS, collectedAt: seam("localIso")() }).split("\n")[0], headerRe,
        "the offset stamp keeps the header sentence true — an offset IS ISO-8601 (C09 T2)");
      delete process.env.TZ;
      assert.match(seam("formatBlock")({ ...FIELDS, collectedAt: seam("localIso")() }).split("\n")[0], headerRe,
        "$TZ unset: the Z-fallback stamp renders the same header shape");
    } finally {
      if (savedTZ === undefined) delete process.env.TZ; else process.env.TZ = savedTZ;
    }
  });
});
