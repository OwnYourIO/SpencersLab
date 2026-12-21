# EXPLORE.md — AD-384 "dev-boards: add a card search tool"

Multi-scout shape per `pipeline-conventions` EXPLORE.md contract (cited, not
restated). Branch verified `ad-384-feat-card-search-tool` (not main), so the
main-checkout carve-out does not apply; this file is written in place.

---

## Section 1 — Server structure (containers/wekan-mcp layout, registration, read-only gate, client, closest analogues)

**Layout.** `containers/wekan-mcp/` is five files: `Dockerfile`
(`python:3.15-slim`, non-root uid 65532, ENTRYPOINT `wekan-mcp` console
script), `pyproject.toml` (deps `fastmcp>=4.1,<5` + `httpx>=0.27,<1`; the
`version = 0.0.2` is explicitly cosmetic — image tags are CI-managed),
`README.md`, and the package `wekan_mcp/` = `__init__.py` + `wekan.py`
(228 lines) + `server.py` (2836 lines, everything).

**Tool registration.** `server.py` builds one `mcp = FastMCP("wekan")`
(module scope) and registers each tool with a decorator on the def:
`@mcp.tool` for reads, `@_write_tool` for writes. The gate is
`_write_tool = (lambda fn: fn) if READ_ONLY else mcp.tool` — under
`WEKAN_MCP_READ_ONLY` (env parsed once at import into the `READ_ONLY` bool:
"1"/"true"/"yes"/"on") write tools are DEFINED but never registered, so they
are absent from `tools/list` and uncallable. A new search tool is a
`@mcp.tool` def in the READ TOOLS section (starts after the `_slim_*`
helpers, anchored on the `# READ TOOLS` comment and `list_boards`). No
generic passthrough exists by design (module docstring: narrow typed schemas
only).

**REST client.** `wekan.py` — `WekanClient` constructed once at import
(`_wekan = WekanClient()` then `validate()`; SystemExit on failure).
Credential: `WEKAN_TOKEN` or `WEKAN_USERNAME`+`WEKAN_PASSWORD` (login-mint
via `POST /users/login`, re-mint once on 401 inside `request()`); creds never
leave the process. `request(method, path, json_body=, params=)` handles the
WeKan HTTP-200-with-embedded-error pattern and sanitized errors
(`WekanError`); conveniences `get/post/put/delete`. `_sanitize_error` and
`_embedded_error(resp, what)` (server.py) are the error helpers; every tool
that reads a doc checks with `_embedded_error` first.

**Projection gotcha — the by-list route.** `list_cards_in_list(board_id,
list_id)` GETs `/api/boards/{board_id}/lists/{list_id}/cards` and maps each
card through `_slim_card`. WeKan's by-list collection endpoint hard-projects
cards, omitting `cardNumber`, `customFields`, `labelIds`,
`cardDependencies`, `parentId`, `listId` — `_slim_card` reads all of those
keys with `.get(...)` defaults, so the by-list answer comes back with
`card_number: null`, `label_ids: []`, `custom_fields: []`, `parent_id: null`.
**The server does NOT hydrate them** — the docstring says to call `get_card`
per candidate instead. (`_id` → `id` normalization is the one thing every
response does, per call-shape rule 8.)

**Closest analogues.**
- `preload_board(board_id, swimlane_titles=None, with_checklists=False)` —
  ONE GET of `/api/boards/{board_id}/export?attachments=false&fields=board-
  header,labels,custom-fields,dependencies,sort,checklists`. The export's
  `cards` array carries FULL card documents — `title`, `cardNumber`,
  `labelIds`, `listId`, `swimlaneId`, `archived`, `sort`, `customFields` are
  all present (preload deliberately does not emit title; its eight-key map
  is `{id, card_number, label_ids, slug, archived, sort, parent_id,
  checklists}` with the last key popped unless opted in). It validates six
  section keys (`customFields`, `checklistItems`, `checklists`, `cards`,
  `lists`, `swimlanes`) are PRESENT (absent = malformed pull = raise; an
  unselected section arrives as a present empty array), reads label/field
  name maps off the export root, and groups by listId→swimlaneId. **This is
  the natural backend for a search tool**: one board-export GET, client-side
  filter (title case-insensitive substring, cardNumber/id match, list/
  swimlane/label/archived filters), project `{id, card_number, title,
  labels}`-shaped rows — hydration of card_number/labels comes free from the
  export doc, no by-list projection trap.
- `list_cards_in_list` — the by-list projection shape above; shows exactly
  which fields survive a collection read and which do not.
- `get_card(board_id, card_id)` — `/api/cards/{card_id}` full document,
  `_slim_card` shape (includes card_number, label_ids); archived cards are
  returned flagged, check `archived`.

**Read-only posture for the new tool.** Registering under `@mcp.tool` puts
it on every tier (readonly included) — that IS the read-only-tier posture;
no gate work needed beyond the decorator choice. `readonly-global-wekan`
sets `WEKAN_MCP_READ_ONLY=true` server-side; dev/admin tiers leave it unset.

---

## Section 2 — Tests + validation (batteries, doc surfaces, count parity)

