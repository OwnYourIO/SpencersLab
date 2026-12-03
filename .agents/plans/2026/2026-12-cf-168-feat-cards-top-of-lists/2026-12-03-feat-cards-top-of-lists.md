# PLAN: Newly created cards land at the TOP of their list

feature: 2026/2026-12-cf-168-feat-cards-top-of-lists
card: `CARD.yaml` — BOARD RUN (AD-168, id `6yXNGtzzjz3R4TFx2`). Coordinator-written at kickoff; a snapshot, never a freeze. Schema + writer law: the `wekan-mcp` skill's CARD.yaml section — cite it, never restate it here.

## Goal

Make a card created through the lab's `wekan-mcp` server arrive at the **head** of its list instead of the bottom, by giving `create_card` a server-side positioning leg with an explicit opt-out, so the newest work is the most visible thing in the list. Then make every agent-facing document that currently assumes append-to-bottom describe exactly what ships — including the pickup walk's ordering, which the scope ruling (Open question OQ-1) decides.

## Out of scope

- Deploying the rebuilt image: the container redeploy rides the forge `build-containers.yaml` → main-sync fan (`:main` / `:yy.mm.N`) plus the `services/**` image-pin move off `v162`. **CI/owner-gated leg, recorded owner-owned, never agent-executed** — and it is the only way the new behavior reaches the deployed `dev-boards` build.
- Deleting/archiving probe cards: no `delete_card` and no card `archived` on the MCP surface (README "Surface deliberately absent"); `update_card` is AD-165's tool. Disposal is owner-owned (OQ-3).
- `update_card` (AD-165), the reconciler's session reads and the boards **Reconcile** section (AD-164), list/swimlane/board positioning, WeKan version or chart changes, any WeKan server source change (upstream code is read-only ground here).
- Rule-driven positioning (`actionType: moveCardToTop`) — the rules vocabulary is not a direct-call route (trace row 6).

## Trace — where the positioning actually comes from

Grounded in the repo (`containers/wekan-mcp/wekan_mcp/server.py`, the `skills/wekan-*` references) plus upstream `wekan/wekan` at the **v12.65** tag (the stamp the docs carry) and the **v12.99** tag (what the chart actually pins: `services/home/prod/Chart.yaml` → wekan chart `12.99.0`). Both tags were read for every row; the two versions differ exactly once, in row 2.

