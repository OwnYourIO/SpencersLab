# feat: -pr support — worktree route, Forgejo MCP tiers, PR-checklist end state (AD-251)

Card-driven pipeline run for WeKan AD-251. Five items, four chunks, final whole-plan review APPROVED (planning-tier fresh session, 18+ commits).

## What ships

- **Item 1 (C01):** the contract names the sanctioned worktree-mint route — `git worktree add --detach .agents/worktrees/<slug> HEAD` + `scripts/kickoff-mint-branch.sh` — for ALL coord variants (`-pr` and `-local`); `opencode_worktree_create` rows stay documented inert pre-grants (AD-194: the native tool is measurably absent from this build's catalogs).
- **Items 2+4 (C02):** forgejo-mcp deployed on the hivetools pattern: `mcp-forgejo-readonly` + `mcp-forgejo-admin` (infra), `mcp-forgejo` (dev, dev-account token per owner), ToolHive stdio, image digest-pinned + amd64 nodeSelector, 73/69 verb allow-list toolsFilters (order-preserving vs measured v3.7.1 tool census), new chart `noIngress` flag + NetworkPolicy keep the admin tier in-cluster-only, Path-B ESO ExternalSecrets (bitwarden-cli) with owner-supplied LOGIN UUIDs. ToolHive operator + CRDs bumped 0.56.0 → 0.79.1 (owner ruling: fleet-side #6684 fix instead of the `protocol: legacy` client workaround; CRDs keep v1beta1 served+storage).
- **Item 2 client (C03):** `readonly-forgejo` / `dev-forgejo` / `admin-forgejo` (`disabled: true`) entries in `.opencode/opencode.jsonc` (no `protocol` key); one `readonly-forgejo*` allow row on the six coord variants (twin parity); AGENTS.md MCP table + permissions matrix in the same commits; no agent carries an `admin-forgejo*` row.
- **Items 3+5 (C04):** the end-of-run contract: Deployment-checked `-pr` runs create the PR after the final review with Open questions / Friction CHECK BOXES below; "Deployment" now means builds AND tests verified green via CI read-backs (through the new forge read tier); `agent-dev-deploy-pr` verifies/fixes post-final-review and routes back to the coordinator (`NEEDS_INFO`) when a fix is unclear — never guesses; the `-pr` question timeout is ask → 15 min → PR comment (question + options + chosen answer + why) → continue, card stays Executing. Owner ruling 2026-12-11 (OQ-3, RATIFIED) releases agent PR create/update/comment via the pinned transport; **merge and `main` stay human-owned unconditionally**.

## Validation

Per-chunk reviews + final whole-plan review all APPROVED. Suites: `tests/kickoff-branch/worktree-route.sh` 7/7, `tests/services/forgejo-mcp.sh` t1–t11 39/39 (owner-leg UUIDs pasted at 804ac6edf), `tests/cf251-pr-endstate/surface.sh` X1–X5, `dev-mcp-fleet` (t10 green), agent-perms 24, card-runner registry 84/84, `rulesync generate --check` clean, `aislop ci --changes` 0/0. Pre-existing drift reds are enumerated in the ticket's DECISIONS ledger and are unchanged by this PR.

## Open questions

(All ten planning-phase questions were answered in the owner batched round 2026-12-11; none remain.)

## Friction

Check one to schedule a drift ticket (end-of-run round, owner's call):

- [ ] Ten enumerated known-HEAD test reds (playwright pin, P3 needle window, P9 live-branch compare, cf96-deploy counts, c8 plan-folder admit, c26 cf-196 structural pin, actual-budget 5-leg set, multi-repo HA pin, renovate image re-count 21, plus review-proven first-failures y1/y2, N7, K7, j9, H0) — one drift ticket sweep
- [ ] `pipeline-push-pr` stale clause: "PR-body.md/json authored by the ticket's docs lane, C08" — on the cf-251 lane the coordinator authors it; needs a one-line amend
- [ ] `tests/cf251-pr-endstate` X4 arm message says "both homes" while checking either — test-side wording note
- [ ] Tighter reconciler schedule (owner leg U-2) so the 15-min self-select window lands near-exact — owner scheduler act
- [ ] ToolHive hardening unused at 0.79.1: `audit`, `authzConfig` (Cedar), `rateLimiting` review; fleet OIDC posture for MCP ingress remains commented-out since 2026-09
- [ ] Renovate tracking for the forgejo-mcp image (v3.6.0/v3.7.0 tags have no published images — bumps must skip them)

## Standing legs

- AC9 post-sync fleet smoke (every pre-existing MCPServer Ready + filtered forgejo tiers answering on the modern envelope) is the Deployment-stage `agent-dev-deploy-pr` receipt — the operator bump touches the whole MCP fleet.

wekan-card: AD-251 · cf-251-feat-pr-support · card=83kfMKzd5BtohTnP3 · https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/83kfMKzd5BtohTnP3