**Test home: `tests/wekan-mcp/`** — NOT inside the container, NOT pytest.
Bash batteries + one python reader, all offline/static (no server start, no
network; live `tools/list` readbacks stay USER-owned because the deployed
image lags repo source):
`README.md` (the contract map), `registry-parity.py` (the single count
reader, modes `counts`/`claims`/`rows`; AST-walks `@mcp.tool` vs
`_write_tool` decorators in server.py — answers `22 28 50` at this tip:
22 reads + 28 writes), plus per-feature suites (`tools.sh`,
`dependencies.sh`, `preload-folds.sh`, `card-details.sh`, `archive-card.sh`,
`delete-checklist.sh`, `custom-field-mgmt.sh`, …). Suites take check ids
(`bash tests/wekan-mcp/tools.sh t2`) and abort at first red — run id-subsets.
A new tool means a new (or extended) suite file pinning its static shape,
following the AD-376/AD-193 pattern: test-round commits land DESIGNED RED
until the server change lands (cf-68 precedent; the README's Red-posture
section documents the window). Count literals are DERIVED, never re-typed —
doc count claims must be re-pinned when the registry moves (22→23 reads,
50→51 total today; the suites read the registry, the DOCS get fixed).

**Doc surfaces that enumerate the tool surface (must move with the tool):**
- `containers/wekan-mcp/README.md` — "**50 typed tools**" claim at line 9
  and the `## Tools exposed` table (registry-parity's `claims`/`rows` modes
  scan this file's claim spellings and table rows).
- `skills/wekan-mcp/SKILL.md` — the tier table's "full, 50 tools" rows and
  the read/write arithmetic ("50 = 22 reads + 28 writes") appear in several
  places; the skill's call-shape rules (esp. rule 6, the by-list projection
  gotcha) are the prose a consumer reads.
- `skills/wekan-mcp/references/call-shapes.md` — one table row per tool
  (args | optional | response shape | evidence stamp); the row regex is
  `^\|\s*`([a-z_]+)`\s*\|` so the new tool needs a row here with its
  evidence stamp (`source-only 2026-12`).
- `AGENTS.md` "Keep these lists current" obligation is about NEW servers/
  skills — a new tool on an existing server adds no MCP-server-table row;
  the wekan-mcp skill and its table carry the surface instead. (The
  machine-local global config and `.opencode/opencode.jsonc` are untouched —
  no new server id.)

**Repo "Commands" convention for a container-only change** (AGENTS.md): no
docker daemon in agent sessions — `docker build` is CI-primary
(`.forgejo/workflows/build-containers.yaml` on the pushed branch); locally
the validation is the offline batteries above plus `python3 -c "import ..."`/
AST parse of server.py. A `docker build => no-daemon, CI-deferred` line is
the designed passing gate shape (ruled 2026-10-28, cf-77).

---

## Section 3 — Deployment/CI wiring (build path, image pins, no chart touch)

**Build lane.** `.forgejo/workflows/build-containers.yaml` builds every
changed `containers/<name>` directory; detection is PER-OBJECT on the git
tags ledger — `containers/wekan-mcp/<20yy.M.N>` tags peel via
`scripts/forgejo-tag-state.sh`, so a `containers/wekan-mcp/**` diff is its
own changed set regardless of other directories. Prod-role fan publishes
`yy.mm.N` + `latest` + `main` to the enumerated PUSH_CONTAINER_* fleet
(forge-only per owner ruling 2026-12-10) and mints the ledger tag at the
event sha; a PR on a dev-role instance publishes `pr-<branch>-<sha>` to the
local registry only. No workflow file needs a change for a new tool — the
directory diff is the trigger.

**Fleet pins (where the image is named).** Three `hivetools` MCPServer
entries reference `ghcr.io/ownyourio/wekan-mcp:v162`:
- `services/dev/prod/values.yaml` — the `boards` entry (= `dev-boards`, the
  AD-384 target; secret `wekan-mcp` via ExternalSecret,
  `templates/secret-wekan-mcp.yaml`; `WEKAN_MCP_READ_ONLY` deliberately NOT
  set on dev; `imagePullPolicy: Always`).
- `services/gpu/prod/values.yaml` — two entries (the admin `wekan-admin` and
  the readonly `wekan-readonly` tier, the latter setting
  `WEKAN_MCP_READ_ONLY=true`).
- Renovate owns the tag bump: a regex customManager matches plain
  `image:` lines in `services/*/values.yaml` (docker datasource) and a
  packageRule pins `ghcr.io/ownyourio/*` to calendar-tag regex versioning
  (the v<run> legacy pins are silent-skip until the calendar line). The
  deploy chain is the skill's recorded one: source merge → build-containers
  calendar fan → Renovate re-pin of the `:v162` pins → human merge → ArgoCD
  sync → the new tool appears in `tools/list`.

**Chart touch needed: NONE.** `charts/hivetools` is the generic MCP chart —
the image string lives in the services values, and renovate moves it. No
`OVERRIDE_VIA_CUSTOM_VALUES`/custom-values change (no new secret). This is
a pure `containers/wekan-mcp` + `tests/wekan-mcp` + docs change; the plan's
Commands section should say exactly that, with the CI-deferred build line.

---

## Open threads for planning (grounded, not researched)

- The search tool's natural data path is the board export (preload's GET),
  NOT the by-list route — the projection gotcha makes card_number/labels
  unobtainable there without per-card fan-out. Export-based search also
  answers the `labels` name projection for free via the export's labels
  section (preload's `label_names` map pattern).
- Tool-count re-pin wave lands with the change: registry-parity moves
  22/28/50 → 23/28/51; README "50 typed tools", SKILL.md's tier-table rows
  and arithmetic, and the call-shapes.md row set all get fixed in the same
  landing (docs follow the registry, never the reverse).
- Live verification (tools/list probe on dev-boards) is user/owner-owned
  post-deploy — no suite here touches the network.