| # | Layer | Verified fact | What must change / what it means |
|---|---|---|---|
| 1 | WeKan create route `POST /api/boards/:b/lists/:l/cards` (`server/models/cards.js`: v12.65 L1457, v12.99 L1598) | The insert hard-codes `sort: currentCards.length` and never reads a body `sort`. Two near-simultaneous creates can read the same count and **tie on identical sorts** (the class upstream #3826 calls out) | There is **no create-time position control** in WeKan: head placement is necessarily a second leg after the POST. The tie is the race the AC must cover, and it originates upstream of the MCP server |
| 2 | WeKan `PUT /api/boards/:b/lists/:l/cards/:id` | v12.65: `if (req.body.sort) { $set: {sort} }` — a **falsy `0` is silently ignored**. v12.99 (live): `parseCardScalarFields` (`server/lib/restCardHelpers.js`, #6877) keys on `hasOwnProperty`, so **`sort: 0` writes**, numeric strings coerce, a non-finite value answers `400 Invalid sort` before any field is written | A direct `sort` write is a server-sanctioned leg on the live build. The head value stays expressible on both spellings by never targeting `0` (one defensive line) |
| 3 | WeKan same-board move (same PUT, `body.listId` present: v12.65 L1882, v12.99 L2043) | Recomputes `sort = computeTopSort(destSiblings)` = `min(sort) − 1`, `0` for an empty list (`server/lib/restCardHelpers.js`, #5399); it calls `cardMove()` (a `moveCard` activity + that list's `moveCard` rules) | Explains the documented `move_card` top-insert (wekan-mcp rule 5) **and** the negative sorts the coordinator saw (AD-168 rode `sort: -15`). A **self-move** (`from_list_id == to_list_id`) is a head-insert that already works on the deployed build — the fallback recipe, at the cost of `moveCard` side effects |
| 4 | `containers/wekan-mcp` `create_card` | POST create → optional bounded checklist poll (`default_checked`) → optional `parentId` PUT. No position argument exists today | The head-insert rides the **same** precedent the tool already carries: a non-atomic extra leg that reports a miss and never rolls the card back (`create_list`'s `positioned`/`position_error`; `default_checked`'s outcome buckets) |
| 5 | `containers/wekan-mcp` `_slim_card` (feeds `list_cards_in_list` + `get_card`) | `sort` is **not** in the slim projection; only `get_card_details` and `preload_board` carry it | Verification reads **response order** (rule 7: response order IS board order, top first), and `create_card` must return the `sort` it achieved — a caller cannot see it any other way |
| 6 | Rules engine | `actionType` vocabulary includes `moveCardToTop` / `moveCardToBottom` (`skills/wekan-api/references/rest-api-overview.md` L370) | Head-insert is server-sanctioned thinking, but the rules vocabulary cannot be called per card on demand — not the route |
| 7 | MCP surface, disposal | No `delete_card`/`delete_list`, no card `archived` in `update_card` (README "Surface deliberately absent"; `call-shapes.md` L79-83) | Live probes are created into junk and parked, never deleted by a run; the sweep is owner-owned |
| 8 | Deployed vs source | `services/{dev,gpu}/prod/values.yaml` pin `ghcr.io/ownyourio/wekan-mcp:v162`; the repo registry is 41 tools (`registry-parity.py counts` → `20 21 41`) while the live `dev-boards` catalog answers 39 (cf-140 C11's two reads are not deployed) | The deployed build **rejects unknown arguments** (the `default_checked` rejection is the house precedent), so `position` is unusable until the owner's redeploy; docs land `source-only` and flip to a live stamp only after the owner's post-deploy probe |

**Docs that currently assume append-to-bottom (the audit the card asks for):** `skills/wekan-mcp/SKILL.md` (write-surface prose for `create_card`; call-shape rule 5 describes `move_card` only), `skills/wekan-mcp/references/call-shapes.md` L57 (`create_card` row — "appends" implied by absence), `skills/wekan-api/SKILL.md` (`create_card` bullet in the write-tool list), `skills/wekan-api/references/rest-api-overview.md` (its Cards section carries **no** sort facts at all), `skills/wekan-api/references/wekan-mcp-ops.md` ("Move semantics — `move_card` re-inserts at the TOP" — the create-vs-move asymmetry lives here), `.rulesync/skills/boards/SKILL.md` (Card pickup step 2 "take the first card found — the highest-sorted card", and the Follow-up cards / friction-Inbox destination law). Source-of-truth correction to the launch brief: `boards` is rulesync-managed (`.rulesync/skills/boards/SKILL.md` → generated `.opencode/skills/boards/SKILL.md`), but `wekan-mcp` and `wekan-api` are self-written skills under `skills/` with **no generated copy** — `rulesync generate` touches `boards` only (DECISIONS).

## Route chosen

**PRIMARY, it traces clean:** `create_card` gains `position: "top" | "bottom"` (default per OQ-1). For `top`, after the create POST the tool reads the list's live sibling sorts (`GET /api/boards/:b/lists/:l/cards`, the route `list_cards_in_list` already uses), computes `min(sibling sorts) − 1` — the server's own `computeTopSort` arithmetic — clamps a `0` target to `-1` (trace row 2), PUTs that `sort` on the single-card route, reads the value back, and de-ties deterministically (C01). No `moveCard` activity, no rule side effects, registry count unchanged (41), tier posture unchanged (writes stay on `dev-boards` + `admin-global-wekan`; `readonly` registers none).

**FALLBACK (documented, usable against today's deployed build):** create, then `move_card(from_list_id = to_list_id = <list>)`. Proven by trace row 3 at both tags. It stays in the docs as the degrade path for a build predating `position` (probe `tools/list` first — the house law), not as the shipped default.

## Commands

```bash
export PATH=$HOME/.local/bin:$PATH          # house recipe for agent-shell tooling
python3 -m py_compile containers/wekan-mcp/wekan_mcp/server.py
bash tests/wekan-mcp/create-card-position.sh            # NEW suite, written in the Test Writing stage
bash tests/wekan-mcp/tools.sh                            # t9 pins create_card's signature tail — re-pinned in the same change
bash tests/wekan-mcp/skill-surface.sh
bash tests/wekan-mcp/create-list.sh                      # the position-leg sibling; must stay green
bash tests/wekan-mcp/rest-overview-v102.sh               # pins version stamps over the rest-api-overview section windows
python3 tests/wekan-mcp/registry-parity.py counts containers/wekan-mcp/wekan_mcp/server.py    # must stay "20 21 41"
python3 tests/wekan-mcp/registry-parity.py claims  containers/wekan-mcp/wekan_mcp/server.py \
        skills/wekan-mcp/SKILL.md skills/wekan-mcp/references/call-shapes.md containers/wekan-mcp/README.md
rulesync generate                                          # after editing .rulesync/skills/boards/SKILL.md
rulesync generate --check                                   # verifies the committed generated output
bash tests/wekan-mcp/board-context.sh && bash tests/wekan-mcp/board-provisioning.sh
docker build => no-daemon, CI-deferred                      # designed passing shape (no daemon in agent sessions); .forgejo/workflows/build-containers.yaml on the pushed branch is authoritative
```

Baseline at plan time (this branch, `fab8d374a`): every suite listed above runs **green** — `board-context 8`, `board-provisioning 9`, `card-activities 9`, `card-details 5`, `create-list 6`, `dependencies 11`, `preload-folds 7`, `rest-overview-v102 7`, `skill-surface 8`, `slug-stack 5`, `tools 10`, `tests/containers/wekan-mcp-login 6`. `mcp` and `httpx` are **not importable** in an agent session, so no live-server or mock arm is possible in-suite: the new suite is statics + `ast`-derived arithmetic, the declared posture of `tests/wekan-mcp/` (its README).

Test-round cascade (recorded 2026-12-03 by test session `ses_dc350f8c8ffe3Xb7Zo0wPeyiwx`): the two sanctioned tail re-pins (`tools.sh` t9, `dependencies.sh` t5) plus the four suites nesting `tools.sh` (`skill-surface`, `create-list`, `board-provisioning`, `rest-overview-v102`) read **designed-red until C01 lands**; `create-card-position.sh` is designed-red per arm until C01 (t1–t8), C02 (t9-docs-half, t11–t18) and C03 (t19–t20) deliver their legs; `board-context.sh` reads red via `gate.sh` t14's per-ticket admit list — **C03 carries the cf-168 admit row** (precedents cf-85/cf-106/cf-140/cf-161). Reviews judge each chunk against the arms its landing flips, never against whole-suite green.

## Chunks

| id | title | size | wave | depends_on | why the dependency |
|----|-------|------|------|------------|--------------------|
| C01 | `create_card` gains `position` — the server-side head-insert | M | 1 | [] | — |
| C02 | Documentation truth: `wekan-mcp`, `wekan-api`, `boards` (+ rulesync output) | M | 2 | [C01] | Every doc row names the shipped argument, response keys and evidence stamp, and the parity greps read `server.py` — writing them first would pin prose against a signature that does not exist yet |
| C03 | Live-board evidence: probe the deployed build, record both arms | S | 3 | [C01, C02] | Needs the shipped argument names to probe and the documented recipe to test against; its post-deploy arm is additionally gated on the owner's CI/owner leg |

## Wave order

1. C01 (server + README row)
2. C02 (docs parity, one commit that includes the `rulesync generate` output)
3. C03 (live-probe evidence into `live-probe.md`: the pre-deploy arm executed, the post-deploy arm left as the owner's checklist)

## Owner-owned legs (never agent-executed)

1. **Redeploy**: merge → forge `build-containers.yaml` (main-sync fan) publishes `:main` / `:yy.mm.N` → the `v162` pins in `services/{dev,gpu}/prod/values.yaml` move (repo rule: Renovate proposes the bump, never a hand bump) → ArgoCD syncs. Only then does `position` exist on `dev-boards`.
2. **Post-deploy probe + doc flip**: run C03's post-deploy arm and flip the `source-only` evidence stamps to live stamps in `skills/wekan-mcp/references/call-shapes.md` (needs a session whose catalog carries the new build).
3. **Probe sweep**: delete the `PROBE cf-168 …` cards parked in **Cancelled** (no delete verb on the MCP surface).

## Risks / assumptions

- **The default value of `position` is OQ-1, an owner ruling.** The plan implements the recommendation (`"top"`); if the owner rules the conservative option, the code change is one default literal plus the doc wording — C01 and C02 carry that branch explicitly.
- **Deployed-build skew is the biggest truth hazard**: until the owner's redeploy, `position` is rejected by `dev-boards` (pydantic, unexpected keyword). The docs therefore land `source-only` with the degrade recipe attached, and no run may pass `position` before the flip. This is the house law already written in `skills/wekan-mcp/SKILL.md` ("the deployed build can lag the repo source").
- **Negative-sort drift**: head-inserts walk `sort` downward forever (AD-168 rode `-15`, exactly what `move_card` already does). Accepted: it is the server's own #5399 arithmetic and the UI still sorts numerically. Recorded so nobody "fixes" it by normalizing whole lists.
- **Move-rule side effects are the fallback's cost**: a self-move fires `moveCard`, so that list's `moveCard` rules (the provisioned `Bucket:` label pairs) re-run. The PRIMARY route deliberately avoids this; the docs must not present the fallback as free.
- **Parallel-ticket overlaps (expected merge collisions, no edges drawn):** `containers/wekan-mcp/wekan_mcp/server.py` + `README.md` + `tests/wekan-mcp/*` with **AD-165** (`update_card`, same package; also the ticket that could add a card `archived`), and `.rulesync/skills/boards/SKILL.md` + its generated copy with **AD-164** (Reconcile section) — plus **AD-166/AD-167** (renovate pair, `.rulesync/skills` areas). This run stays in its own worktree; whoever lands second rebases and re-runs the affected suites. If AD-164 rewrites the pickup/Reconcile wording, this ticket's walk-order sentence must be re-read against it (the card's own note).
- **Version assumption**: live WeKan is chart `12.99.0` ⇒ upstream v12.99 (trace row 2's live spelling). C03's pre-deploy arm re-confirms both load-bearing facts on the running server instead of trusting a tag read.

## Open questions (answered by best guess; owner rules at the plan-approval stop)

1. **OQ-1 — SCOPE, the card's mandated DESIGN DECISION: where does head-insert apply, and does the pickup walk flip to newest-first?**
   - **A (recommended): `position` defaults to `top` for every list.** The trace says the walk-order change is nearly theoretical: cards reach the walk lists (Rework → Not Started → Low Priority) through `move_card`, which **already** lands them at the head (trace row 3, wekan-mcp rule 5, proven live), while agent-created cards land in **Inbox**, a Backlog list the walk never visits (boards skill, Follow-up cards). So `top` makes create agree with move, fixes the actual pain (newest Inbox follow-ups at the head), and only changes a walk list when a card is hand-created into one. The boards pickup wording then says plainly: the first card of a walk list is the newest arrival, and a manual UI create still appends (the UI is untouched by this ticket).
   - **B (conservative): `position` defaults to `bottom`; callers pass `position: "top"` where head placement is wanted.** Zero behavior change for any existing caller, but it keeps create/move asymmetric, makes every caller learn the argument, and — because the argument is rejected until the redeploy — the flow cannot even pass it during the deploy window. Under B the Inbox-only carve-out the card floats is expressed as a caller convention (pass `top` for Inbox/follow-up cards, never for walk lists), which C02 documents either way.
   - **C (rejected by trace): the server restricts head-insert to non-walk lists (Inbox/Backlog only).** The MCP server is board-agnostic: it has no concept of this board's walk lists, so the carve-out could only be written as hard-coded list titles baked into a general tool — wrong on every other board and on this one after a rename.
2. **OQ-2 — does `create_card` read the result back and return the achieved `sort`?** Best guess: **yes** (`sort`, `positioned`, `position_error` always present; `create_list` is the exact precedent). Cost: one GET on the `bottom` path (the `top` path already reads the list). Impact: without it a caller cannot tell a head-insert from a silent append, and no acceptance criterion is checkable from the tool answer alone.
3. **OQ-3 — probe-card disposal.** Best guess: probes are titled `PROBE cf-168 top-insert (delete me)`, are created into **Cancelled** (a non-walk junk list, so they never enter the walk and never need moving), except one probe created into **Inbox** to prove the real destination, which is then `move_card`-ed to **Cancelled**; the final deletion is the owner's (no MCP delete verb). Impact: two to four throwaway cards stay on the AI-Dev board until the owner sweeps them. Alternatives: a raw-REST delete leg (needs a bearer a pipeline session does not have) or `archived` on `update_card` (that is AD-165's tool and would draw a real dependency).
4. **OQ-4 — who runs the post-deploy live probe and flips the evidence stamps?** Best guess: the owner, or a later board run whose `dev-boards` catalog carries the new build; this run records the recipe and the pre-deploy evidence only. Impact: the `source-only` stamps stay until then — the truthful state, not a gap.
5. **OQ-5 — how far does the `boards` skill wording change?** Best guess: the two load-bearing sentences (Card pickup step 2, Follow-up cards → Destination) plus one clause in the skill `description:` front matter; the rest of the walk and Reconcile text is cited, not rewritten, which keeps the AD-164 overlap small. Impact: the `boards` generated copy changes in the same commit (house rule: source + generated output together).
