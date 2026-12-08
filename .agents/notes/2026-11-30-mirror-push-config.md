# Mirror-push fan-out — instance configuration runbook

Owner-facing schema and posture truth for the repository mirror fan-out
(cf-159 C11, D41/D42 — the argocd-sync R8 structure with the name family
swapped): which Actions keys to set, in what format, and what each
configuration state does. The scripts and workflows carry zero repo
mappings — this file is the sole home of the live destination URLs.

## 1. What this fan is

`main-sync.yaml`'s unguarded `push-mirrors` call job runs
`.forgejo/workflows/push-mirrors.yaml` (every role fires since the owner
ruling 2026-12-04 — §8). Its "resolve mirror pairs" filter
step selects the `MIRROR_PUSH_*` key family out of the delivered
vars+secrets context dumps into a 0600 pairs file, and
`scripts/mirror-push.sh` validates that file, pushes the event HEAD (or
the resolved `_SOURCE` tip — §9) onto `refs/heads/<branch>` plain (never
force) to every delivered destination, and aggregates: red iff any leg
refused. The job is fleet-blind: adding or retiring a destination never
touches the repo.

## 2. Instance config

Per destination, create the key SET **instance-side on the instance that
should ship content** (every role fires the fan since the owner
ruling 2026-12-04 — §8; an instance with no keys simply skips green):

| Name | Surface | Meaning |
| --- | --- | --- |
| `ROLE` | var | comma list, e.g. `prod` or `dev,prod`; the work and sync jobs guard on it — the mirror fan itself fires on every role since the owner ruling 2026-12-04 (§8) |
| `DEBUG` | var | `true`/unset; the family debug-dump toggle — **not consumed by push-mirrors today**, listed for family completeness |
| `MIRROR_PUSH_<NAME>_TARGET` | var | **two forms** (owner ruling 2026-12-07, "just use `_TARGET`"): (1) a value carrying `://` is the external repo URL — `https://` only, no `@` userinfo, no query, no whitespace (the script injects credentials after the scheme; a pasted stray space dies illegibly in curl); a trailing `/` is trimmed. (2) a scheme-less `refs/heads/<branch>` ref or DNS-safe branch name (`main`, `ship-main`) is the SAME-REPO destination ref — the ship spelled on `_TARGET` (§9). Anything else (`host/repo`, `example.com/x`, `Main`, `a_b`) is **ambiguous, config-RED** — the parser never guesses host-vs-ref; spell the URL with its scheme or use the ref form |
| `MIRROR_PUSH_<NAME>_TOKEN` | secret | the write PAT used with the `x-access-token` identity; **mandatory on an external `_TARGET` leg, OPTIONAL on a same-repo leg** — absent means the leg pushes via the checkout's own origin credential (owner ruling 2026-12-06, §9) |
| `MIRROR_PUSH_<NAME>_BRANCH` | var (optional) | the external destination branch; **unset defaults to `upstream`** on an external leg (the D41 content-branch value). Alone with NO `_TARGET` it is the same-repo **ALIAS** of the owner ruling 2026-12-04 — kept for instances configured under that ruling; `TARGET=refs/heads/<branch>` is the primary spelling, and a `_BRANCH` beside a same-repo `_TARGET` is config-RED |
| `MIRROR_PUSH_<NAME>_SOURCE` | var (optional) | a branch NAME of THIS repository whose TIP the leg pushes instead of the event HEAD (§9): legal only on a same-repo leg (ref-form `_TARGET` or the alias), never on an external leg, never without a destination, never equal to the destination branch, and DNS-shaped (lowercase alnum runs joined by single hyphens); a violation names the destination RED, config exit 2 |

`<NAME>` is an UPPER_SNAKE segment (`PROXY_BACKUP`, `DEV`, `PROD` — any
name works); the destination's display name is the lowercased, hyphenated
form (`PROXY_BACKUP` → `proxy-backup`, and that is what audit lines and
the `select` list use). Scope wording is deliberately agnostic until the
owner rules (D36/OQ-C11-b): never create a same-named twin at the other
scope — a twin resolves first and shadows the intended value silently.
The ArgoCD pair keys ride the org Actions scope by the 2026-11-23 owner
ruling; cited as comparison only, not a ruling for these keys.
Collision law: the filter merges the vars dump first and the secrets dump
last, so a secret named identically to a var wins.

## 3. Worked example (the current live destinations)

