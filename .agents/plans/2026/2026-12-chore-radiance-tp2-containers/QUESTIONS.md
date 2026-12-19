# QUESTIONS.md — AD-350 question ledger (coord-written; append-only)

Numbering note (2026-12-19, plan-side edit delegated by coord at replan; coord mirrors):
plan OQn ↔ ledger Qn where they are twins — OQ1↔Q1, OQ2↔Q2, OQ3↔Q3, OQ5↔Q5.
OQ4 (fleet-wide vs per-lane version) has NO ledger twin: it settled fleet-side via
Renovate #371 and lives only in the plan + DECISIONS coord entries. Q4 is a scope
directive, not a plan question (no OQ twin).

## Q1 — which pod does "flash tp2" name?  [owner disambiguation, batched plan round]
- Context: the live flash pod is flash-TP1 (W7900 — matches the card's load-log quote); the flash TP2 lanes are fn/i4r/long-context (parked). Scout + research both flag the ambiguity.
- Options: (a) live flash-TP1 pod gets the 2.10.1+MTP bump [best guess — the W7900 evidence points there]; (b) a parked flash TP2 lane; (c) both.
- Taken: (a) as best guess until answered.

## Q2 — meaning of "28 GB system memory" for swift-tp2?  [owner disambiguation, batched plan round]
- Context: swift-tp2 runs a 40Gi request / ~47Gi actual; owner says "move to 2.9.0 with 28 GB system memory".
- Options: (a) lower the request to 28Gi; (b) a different budget surface (limit vs request vs a new env); (c) typo / stale figure.
- Taken: no change taken — planner anchors on current 40Gi/60Gi band, flagged.

## Q3 — does the owner expect 2.10.1 to improve load speed?  [research-answered, confirm at plan round]
- Evidence: load path (`core/engine_load.cpp`, directio) byte-identical 2.9.0→2.10.1 — the version bump will NOT fix the 0.4–0.5 GB/s load; the investigation stays on the ops/analysis leg (cache/IO-path, ngram placement, Grafana history).
- Taken: plan treats the bump as MTP/kernel-refresh only; load-rate finding rides live evidence.

## Q4 — memory inventory / ngram-to-RAM / KV-ceiling expansion  [owner in-session, recorded on card]
- Not a question: owner directive consumed as scope (card comment BkroCx6B7tjCfW6sg). Planner sizes it; research finding: version bump is not a RAM remedy, KV floor rises 32768→49152 with VRAM auto-sizing at boot.

## Q5 — "make the swift tp2 pod run radiance 2.10.0 actually"  [owner in-session directive, post-C02]
- Facts: FINDINGS.md §anchor reports the live fleet already runs swift-tp2 on 2.10.0 at investigation time; repo pin on main is 2.10.1 fleet-wide (Renovate #371); per-lane image override rejected (D39-A, no precedent in 9 releases).
- Options: (a) the pod is already on 2.10.0 — verify live and record as satisfied (no repo change); (b) the pin should read 2.10.0 (would downgrade flash-tp1 fleet-wide — contradicts the card's own 2.10.1+MTP ask); (c) a per-lane override to hold swift-tp2 at 2.10.0 while flash rides 2.10.1 (D39-A rejected shape — needs an explicit owner ruling to revive).
- Taken: new chunk C03 verifies the live pod state first; (a) is the best guess; C03 records the verdict and any residue rides this ledger.
- Taken (C03 dev, 2026-12-18): verdict SATISFIED at read time — pod + Deployment spec gen 19 both run 2.10.0 (commit 4837092c3, FINDINGS §7 + receipt). RESIDUE — durable-shape ruling is the owner's: the live 2.10.0 is git-unbacked (last-applied reads 2.10.1; next gpu sync reverts); options (a) revive per-lane override [owner ruling against D39-A] or (b) fleet-wide downgrade [contradicts the card's flash-tp1 2.10.1+MTP ask]. Posted on the card (XxPutQC3x9r74Gegu) + rides the PR boxes.
- Taken (owner, in-session): **option (a) ruled** — implement the per-lane override pinning swift-tp2 at 2.10.0 (explicit owner ruling against D39-A); flash-tp1 keeps main's fleet-wide 2.10.1. Resolves to chunk C04; Q5 closed.
- 2026-12-19 plan (replan grounding read, `readonly-gpu-kubernetes`): (a) CONFIRMED at read time — pod `gpu-radiance-swift-tp2-755846c8-kk6pk` and the Deployment spec both run 2.10.0 (flash-tp1 on 2.10.1). Residue recorded for C03: the state is not git-backed (main pin = fleet 2.10.1 via #371), so the next gpu sync reverts it; the git-durable question rides C03 as NEEDS_INFO with options (b)/(c) above.