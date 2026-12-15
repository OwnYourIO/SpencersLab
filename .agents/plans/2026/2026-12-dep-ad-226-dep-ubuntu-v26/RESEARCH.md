# RESEARCH — AD-226: Renovate PR #80 "Update dependency ubuntu to v26"

Card: AD-226 (WeKan id 9xxQ3BQxeg9sgRr5m) · PR: https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/80 · branch `renovate/ubuntu-26.x` (head 8e879c17, base main 8f9be3fb at PR open; still open, mergeable, Renovate 44.181.5 per debug footer) · researched 2026-12-14 from worktree branch `ad-226-dep-ubuntu-v26` (main-based, clean).

**Recommendation: DO NOT MERGE — close PR #80, and (owner-confirmed) add a `github-runners` hold rule.** This dep is categorically inapplicable to this repo: the `runs-on:` labels it bumps are Forgejo runner-routing labels for the lab's self-hosted runner pool, not GitHub-hosted runner selectors. No runner advertises `ubuntu-26.04`; merging would strand every `.forgejo` CI job unschedulable. Full grounding below.

## What the dependency actually is

The Updates table lists `ubuntu` (sourceUrl `github.com/actions/runner-images`), type `github-runner`, major, `24.04 → 26.04` and `22.04 → 26.04`. This is NOT a Docker or chart pin: Renovate's `github-actions` manager reads `runs-on:` fields in workflow files and resolves them through the `github-runners` datasource. The diff touches **9 files / 17 lines** in `.forgejo/workflows/`: 16× `ubuntu-24.04` → `ubuntu-26.04` (aislop, build-charts ×4, build-containers ×4, push-argocd, push-coder-template ×3, push-mirrors, renovate, rulesync) and 1× `ubuntu-22.04` → `ubuntu-26.04` (builder-bootstrap). No other file classes matched (`.github_old/` is already `ubuntu-26.04` and out of scope — see precedent).

## Round 1 — external changelog source: none viable, and the fix is a hold, not a source rule