As key sets:

```
MIRROR_PUSH_DEV_TARGET         (var)    https://git.scifi.farm/CuratedForest/SpencersLab.git
MIRROR_PUSH_DEV_TOKEN          (secret) <dev write PAT>
MIRROR_PUSH_PROXY_BACKUP_TARGET (var)   https://git.scifi.farm/CuratedForest/Proxy-Backup.git
MIRROR_PUSH_PROXY_BACKUP_TOKEN (secret) <proxy-backup write PAT>
MIRROR_PUSH_GITHUB_TARGET      (var)    https://github.com/OwnYourIO/SpencersLab.git
MIRROR_PUSH_GITHUB_TOKEN       (secret) <write PAT — same value as the standing PUSH_TOKEN_GH>
MIRROR_PUSH_GITHUB_BRANCH      (var)    main
```

The DEV and PROXY_BACKUP `_BRANCH` keys stay unset, so both push
`HEAD:refs/heads/upstream`. The GitHub twin (D43 — the direct push moved
into this fan) is the ONE destination that overrides that default:
`MIRROR_PUSH_GITHUB_BRANCH=main` is REQUIRED. A github triple WITHOUT
`_BRANCH` is valid config the validator deliberately does not reject
(D41's default law), and it pushes a new `upstream` BRANCH onto the
twin — a silent surprise, not a red. Mint checklist line (OQ-C12-a):
all three keys, main included. A `MIRROR_PUSH_PROD_TARGET`-shaped name
is equally valid — the segment is arbitrary, which is exactly what makes
the fan fleet-blind.

## 4. Key-triple law

A destination exists when its `_TARGET` **or** its `_BRANCH` carries a
value (owner ruling D41: "Fail red" on broken shapes). `_TARGET` is
TWO-FORM since the owner ruling 2026-12-07 (§2): a value carrying `://`
is the external destination with the optional `_BRANCH` leg (default
`upstream`) and its `_TOKEN` is MANDATORY; a scheme-less
`refs/heads/<branch>` ref or DNS-safe branch name is the same-repo
destination spelled on `_TARGET` — the primary ship form (§9); anything
else is **ambiguous, config-RED** (the parser never guesses host-vs-ref,
so `host/repo`-shaped values die naming the fix). A non-empty `_BRANCH`
WITHOUT a `_TARGET` remains the same-repo **ALIAS** of the owner ruling
2026-12-04 (kept — live instances since then); a `_BRANCH` beside a
same-repo `_TARGET` contradicts the ref and is RED. On any same-repo leg
`_TOKEN` is OPTIONAL (owner ruling 2026-12-06): with a PAT the leg pushes
the composed `x-access-token` URL, without one it pushes plain through the
checkout's own origin credential. The half pairs are config **RED**:
external TARGET without TOKEN, TOKEN without a TARGET or BRANCH — plus the
all-empty residue of a one-sided key delete.
Create each key set together. On the external (`_TARGET`) shape the
required side is the TOKEN and `BRANCH` the optional one — with the one
REQUIRED-by-effect exception: the GitHub twin's
`MIRROR_PUSH_GITHUB_BRANCH=main` (§3; OQ-C12-a — a branchless github
triple is valid config and silently lands a new `upstream` branch on the
twin, the edge the validator intentionally does not extend to). This
re-keys the old join-key premise: there is no name-match step left, the
aspect suffix IS the link.

## 5. Postures (what each configuration state does)

| State | Behavior |
| --- | --- |
| no keys / empty pairs file / missing file / TOKEN-only residue | ONE `::warning::` naming the `MIRROR_PUSH_*_TARGET` and `MIRROR_PUSH_*_BRANCH` families, exit 0 GREEN — the designed not-configured state; the missing-file half is ruled warn-green (the filter runs earlier in the same job, so a broken filter reddens the job before the fan ever sees it) |
| half pair (TARGET without TOKEN, TOKEN without a TARGET or BRANCH, all-empty residue) | the run DIES, exit 2, naming the offending **segments** — validation gates the whole fleet, healthy legs do not push while a sibling is half-configured (both directions, D41(2)) |
| same-repo leg — `TARGET=refs/heads/<branch>` / DNS-safe branch name (primary, §9) or the `BRANCH`-only ALIAS (§8) | pushes HEAD (or the resolved SOURCE tip) onto the destination ref — via the composed PAT URL when a TOKEN is set, via the checkout's own origin credential when not (owner ruling 2026-12-06); a TOKEN-bearing same-repo leg of a runner that delivers no repository context names itself config RED before any push; a `_BRANCH` beside a same-repo `_TARGET` is RED |
| ambiguous `_TARGET` (scheme-less, not a `refs/heads/…` ref, not a DNS-safe name — e.g. `host/repo`, `example.com`, `Main`) | config RED exit 2 naming the segment and the ambiguity class — the fan never guesses between a host and a ref (owner ruling 2026-12-07) |
| malformed key segment or malformed value (non-https URL, `@`/`?` in URL, whitespace in URL or BRANCH) | RED, exit 2 — raw KEYS are named, values and url text never are |
| corrupt pairs file | RED naming the path and class (an engine surprise, never the warn lane) |
| refused non-fast-forward | `result=refused` loud per leg, ALL destinations still attempted, job RED; the target is NEVER moved by force (D15) |
| all ok | per-leg `result=ok` / `result=up-to-date` (calm green) audit lines + one summary, GREEN |

## 6. Add or remove a destination

Instance config only — add (or remove) the whole key set, zero code,
zero YAML; the fan picks the new set up on the next fire (or a
`push-mirrors.yaml` workflow_dispatch run with the `select` input to hit
one destination only). **Retiring means removing the whole set
together**: for a `_TARGET` leg deleting only `_TOKEN` (or leaving an
orphan `_BRANCH`) makes the whole fan go half-pair RED, not just that
leg. For a BRANCH-only triple (§8) the twist of owner ruling 2026-12-06
is in which partial deletes do what: removing only `_TOKEN` does NOT
stop the destination — it silently re-routes it onto the checkout
credential (the audit line reads `credential=checkout`); removing only
`_BRANCH` strands a `_TOKEN` (the §4 half-pair RED that stops the
fleet) or a `_SOURCE` (unconfigured residue). Retire BRANCH together
with its TOKEN/SOURCE companions.

## 7. Owner mint inventory and sequencing

- **Create the key sets from §3 BEFORE re-merging** (OQ-C11-a/OQ-C12-a,
  one window): the dev pair, the proxy-backup pair once its PAT exists,
  and the D43 github triple **with `MIRROR_PUSH_GITHUB_BRANCH=main`**.
  Between the merge and the keys existing the fan warn-greens with the
  one no-mirror-destinations warning and the mirrors lag — visible, by
  design, never red; creating the keys first closes that window entirely.
- The proxy-backup write PAT is the **still-pending D16 mint**. Until it
  is minted, create NO `MIRROR_PUSH_PROXY_BACKUP_*` keys at all — the
  half-pair posture above reddens the fan, so a TARGET-only leg is worse
  than no leg; the dev mirror pushes green on its own complete pair.
- **DO NOT DELETE the standing `PUSH_URL_GH`/`PUSH_TOKEN_GH` pair**
  (D44(6)): what D43 retired is main-sync's *use* of them — `build-charts`
  (the GitHub Releases publish) and `build-containers` still consume both
  keys, and deleting them would break those lanes. The github `_TOKEN`
  may carry the same PAT value.
- Hygiene: the old pre-C11 mirror config — the C10 record blobs and the
  dev/proxy-backup `PUSH_URL_*`/`PUSH_TOKEN_*` placements — has no
  readers once the key sets land, deletable at the owner's convenience;
  the GH pair of the bullet above is the named exception.
- Dropped-gate truth (D43/D44(4)): the sync fan-out no longer waits for
  the GitHub push — the D59 ordering gate was retired by owner ruling
  ("Drop the gate entirely") and only the builder wait remains. The
  stale window is one fan and self-heals: every next push re-syncs, and
  both the mirror and argocd fans keep their standalone dispatch hatches
  to replay either side by hand. A red mirror leg shows in the very run
  whose syncs raced it — visibility substitutes for the dropped gate.

## 8. Owner ruling 2026-12-04 — role-agnostic fan and the BRANCH-only triple

Owner ruling, verbatim: "push repository mirrors is being skipped
because it's ROLE=dev. It should skip without error if there are no keys
provided. Additionally, support pushing to another branch on the same
repo by only setting the _BRANCH value — that'll allow the dev instance
to ship upstream->main."

What changed:

- **Role-agnostic fire.** The ROLE guard is gone from `push-mirrors.yaml`
  and from the `main-sync.yaml` call job (belt and hop both open). Every
  role fires the fan on every main push.
- **Skip-green without keys.** An instance with no mirror keys is the
  unconfigured fleet: the script's ONE `::warning::` line names both key
  families, exits 0, and the next fire covers it. No keys, no error —
  the warning is the visible record, never a red.
- **BRANCH-only triple.** `MIRROR_PUSH_<NAME>_BRANCH=ship-main` plus
  `MIRROR_PUSH_<NAME>_TOKEN=<write PAT>`, and NO `_TARGET` key, means:
  ship this repository's HEAD to the branch `ship-main` on THIS
  repository. (The TOKEN shown here became optional for this shape under
  owner ruling 2026-12-06 — §9. The PRIMARY spelling since owner ruling
  2026-12-07 is `MIRROR_PUSH_<NAME>_TARGET=refs/heads/ship-main`; this
  BRANCH-only shape lives on as the ALIAS for instances configured under
  the ruling quoted above.) The destination is derived at push time from the runner's
  own context (`GITHUB_SERVER_URL`/`GITHUB_REPOSITORY`, `FORGEJO_*`
  fallback) — no URL ever enters the repo, so fleet-blindness holds.
  This is the shape that lets the dev instance ship upstream->main.
- **No ping-pong.** `main-sync` fired on `main` only until owner ruling
  2026-12-06 widened the trigger to `main` and `upstream` (§9). A
  BRANCH-only leg onto any other branch cannot re-trigger the fan. A
  BRANCH-only leg with `BRANCH=main` targeting the same repository is a
  plain up-to-date no-op at worst — the calm green, not a loop.
- **Prod posture unchanged.** An instance that already carries complete
  key triples (the §3 example) behaves exactly as before: same
  destinations, same branches, same pair-integrity law (§4). The prod
  instance keeps its keys and its pushes; only the never-firing dev-role
  class died.

**Gotchas (live-observed 2026-12-05, dev fan run 123)**

- **Reversed prefix.** `PUSH_MIRROR_<NAME>_BRANCH` never matches the grammar.
  The keys are `MIRROR_PUSH_<NAME>_<ASPECT>` (`_TARGET`, `_TOKEN`, `_BRANCH`).
  A reversed name matches no aspect suffix, so the filter and the validator both
  skip it silently — it is not even reported as a malformed key, and the fan
  reads that destination as absent.
- **A stray `_TARGET` outranks a clean repo scope.** `resolve mirror pairs`
  serialises `toJSON(vars)`, and that map already carries every delivered
  scope merged: repo, org, and instance-global Actions variables. One leftover
  `MIRROR_PUSH_<NAME>_TARGET` in ANY of them reaches the validator and reddens
  the whole fan at pair integrity (§4's TARGET-without-TOKEN half pair) even
  when the repo scope looks complete. The violation line names the segment and
  withholds the value, and it never names the scope the key arrived from, so the
  hunt walks all three.
- **`_TOKEN` is mandatory only on the external shape.** A `_TARGET` leg
  without its PAT is the §4 half-pair RED. A same-repo BRANCH-only leg
  may carry no TOKEN at all (owner ruling 2026-12-06, §9): it then pushes
  through the job's own checkout credential — no secret, no
  repository-context requirement. With a TOKEN it keeps the composed
  x-access-token URL and the context rule. TOKEN-only residue remains the
  one arrangement that reads as unconfigured; BRANCH plus TOKEN, no
  TARGET, is the same-repo destination.
- **A `_SOURCE` key is not a leg.** It rides a BRANCH-only triple (§9): in a
  configured fleet, `_SOURCE` with a `_TARGET`, without a `_BRANCH`, equal to
  `_BRANCH`, or off the DNS-shaped grammar names the destination config-RED;
  in an otherwise-empty delivery it matches no leg and the fan warn-greens
  like the TOKEN-only residue.

## 9. Owner ruling 2026-12-06 — the env-var upstream→main ship (dev instance)

Owner ruling, verbatim: "I don't want mirror upstream [as a new workflow],
I want to use push-mirrors and modify it so that it'll do what we want
with env vars." No new lane file: the ship rides the §8 same-repo triple,
driven purely by instance keys, and `main-sync.yaml`'s push trigger widened
to `main` AND `upstream` as the trigger arm.

**What fires it.** The dev instance's repository carries an `upstream`
branch fed from upstream's main (instance-side delivery, outside this
fan). A push to `upstream` fires the whole fan at the upstream tip — the
event sha IS that tip. A repository without an `upstream` branch (prod)
never sees the second arm: zero behavior change there. The fire is cheap
on dev: the containers lane's dev-role collapse answers it with the one
`["none"]` sentinel whatever the tree carries, the chart builder is
prod-guarded inside its lane, the coder lane does real work only when
upstream actually moved a template on its per-object ledger (a ledger
miss is the sentinel green), and the ArgoCD fan-out refuses the fire at
its own roster gate — `allowed_refs`
carries `refs/heads/main` alone, so an event on the upstream ref exits
green with ZERO API calls (no workflow-side carve-out was needed; the
roster gate IS the carve-out). The ship's own push onto main fires the
follow-on main fan, and that one carries the sync and the builders at the
shipped state.

**The ship keys (instance-side, on the dev instance)** — a same-repo
TARGET leg, ONE var and **no secret at all** (owner ruling 2026-12-07,
"just use `_TARGET`"):

```
MIRROR_PUSH_MAIN_TARGET  (var)     refs/heads/main
MIRROR_PUSH_MAIN_SOURCE  (var, optional)  upstream
```

The DNS short form `MIRROR_PUSH_MAIN_TARGET=main` is equivalent
(§2 two-form law). The pre-2026-12-07 alias
(`MIRROR_PUSH_MAIN_BRANCH=main`, no `_TARGET`) still works unchanged for
instances configured under the owner ruling 2026-12-04.

The job's checkout credential writes its own repository — fleet-proven
in-lane: build-charts' per-object credit job pushes main with a plain
`git push origin HEAD:refs/heads/main` and its comment states the fact
verbatim ("No secret reference: the checkout's automatic same-repo
credential pushes main"), and `scripts/forgejo-tag-state.sh` mints
every lane's ledger tags through `git push -q origin refs/tags/…`,
likewise secret-free. The ship leg rides the same mechanism, and its
audit line reads `credential=checkout`; a leg that does carry
`MIRROR_PUSH_MAIN_TOKEN` keeps the composed `x-access-token` URL path
and reads `credential=token` — both paths ship. *Caveat:* if a future
ship fire dies at the push with a permission-denied / protected-branch
refusal, the instance scopes task tokens read-only for that branch —
dev's branch protection is instance configuration this repo cannot see
— and the fix is to add `MIRROR_PUSH_MAIN_TOKEN` (the PAT path stays
fully supported).

- **Without `_SOURCE` (the calm recipe).** The `upstream` push lands the
  ship through the plain same-repo TARGET leg: HEAD already is the upstream
  tip, so `refs/heads/main` fast-forwards onto it with the D41 event-sha
  push law — no knob needed. Every other fire is calm: a main-event leg
  pushes main onto main (the up-to-date no-op), and a dispatch replays
  whatever ref it fired on.
- **With `_SOURCE=upstream` (dispatch replay).** The leg resolves
  `origin/upstream` through a targeted fetch and pushes THAT sha instead
  of HEAD. This is what lets a `workflow_dispatch` fired on main replay a
  refused ship after the divergence was resolved: the event sha (main's
  tip) is not the source then — `_SOURCE` is. The cost: while main
  carries dev-only commits ahead of `upstream`, EVERY fire — main fires
  included — attempts `upstream tip → main`, reads the loud refusal, and
  reddens the mirror job until the ship lands again. Choose `_SOURCE`
  only when that standing alarm and the dispatch replay are both wanted.

**Divergence semantics.** Every ship push is plain, never force. When
main carries commits `upstream` does not (dev-only work), the fast-forward
is refused: the leg audits `result=refused`, the target does not move,
the remaining legs still run (attempt-ALL, §5), and the job is RED with
the mirror honestly stuck — never silently skipped. Reconciliation
(merge upstream into main, or retire the ship and remove the whole key
set together, §6) is human-owned, like everything past a refusal.

**After the ship.** The FF onto main is itself a push, so exactly ONE
follow-on main fan fires; there every mirror leg reads up-to-date and no
push re-arms the walk — at most one follow-on fan per moved branch, never
a loop. That follow-on fire is what carries the ArgoCD sync (its event
ref passes the roster gate) and what re-covers the shipped tree against
the builders' per-object ledgers.
