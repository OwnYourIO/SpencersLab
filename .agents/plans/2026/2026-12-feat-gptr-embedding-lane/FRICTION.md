# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-20 · plan(C01/C04) · coord appended its pre-round QUESTIONS.md guess entries concurrently with the planner's fold of the batched-round answers — two entry sets for the same questions, the coord's guesses superseded (Q1/Q2/Q6) · resolution: planner left both per append-only law; coord re-statused its superseded entries in place (SUPERSEDED tokens) — ignored, ledger is consistent · ignored
- 2026-12-21 · dev(C01) · test-session hand-back note claimed test_flashnext_blast_radius.py needed no amendment (AD-388 allowance strips " & emb06" idempotently) — the allowance exists only on the GPU-side guard; the two gpu-ai guards have no AD-401 allowance and redden on the sanctioned delta · resolution: validation-at-fault routed silently back to the test session to add the gpu-ai allowances (92a757145) · fixed
- 2026-12-21 · dev(C01) · plan Commands line says `python -m pytest` but only `python3` exists on this machine · resolution: dev used python3 (identical semantics) — noted for the plan's Commands convention · open
- 2026-12-21 · dev(C02) · R1 research report /tmp/opencode/gptr-model-breakouts/RESEARCH-r1-nemochunk.md was GONE (session-scratched /tmp) — the card cites it · resolution: dev recovered the full LFS sha + serving config from the HF repo tree/resolve API and cross-checked against EXPLORE.md/RESEARCH.md (all matched) · fixed
- 2026-12-21 · dev(C03) · R2/R5 research reports deleted from /tmp (same session-scratched class as C02's R1) · resolution: proceeded on EXPLORE/RESEARCH/plan-text facts, all cross-consistent · fixed
- 2026-12-21 · dev(C04) · R4 research report /tmp/opencode/gptr-model-breakouts/RESEARCH-r4-flash-swift.md deleted from /tmp (same class) — the model's own config.json stood in for the MTP/spec facts · resolution: proceeded on EXPLORE/RESEARCH/plan/chunk facts, all cross-consistent · fixed
- 2026-12-21 · review(review-full) · stale "owner-unruled" Q4 wording at charts/llama-swap/values.yaml L879 (C02 review nit, unswept — Q4 IS ruled: defer) · resolution: none taken (coord cannot edit repo files); rides the friction follow-up for the owner's mode call · open
- 2026-12-21 · deploy(watcher) · list_workflow_runs prints "#<db-id> (run number N)" but get_workflow_run takes the DB id — the pair read inverted at first and named runs on a different sha · resolution: cross-check every get_workflow_run's Commit SHA against the head sha before counting a read · fixed