1. **The datasource is a static catalog, not a fetch.** Renovate's `github-runners` datasource (`lib/modules/datasource/github-runners/index.ts`, main branch) hardcodes the release list: `ubuntu: [{version:'26.04', releaseTimestamp: 2026-09-17}, {version:'26.04-arm', …}, {version:'24.04', …}, …]`. Release timestamps are manually specified in Renovate's code from GitHub's changelog announcements; there is no upstream release query to point at, and `sourceUrlSupport = 'package'` only pins the display URL (`github.com/actions/runner-images`).
2. **Even the generic release-notes path would find nothing.** actions/runner-images release tags are monthly image-update tags of the form `ubuntu26/20261207.23` — none of the four 45.28.5 matcher paths (`tag.endsWith(version)`, `r.tag === version`, `r.tag === 'v'+version`, `r.tag === gitRef`) bridges `ubuntu26/20261207.23` to version `26.04`. This is the wekan/cf-166 tag-vs-version class: no section at all, not even compare links. (Same structural-mismatch shape as AD-207's `unified-vulkan-N` vs `vN`, inverted.)
3. **Category error — the upstream doesn't describe anything this repo runs.** GitHub's `ubuntu-26.04` label is genuinely GA upstream (actions/runner-images issue #14747; image releases `ubuntu26/20261026.180`, `ubuntu26/20261207.23`; OS 26.04.1 LTS "Resolute Raccoon", kernel 7.0.0-azure, systemd 259), but it selects a **GitHub-hosted VM image**. This repo's workflows run on the lab's Forgejo instance, where `runs-on:` is label-based routing into the runner pool declared at `charts/forgejo-runner/values.yaml:177-182` (`ubuntu-latest`/`ubuntu-24.04`/`docker`/`node22` → `git.spencerslab.com/curatedforest/forgejo-runner:26.11.5`; `ubuntu-22.04` → `ghcr.io/catthehacker/ubuntu:act-22.04`). **No runner advertises `ubuntu-26.04`.** There is no upstream changelog that governs a label this repo defines for itself.
4. **Standing-policy check (add-without-asking):** the owner directive adds a `sourceUrl`/`changelogUrl` rule when a dep *has an upstream changelog source* the rule lacks. That precondition fails here on all three counts above — no source exists to link. The honest config improvement is the family's established pattern for inapplicable runner deps: a hold packageRule `{"matchDatasources": ["github-runners"], "enabled": false}` (precedent: cilium's renovate.json5 and openstack-k8s-operators-ci both disable `github-runners` updates for label-routing/compat reasons), plus closing PR #80. Since the standing policy does not cover this shape, it is recorded as open question OQ-1 for the coordinator, not applied unilaterally.
5. renovate.json has no `enabledManagers` restriction and no rule touching this dep (39 packageRules; the two ubuntu-adjacent rules — the alpine/helm hold and AD-221's `ghcr.io/catthehacker/ubuntu` changelogUrl rule — are docker-datasource deps, unaffected). The manager fires by default under `config:recommended`.

## Round 2 — version-change analysis, grounded in this repo

**Merge-as-is impact (the only thing PR #80 actually does):** it changes 17 `runs-on:` lines to a label no runner carries. Every job in the nine workflows would queue forever (Forgejo schedules by label match — the values.yaml comment law: "labels are how jobs route"). That is a total Forgejo CI stop: build-charts (the chart bump/publish lane), build-containers, builder-bootstrap, push-coder-template, push-argocd, push-mirrors, renovate, aislop, rulesync. **HIGH RISK, configuration-breaking in the scheduling sense — the one change class that needs configuration changes, and the PR makes none of them.**

**Test-suite collisions (merge would redden them):**
- `tests/services/forgejo-builder-bootstrap.sh` — PARADOX GUARD b2/bt1 requires builder-bootstrap's `runs-on` to be the public `ubuntu-22.04` label *exactly* (that lane mints the image the baked labels point at; a baked-family label is the re-entry paradox the suite is named for). The PR flips it to `ubuntu-26.04` → b2 red, and the bt1 mutation probe's `t.count('runs-on: ubuntu-22.04')` baseline breaks.
- `tests/coder/coder-template-push.sh:344,824` — w4/w10 require every push-coder-template job on `ubuntu-24.04` exactly. PR flips 3 lines → red.
- `tests/services/gpu-forgejo-runner.sh` / `dev-forgejo-runner.sh` pin the values.yaml label set (bounded edit set, `ubuntu-22.04` stable) — untouched by this PR, but any future label-set change must re-pin them (AD-214's count-re-pin lesson).

**What "ubuntu v26" would mean if the owner ever wants it for real (the honest path, NOT this PR):** rebuild `containers/forgejo-runner` on a `ghcr.io/catthehacker/ubuntu:act-26.04` base — verified present this round (GHCR manifest 200, digest `sha256:236e7ea23d16ad5a5cff06d8092a0586eba4e99c6dd75b4ca825ac843e9ad554`; the act-24.04 index digest `b61957198…` matches AD-221's recorded `b619571`, so the ledger reads consistently). That is a feat-scale project: re-audit the baked tool inventory (t6 law: git/git-lfs, jq, python3, node 20+24 tool caches, yq, docker CLI+buildx+compose, helm/cr/coder COPY --from stages), mint a new calendar tag, add/re-point labels in values.yaml, and re-pin workflow labels + all four suites in one coordinated change — never a Renovate label bump. Ubuntu 24.04→26.04 content deltas that would ride it: kernel 7.0, systemd 259, MySQL 8.0→8.4, PHP 8.3→8.5, Dovecot 2.3→2.4 (config-format change); the 24.04→26.04 upgrade channel only opened at 26.04.1 (Sept 2026). No security urgency argues for it now: the act-24.04 digest pin is already refreshed (AD-221 ruled SAFE TO MERGE, ~3.5 weeks of noble/security updates).

**Precedent footnote:** `.github_old/workflows/*` already carry `ubuntu-26.04` (fe2b7fec7, 2026-12-10, the GitHub-Actions retirement) — inert files that run nowhere; the repo has already absorbed "26.04" where it is harmless, and this PR is the live-side misfire of the same string.

**PR hygiene notes:** the single PR comment (2026-11-20) is Renovate's Edited/Blocked notification — it will not rebase ("custom changes will be lost"), so the PR is effectively frozen as-is. The body's "Some dependencies could not be looked up" warning is unrelated to ubuntu: the Dependency Dashboard (issue 92) attributes it to nuget lookups in `containers/audio-ad-detection` and an `open-webui` helm lookup.

## Contradictions / tensions

- Upstream fact vs repo fact: `ubuntu-26.04` is a real, stable GitHub runner label — and completely meaningless here. Any analysis that stops at "26.04 is GA upstream, safe" reaches the wrong verdict.
- The values.yaml comment law ("a 24.04-content image behind a 22.04 label would lie about its OS") cuts against the PR by its own repo's logic: the lab image IS act-24.04-content, so an `ubuntu-26.04` label on it would lie about the OS in the same way.
- AD-221's rule shows the repo does track catthehacker images — but as docker-datasource digest pins, the honest channel. The github-runner line is a parallel, inapplicable misread.

## Implications for planning

1. Deliverable to the coordinator: PR-comment findings recommending CLOSE (not merge), per the skill's "post findings, merge decision is human-owned" law.
2. If the owner agrees (OQ-1): add the `github-runners` hold packageRule to renovate.json + the tests/renovate count re-pin (39 → 40 rules; forgejo-renovate.sh count leg), validated via `global-renovate validate_config` with inline configContent (the AD-214 transfer friction applies).
3. If the owner wants real 26.04 content: separate feat ticket for the act-26.04 base migration (values.yaml + Dockerfile + suites + calver mint, one coordinated change).
4. No plan chunk should touch `.forgejo/workflows/` labels at all under this ticket.

## Open questions (recorded per owner directive — not asked live)

- **OQ-1** Close PR #80 and add a `matchDatasources:["github-runners"], enabled:false` hold rule? Best guess: yes (cilium/openstack precedent; labels are Forgejo routing, no runner carries 26.04). Impact: stops PR regeneration; zero CI behavior change. The standing add-without-asking policy does NOT cover this shape (no upstream changelog source exists), hence the ask.
- **OQ-2** Does the owner want a real 26.04 migration (act-26.04-based forgejo-runner rebuild)? Best guess: not now — no security urgency, digest pin current per AD-221. Impact: feat-scale project if yes.
- **OQ-3** builder-bootstrap's `ubuntu-22.04` label: keep forever as the paradox-guard's public label, even if a 26.04 migration lands? Best guess: keep (the lane must schedule before the baked image exists). Impact: any future label policy must exempt it.
- **OQ-4** Worth a repo note/AGENTS.md line that `.forgejo` `runs-on:` labels are lab-routing labels and github-runners dep updates are inapplicable? Best guess: yes, one line, rides the hold-rule change. Impact: prevents the next misfire PR.

## Sources

- [S1] PR #80 body + diff + comments via `readonly-forgejo` (get_pull_request_by_index / get_pull_request_diff / list comments): Updates table, 9-file/17-line diff, Renovate 44.181.5 debug footer, Edited/Blocked comment 2026-11-20.
- [S2] `charts/forgejo-runner/values.yaml:150-182` — label set + "labels are how jobs route" + OS-honesty comment law + "no renovate manager reads these lines".
- [S3] renovate.json (this worktree, main-based) — no enabledManagers, 39 packageRules, no github-runners rule; alpine/helm + AD-221 rules are docker-datasource.
- [S4] Renovate `lib/modules/datasource/github-runners/index.ts` (main, fetched): static hardcoded release catalog, manual releaseTimestamps (ubuntu 26.04 → 2026-09-17), sourceUrlSupport='package'.
- [S5] actions/runner-images: issues #13855/#14226/#14747 (26.04 beta → GA), releases `ubuntu26/20261026.180` + `ubuntu26/20261207.23` (tag family), Ubuntu2604-Readme (OS 26.04.1 LTS, kernel 7.0.0-azure, systemd 259).
- [S6] GHCR probe (anonymous token + manifest GET, this round): `catthehacker/ubuntu:act-26.04` → 200, `sha256:236e7ea2…`; `act-24.04` → 200, `sha256:b61957198…`.
- [S7] `tests/services/forgejo-builder-bootstrap.sh` (b2/bt1 paradox guard, lines 327-342, 1285-1287, 1439-1445), `tests/coder/coder-template-push.sh:343-345,824-825`, `tests/services/gpu-forgejo-runner.sh:266`, `tests/services/dev-forgejo-runner.sh:305-313` — label pins.
- [S8] Dependency Dashboard issue 92 — lookup-failure warning is nuget/open-webui, not ubuntu.
- [S9] fe2b7fec7 (2026-12-10, #208) — `.github_old` retire commit; its files already `ubuntu-26.04`, inert.
- [S10] Ubuntu 26.04 LTS release notes (documentation.ubuntu.com/release-notes/26.04, linuxteck, ubuntuhandbook): 26.04.1 first open point release, MySQL 8.4 / PHP 8.5 / Dovecot 2.4 config changes.
- [S11] cilium renovate.json5 + openstack-k8s-operators-ci renovate.json (web search) — `github-runners` disable precedent.
- [S12] AD-221 findings (`.agents/plans/2026/2026-12-cf-221-dep-ubuntu-act-24-04/`) — act-24.04 digest SAFE TO MERGE + the malformed-OCI-label changelog dead end (same upstream repo family).