# AD-478 F04 — Loop-governance record + final parity sweep

## LoopFingerprint rotation — owner re-approval leg

The base run edited the byte-frozen `.agents/loops/renovate-followup.md`
loop cite without an explicit owner ruling. AD-479 had Q7 for the
equivalent edit; AD-478 did not. The body edit rotated the loop's
sha256 `loopFingerprint`: a fingerprint-mismatched task sits
`loopApproval: "outdated"` with `enabled` forced false until the owner
re-approves it.

**This is an owner re-approval leg.** The owner must re-approve the
rotated loopFingerprint before any scheduled surface goes live. No
schedule is live — the loop file ships `enabled: false` and its model
row remains the Q11 placeholder — and no schedule is claimed live by
this record or by F04. This chunk makes no edit to
`.agents/loops/renovate-followup.md`; the file is byte-unchanged by
this chunk (verified by `tests/fusion-parity/surface.sh` p2 against
the fusion-replan base). No further edit to the loop file is made
here. The loop file's own owner-legs comment (lines 30–37) states the
same law; this record exists so the rotation is not lost with it.

The owner leg, in order:

1. Re-approve the rotated `loopFingerprint` for the
   `renovate-followup` OpenChamber task (the task lands DISABLED
   until this approval).
2. Only then create/enable the task from the loop frontmatter —
   single-scheduler is owner-enforced: never two enabled scheduled
   surfaces at once.
3. Name the runner model for the placeholder row (owner-ruled
   literal, AD-296 Q11) — no agent fills it in.

## Parity sweep

## Sweep results (F04 dev, 2026-12-24)

- `bash tests/fusion-parity/surface.sh` — PASS (4 ok: p1 record, p2 loop
  byte-freeze vs fusion-replan base, p3 host-leak/old-name, p4 firewall census).
- `rulesync generate` — up to date; second run no-op (only F04's own two
  ticket-folder files dirty); `rulesync generate --check` — PASS.
- Flat-shape proof — all 18 `agents*` + 6 `boards*` + 5 `cicd*` homes have
  frontmatter `name:` == directory name, generated twins present for the
  rulesync trees; live `/skill` loads verified for `boards-pickup` and
  `cicd-helm-chart-creation` (the `agents-role-coord` load was
  permission-rejected in this session — recorded as an open question, not
  a shape finding; the frontmatter/twin census covers the name).
- Firewall deny-row census — `fusion-parity` p4 + `tests/agent-perms`
  A26: 10 roles, 18 sources, every source denies every `agents-role-*`
  except its own.
- Host-leak grep — empty on `.rulesync/skills/boards*` and
  `.rulesync/skills/agents*` (p3). Non-empty only where already owned:
  `.opencode/opencode.jsonc` literals (C10, deferred post-merge by owner
  instruction) and `skills/wekan/*` mirror literals (C07 mirror, verbatim
  carry; the plan Commands census scopes them to their owning chunks).
- Affected suites — PASS: boards-split (9), agents-md (5), agent-perms
  (28), agent-narratives (19), cicd (5), wekan (4), gitattributes (4),
  nested-discovery (4), agents-rename (4), agents-role-rename (5),
  agent-body-shape (5), fusion-governance (3), third-party-ci-cd (3),
  opencode-global (3), ad-478-audit (5), standalone-agents (11),
  agent-deploy (11), agent-dep-mgr (7), agent-explore (8), agent-board
  (12), agent-board-coord/agents-md (14), agent-board-coord/rulesync-surface
  (27), card-runner-defaults (4), fusion-parity (4); wekan-mcp 15/17 and
  wekan-board-provision 4/6 (reds below).
- `node --test tests/opencode/*.test.ts` — 576 pass / 2 fail, matching
  the C13 hand-off (576/2) and inside the AUDIT §8 baseline (564/10).
  The two fails are pre-existing (below).

Baseline-red dispositions (pre-existing, named, never newly broken by F04):

| Red | Disposition |
|---|---|
| `pipeline-models` M1 | Pre-AD-478 (AUDIT §8; `test_results.json` baseline_pre_existing_reds). Owning: cf-178/cf-205 routes work, not F01–F03. |
| `pipeline-push-pr` P8 | Designed-red until C05 (test header, fusion base); still red at fusion base. Owning: C05. |
| `pipeline-gates` t7/t14 + `agent-board-coord/gate.sh` t14 | Scope-census admit list anchored pre-AD-478 flags the F03 `cicd-placement-law` generated twin (and, in t7's child, the ticket folder). Pre-existing mechanism (C08 hand-off already recorded gate t14 red). Owning: F03 scope-admit (test-side) — reported, not fixed here. |
| `wekan-mcp/board-context` t1 (+ `create-card-position` t18 via nesting) | Stale OQ7 pin vs the AD-383 Q8 converged `readonly*` read allow on `agent-board`. Pre-existing at fusion base. Owning: tests/wekan-mcp re-pin, not F01–F03 code. |
| `wekan-board-provision` ad-377-restructure R1, apply-readback a1 | Live-board reds, AUDIT §8 baseline (AD-377/AD-376). Not AD-478. |
| `node --test` b11 + AD-351 re-point doctrine | Pre-existing: b11 in AUDIT §8 baseline (10); re-point fail present at C13 hand-off (576/2). Owning: C09/C01-era doctrine tests, not F01–F03. |
| `skills/wekan/*` + `.opencode/opencode.jsonc` host literals | C07 mirror carry (verbatim) and C10 deferred post-merge respectively. |

Review-full is a separate review session (chunk AC3); F04 dev does not
self-approve it. No fix was made for any red above — all land back in
their owning chunks/tickets via the F04 RESULT.
