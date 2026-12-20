# reconcile-context — the deepest call shapes behind the every-message board block

On-demand reference for the card-runner reconcile runtime (AD-381 C06, owner
ruling Q9). This doc is NEVER default-read: the every-message board block
carries the compact summary rows, and this doc carries the deepest shapes —
the full opencode session-call request/response shapes and the forgejo API
detail — loaded only when a role needs them. Sibling precedent:
`call-shapes.md` (the tool-level table).

## The every-message block

For board-coord-class agents the block rides EVERY prompt (the once-mark's
suppression leg died with Q9; the mark keeps its record duties — the
header-scan belt and write-before-fetch). One resolve seam serves both
consumers (the prompt hook and `/reload-board-context`):

1. the board-shape core — `resolveBoardContext`'s six legs
   (`list_boards` → `get_board` → `list_swimlanes` → `list_lists` →
   `list_custom_fields` → lean `preload_board`). Its schema's normative home
   is the "Board context block schema" section of `skills/wekan-mcp/SKILL.md`
   — cited, never restated here;
2. behind it, the two expanded sections — `sessions:` and `prs:` — rendered
   by `renderExpandedSections` in `block-fetch.ts` as summary rows only.

The trimming law is binding on the sections: one compact line per item,
fixed per-section caps (`SESSIONS_SECTION_CAP` / `PRS_SECTION_CAP`) with a
single `+N more` overflow line, per-section degrade — a failed fetch leg
renders one `unavailable` line, never a raise, never a blocking or empty
prompt. The caps are the whole-block byte-budget mechanism (the block test
pins the 2x-today bound); the hook's 8 s admission budget
(`FETCH_TIMEOUT_MS`) is the outer race, and a failed or over-budget fetch
degrades to the last successfully-fetched block (the handler's last-good
cache), never to an empty prompt.

## `sessions:` — the RUN REGISTRY rows

Source: the durable registry at `<canonical root>/.pipeline/runs/<cardId>.json`
(one row per card; `listRunRows` reads them). Row fields the row render
consumes: `cardId`, `cardNumber`, `slug`, `sessionID`, `location`, `setId`,
`status`, `registeredAt`, `lastSeenAt`. Rendered one line per row:
`- <cardId> <slug> <status> session=<sessionID>`.

The link shapes a role builds from a row (the boards skill's Always-link law
is the authority for links and nulls):

- card link: `/b/<board_id>/<board_slug>/<card_id>` — the canonical shape;
  the short `/cards/<number>` form is banned (it only ever resolved through
  the instance redirector);
- session link: the `Sessions` custom field's stack carries combined
  `[<slug>](<session link>)` values, newest LAST; the plugin row names the
  `sessionID` and the host resolves the link — the block never fabricates one.

## `prs:` — the forgejo branch→PR lookup

Source: `lookupForgePr` in `forge.ts` — `GET
<baseUrl>/api/v1/repos/<owner>/<repo>/pulls/<base>/<head>`, head = the branch
(the branch name IS the slug), base = the forge default branch (`main`).
Credential-free (the repo is public; no token header anywhere). Response
fields the render consumes:

- `number` → the `pr #<n>` token; absent → `no pr`;
- `merged_at` present → state `landed` (the "did it land?" truth on the
  canonical surface); `state: "open"` → `pending`; a 404 → `none`;
- `has_conflicts` / `mergeable` → the merge verdict: Forgejo computes
  mergeability LAZILY, so only an explicit `has_conflicts: false` +
  `mergeable: true` pair earns `clean`; every null/absent shape reads
  `unknown`, never a fabricated clean;
- `head.sha`, `merge_commit_sha`, `url` → the sha/link carriers (recorded on
  the observation, not rendered in the compact row).

Every failure shape answers `{state: "unknown", reason}` — the leg never
throws and never stalls.

CI verdict gap: the PR route carries NO commit-status field, and the leg
builds no other route (its negative space is law). The section says so
instead of fabricating one. The agent-tier carrier is the statuses route
`GET <baseUrl>/api/v1/repos/<owner>/<repo>/statuses/<sha>` through the
`readonly-forgejo` read tier — a role that needs the latest CI verdict reads
it there, per-branch at the head sha the `prs:` row names.

## opencode session-call shapes

The surfaces the reconcile runtime and its spawns drive (bare paths always —
a quoted, query-less path matches no allow row and falls through to the
shell catch-all deny; a query string is the only sanctioned quoting):

- `GET /api/session` — the session list (the tick's reconciler lookup keys
  on `agent == "agent-card-reconcile"` + the dispatcher marker);
- `GET /api/session/:id` — one session record; the model-read law's sole
  authority: `data.model.{providerID,id,variant}` — never inferred from
  prose or kickoff fields;
- `PATCH /api/session/:id` — metadata write (the dispatcher marker and the
  no-op marker live in `metadata`); read-merge-write, never a stale copy;
  the PATCH metadata bound is the boards skill's spawn contract's (cite it,
  never restate the number);
- `POST /api/session/:id/prompt` — the prompt envelope `{text, delivery,
  id?, ...}`; the prompt-body ceiling and the long-form handoff route (the
  HANDOFF-file route for content the body cannot carry) are the boards
  skill's spawn contract's — cited, never restated;
- `POST /api/session/:id/interrupt` — the working-tick quiet exit (the
  literal last action, fire-and-forget);
- `POST /api/session/:id/form*` (delete) and `POST /api/session/:id/interrupt*`
  — the breach rows of the question flow (the boards skill's Awaiting
  Answers subsection owns the mechanics).

## Where the wiring lives

- `block-fetch.ts` — `resolveBoardContext` (the six legs, unchanged) +
  `renderExpandedSections` (the trimming law's home);
- `block-hook.ts` — the every-message handler: header belt, write-before-
  fetch, the last-good cache, the append shape `<prompt>\n\n<block>`;
- `index.ts` — the one `resolveBlock` seam composes core + sections for both
  consumers; the registry rows ride `listRunRows`, the forge observations
  ride `lookupForgePr` (per-section budgets keep a slow leg from costing the
  prompt).