# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- (no entries yet — planning session 2026-12-11 hit no blocking friction; the OCI dependency build and local render both succeeded on first try)
- 2026-12-17 coord+explore (open): RUN SUPERSEDED blocked the explore scout's EXPLORE.md write — the registry row for card cZgg84FM42JmhrbEv read dead (last-seen stale across the session interruption) with the prior Dec-11 generation superseded. Resolution: coord ran the one sanctioned question, owner answered YES, coord re-registered fresh (setId dc4c3bdb, takeover in STATE.json kickoff.claim), scout retried and landed.
- 2026-12-17 coord (ignored): post-plan Priority stamp degraded — the dev-boards set_card_custom_field schema takes strings only and its own contract says number fields want raw REST (no agent credential); unset Priority already selects the default class, so the stamp was visibility-only and is skipped.
- 2026-12-17 plan (open): missing `curatedforest` helm repo entry in the agent env breaks every umbrella dependency build since PR #260 (scripts/forgejo-helm-repo-add.sh covers charts/*/ only, never the umbrellas). Resolution: `helm repo add curatedforest https://git.spencerslab.com/api/packages/curatedforest/helm` recorded in the plan's Commands.
- 2026-12-17 plan (open): services/proxy-local/prod/Chart.lock skew (external-dns 1.24.0 pin vs 1.23.0 lock, renovate 0b36e51f9) makes tests/services/infra-forgejo.sh red at HEAD for every branch. Resolution: criterion 5 made baseline-relative; heal deferred to a follow-up card (open question 5).
- 2026-12-17 plan (open): tests/services/forgejo-lfs.sh t11 reddens any custom-values/infra change on an open branch by construction (fork-base diff outside its admitted set). Resolution: excluded from C01's gates; remedy (admit line, cf-178 C03 precedent) named; self-heals on landing.
