# feat: global-forgejo — write tier renamed and exposed (AD-251 C05)

Follow-up to the merged AD-251 run (#260). Chunk C05, executed under the owner Deployment-round ruling 2026-12-12: "full rename, but it should be global-forgejo, not the other way round" + "Expose on ingress" + "UUIDs stand".

## What changes

- **Cluster (infra):** hivetools key `forgejo-admin` -> `global-forgejo` (renders MCPServer `mcp-global-forgejo`); the entry's `noIngress` opt-out dropped — the tier now rides the shared ingress at `/global-forgejo` (chart flag itself kept for future entries).
- **NetworkPolicy:** renamed `netpol-mcp-global-forgejo` (selector `toolhive-name=mcp-global-forgejo`) with a SECOND from-leg `{kube-system}` — required for the published path to work through the Traefik plane; LIVE-PROBED, not assumed (Traefik 3.7.19 in kube-system, non-hostNetwork). Belt, not boundary: the boundary is the mounted PAT's scopes (owner-minted "reasonable privs", new machine user).
- **Secret slots byte-unchanged (ruled split):** ExternalSecret objects, Secret names, custom-values keys and the three LOGIN UUIDs stay exactly as merged — the server renamed, the slots did not.
- **Client (.opencode/opencode.jsonc):** `admin-forgejo` gone; `global-forgejo` enabled -> https://mcp.infra.spencerslab.com/global-forgejo/mcp (oauth:false, no protocol key).
- **Docs in the same commits:** AGENTS.md MCP table + rules source + permissions.md cells/drift entry + mcp-servers.md recipe. Reach law as measured: the 13 wildcard-prefix roles reach it via their existing `global*` family allow; the coord family does NOT (its grants are per-server name globs — verdict cells pin DENY); no new permission row anywhere.

## Validation

Tests-first discipline: test_session pre-pinned the renamed shapes designed-red (013551f87), dev greens them (b63baa365): forgejo-mcp t1-t9/t11 (36 ok; t10 = known stale-local-main env-red), kickoff surface/worktree-route/script 7/7/8, cf251-pr-endstate 7/7, agent-perms 24, standalone 12, hivetools toml 16, coord-inwork 9, dev-mcp-fleet bar the known t7; renders prove /global-forgejo present + /forgejo-admin absent + two netpol from-legs + UUID resolution; rulesync --check clean; aislop 0/0; zero permission rows moved.

## Open questions

(none — C05 rulings all answered by the owner in-session 2026-12-12)

## Friction (drift-round boxes, owner's call)

- [ ] Known-HEAD drift reds sweep (numbered TEN + review-proven sets + the NEW env-red class: forgejo-mcp t10 baselines the stale LOCAL main ref — re-pin to origin/main)
- [ ] "admin* deny is posture" wording is false fleet-wide (admin-dev-kubernetes + admin-home-wuulf-budget are real) — fix permissions.md:406 + chunk wording
- [ ] charts/hivetools/generic-mcp-ingress.yaml comment still says write tiers stay in-cluster (now contradicted by owner-exposed global-forgejo)
- [ ] custom-values/infra header wording: "…makes the admin server unable to write" should name the READ tier
- [ ] pipeline-push-pr:128 stale "authored by the ticket's docs lane, C08" clause (coordinator authors on this lane)
- [ ] tests X4 arm message "both homes" while checking either; m4 refusal-string wording + orphan line break
- [ ] Tighter reconciler schedule (owner leg U-2) for the 15-min self-select window — owner scheduler act
- [ ] ToolHive hardening unused at 0.79.1 (audit/authzConfig/rateLimiting); fleet OIDC posture still commented since 2026-09
- [ ] Renovate tracking for the forgejo-mcp image (v3.6.0/v3.7.0 have no published images — bumps must skip them)
- [ ] Record the minted global-forgejo PAT's actual scopes in AGENTS.md (the boundary claim rests on them) — candidate AC9 leg

## Standing legs

- AC9 fleet smoke AFTER this merge + ArgoCD sync: every pre-existing MCPServer Ready + forgejo tiers answering on the modern envelope; the receipt also reads back the live forgejo pod state (currently CrashLoop/CreateContainerConfigError while owner sorts secrets) and the PAT scope set.

wekan-card: AD-251 · cf-251-feat-pr-support · card=83kfMKzd5BtohTnP3 · https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/83kfMKzd5BtohTnP3
