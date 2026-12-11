# PLAN: wekan-mcp full card detail — one read returns labels, custom fields AND comments

feature: 2026/2026-12-cf-169-feat-wekan-mcp-card-full-detail
card: `CARD.yaml` — BOARD RUN (AD-169, id `yzaKBabEzknsBhfaE`). Coordinator-written at kickoff; a snapshot, never a freeze. Schema + writer law: the `wekan-mcp` skill's CARD.yaml section — cite it, never restate it here.

## Goal

Extend `get_card_details` **in place** with a capped, ordered `comments` block (timestamps joined from the card-scoped board export, author names where resolvable) so the payload moves from 16 to 17 keys and a board claim finishes with ONE MCP read — labels with names and the `slug`/`Priority` custom-field values already ride the payload today; today a run still burns `get_card` + `list_comments` on top of it. Then move every pin, doc home and the card-runner consumer that locks the 16-key contract to the 17-key one in lockstep.

## Out of scope

- **Deploying** the rebuilt image: redeploy rides the forge `build-containers.yaml` → main-sync fan (`:main`/`:yy.mm.N`) + the `services/**` move off `:v162` (Renovate/owner leg). **CI/owner-gated, never agent-executed** (card ask 6; AGENTS.md never-hand-bump rule). No helm/chart work at all in this ticket.
- `get_card` and `list_comments` stay on the surface untouched — the claim FLOW stops needing them for the claimed card; the tools are not deprecated (and `tests/wekan-mcp/card-details.sh` t1 byte-pins `get_card`/`_slim_card` unchanged vs plan base — honour it).
- AD-165's `update_card` lineage work and its `tests/cf96-deploy/surface.sh` t3 repair — overlap noted (D6), repaired there, attributed here, never "fixed" by our chunks.
- The WeKan chart bump to ≥ 13.39.0 (upstream #6961 makes `list_comments.created_at` non-null natively) — owner's Renovate lane. The comments join is written to self-retire against it (D3).
- Username lookup via `/api/users*` — site-admin-gated for this service user; never route there (RESEARCH F4).
- Comment WRITE tools (`add_comment` etc.) and attachment metadata (absent by design on every tier).

## Ground truth (settled upstream of this plan — cited, not re-litigated)

- **Ask-1 mapping verdict (EXPLORE §1):** `get_card_details` already composes 4+N REST reads → extend in place, NO new tool; the registry stays `20 21 41` ("a payload key is not a tool", cf-165 precedent). No new ARGUMENTS either — the cap is a server-side constant, so `card-details.sh` t1's arg pin `(board_id, card_id)` stays green.
- **Timestamp source (RESEARCH):** the card-scoped export `GET /api/boards/{board_id}/export?fields=comments&cardId={card_id}&attachments=false` streams RAW `card_comments` docs (`_id`, `createdAt`, `modifiedAt`, `userId`, `text`), joinable 1:1 onto `list_comments` items by id; export-primary (verdict a) with the per-comment GET (d) and honest nulls (b) as named degrade arms. Author NAMES only from the export's `users[]` section (narrowed, base64 avatars stripped, `anonymizeExportUsers` caveat). Sort the block on the joined `created_at` — the live list order is NOT a contract (observed newest-first, RESEARCH F6).
- **Deployed-build lag (EXPLORE §7):** the fleet runs `:v162` (39 tools, 16-key payload). The new field is invisible until merge → build → tag bump → sync; consumers ride the `tools/list`-probe degrade law. Live-verify is therefore an owner/post-deploy leg (D7).

## Route chosen

One more composed read inside `get_card_details`, after the checklist fan-out, feeding a new `comments` block appended as the 17th key (stored order):

```
"comments": {
  "items": [ { id, comment, author_id, author_name, created_at, modified_at }, … ],  # ascending created_at, nulls last, stable
  "total": <int>, "overflow": <int>, "timestamps": "export" | "per-comment" | "unavailable"
}
```

Content comes from the comments list route via `_wekan.get` (compose at the route, never call sibling tools — t1 law); a failed content read **fails the call** (same ruling family as checklist items: `items: []` must mean genuinely-none). Metadata (stamps + names) rides the scoped export; a list-route non-null `created_at` always WINS over the joined value (the join retires itself once the chart pin passes 13.39.0). Export failure (site switch 403 `text/plain`; `assertFieldExport` throw on an admin-only field) → per-comment GET fan-out **only when ≤10 capped items**, else honest nulls — and the visible `timestamps` status key says which arm answered, so nothing is ever silent (card ask 3). Cap 50 keeps the **newest** (intake amendments and durable HITL answers ride the newest comments), drops the oldest head, `overflow` counts the drop. Keys are whitelisted server-side — export rows never pass through (`webhookResponse*`, avatars stripped). DECISIONS D2/D3 carry the rejected alternatives.

## Commands

No helm suite is involved (no chart touched). `mcp`/`httpx` are not importable in agent sessions — suites stay statics + AST + offline exec (cf-168 posture). Baseline measured at `5b968ceb7` (EXPLORE §9, re-verified at plan time): everything below green **except** `tests/cf96-deploy/surface.sh` (t3, cf-165 C02-owned) and the designed-red `rulesync-surface.sh` c19/c24 — attribute, never fix.

```bash
export PATH=$HOME/.local/bin:$PATH                    # house recipe for agent-shell tooling
python3 -m py_compile containers/wekan-mcp/wekan_mcp/server.py containers/wekan-mcp/wekan_mcp/wekan.py
python3 tests/wekan-mcp/registry-parity.py counts containers/wekan-mcp/wekan_mcp/server.py   # must stay "20 21 41"
python3 tests/wekan-mcp/registry-parity.py claims containers/wekan-mcp/wekan_mcp/server.py \
        skills/wekan-mcp/SKILL.md skills/wekan-mcp/references/call-shapes.md containers/wekan-mcp/README.md
bash tests/wekan-mcp/card-details.sh                  # t2 KEYS + t4 count move 16→17 (test round re-pins; designed-red until C01)
bash tests/wekan-mcp/tools.sh
bash tests/wekan-mcp/skill-surface.sh
bash tests/wekan-mcp/slug-stack.sh
bash tests/wekan-mcp/board-context.sh && bash tests/wekan-mcp/board-provisioning.sh
bash tests/wekan-mcp/card-activities.sh && bash tests/wekan-mcp/create-card-position.sh
bash tests/wekan-mcp/create-list.sh && bash tests/wekan-mcp/dependencies.sh
bash tests/wekan-mcp/preload-folds.sh && bash tests/wekan-mcp/rest-overview-v102.sh
bash tests/containers/wekan-mcp-login.sh
bash tests/boards-deps/surface.sh                     # boards-skill co-location greps (t9 family) must stay green
bash tests/agent-board-coord/gate.sh && bash tests/agent-board-coord/rulesync-surface.sh && bash tests/agent-board-coord/agents-md.sh   # ticket-folder admit rows ride C04 (gate.sh t14 ~L1137 + rulesync-surface.sh c8 + agents-md.sh c7, cf-161/cf-168 precedent)
rulesync generate                                     # docs legs: after editing .rulesync/skills/boards/SKILL.md; run twice, second must be a no-op
rulesync generate --check
node --test tests/opencode/                           # C03 leg (plugin lane)
npm ci && npx --yes --package=typescript@7.0.2 --package=@types/node@26.6.6 -- tsc --noEmit -p tsconfig.opencode.json   # pinned tsc gate, C03; NEVER bare npx tsc
bash tests/cf96-deploy/surface.sh                     # RED at base (t3 39-vs-41, cf-165-owned) — attribute
npx aislop ci --changes
docker build => no-daemon, CI-deferred                # designed passing shape (cf-77); .forgejo/workflows/build-containers.yaml is authoritative
```

## Chunks

| id | title | size | wave | depends_on | why the dependency |
|----|-------|------|------|------------|--------------------|
| C01 | `get_card_details` gains the `comments` block (server.py + docstring) | M | 1 | [] | — (interface first) |
| C02 | Docs lockstep to 17 keys: wekan-mcp SKILL + call-shapes + README + wekan-api overview + boards (source **and** generated) | M | 2 | [C01] | Every doc row describes the shipped block shape/source routes/degrades and the parity greps read `server.py` — writing them first pins prose against a shape that doesn't exist yet |
| C03 | card-runner plugin lane to the 17-key contract: `detect.ts` comments arm + `detect-render.ts` dump leg + test re-pins | M | 2 | [C01] | The arm keys on the shipped item shape (`id` vs `_id`) and the test's "17-key payload" re-pins must state C01's vocabulary; independent of C02 (plugin prose is not a doc home) |
| C04 | Evidence + scope-guard admit rows + full sweep | S | 3 | [C01, C02, C03] | The pre-deploy probe records what the DEPLOYED build answers after the source lands; the admit rows keep the scope guards honest about this ticket's own folder |

## Wave order

1. **C01** — server tool change; its suite arms (`card-details.sh` t2/t4 re-pinned + new comments arms, written by the Test Writing stage) go green on landing. The boards/SKILL enumeration greps stay designed-red until C02 (cascade note, cf-168 precedent — reviews judge each chunk against the arms ITS landing flips, never whole-suite green).
2. **C02, C03** — independent of each other; run in id order.
3. **C04** — evidence + admit rows + sweep.

## Owner-owned legs (never agent-executed)

1. **Merge order**: AD-165 (Review) is the card's own hard predecessor via the related-to edge — owner merges it, THEN this branch rebases onto `main` and re-runs the battery (D6). Claim happened under the human-approved RUN SUPERSEDED takeover (STATE.kickoff.claim) — the dependency-gate AC is evidenced by that record plus the rebase plan, not by re-gating this run.
2. **Redeploy**: build → tag → `services/{dev,gpu}/prod/values.yaml` pin move off `:v162` → ArgoCD sync (all Renovate/owner-owned).
3. **Post-deploy live-verify** (card AC 2): one enriched read serves a real claim without `get_card`/`list_comments` for the claimed card; flip the `source-only` stamps. C04's `live-probe.md` carries the exact checklist. Owner probes P1/P2 (bearer export curl, Admin Panel security flags) ride the same window.

## Risks / assumptions

- **cf-165 overlap** (server.py, README, SKILL.md, call-shapes.md, tests): rebase-then-re-run is the plan; the deltas touch different functions/doc rows, so conflicts stay small.
- **Payload size**: 50 capped items × ~1 KB text ≈ 50 KB worst case — bounded, ordered, visible; acceptable for a claim-time read (RESEARCH implication 6). Export board-header/`users[]` never reach the caller.
- **Anonymized export names**: if `anonymizeExportUsers` is on, `author_name` may be `user1` placeholders and the tool CANNOT tell from the answer — documented caveat, never a fabricated real name.
- **`timestamps: "unavailable"` cards**: a board that later gains an admin-only custom field flips the export leg to the degrade arm by design — tests pin the arm so it is a covered shape, not an incident.
- **Designed-red cascade** between C01 and C02 (`card-details.sh` t4 cross-parity) and around the admit rows before C04: pre-declared, cf-168-style; never "fixed" out of order.

## Open questions

None for the batched round — every design input was settled by the launch brief, EXPLORE and RESEARCH; the residual choices (block shape, cap, degrade fan-out bound, in-scope plugin patch, CARD.yaml growth) each carry a decisive reason in DECISIONS.md (D1–D8) and are re-openable at the approval stop by owner ruling.
