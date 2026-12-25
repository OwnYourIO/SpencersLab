#!/usr/bin/env bash
# Whole-state surface guard for the REBUILT cf-55 (chart-half move, reconciled
# to cf-6's conventions per DECISIONS D31/D32): the fence's OTHER side.
# forgejo-build-charts.sh proves the moved builder's internals from the .forgejo
# side; this suite pins the inventory from both sides and sweeps every live
# surface for stale claims the rebuild must have erased:
#   - .forgejo/workflows/ holds EXACTLY the ten-workflow family (cf-6's
#     main-sync/renovate + the container builder (renamed build-containers
#     in round 5) + this ticket's chart builder + the AD-56 coder-template
#     publish workflow + the cf-6 builder-bootstrap dispatch recovery lane
#     + cf-159 C07's two called fan-outs push-mirrors.yaml/push-argocd.yaml
#     (D18/D25 — the fence moved six → EIGHT in the same commit set as the
#     two files, D29h; listdir set-equality verified this pass, so one
#     re-fence covers both new files); cf-159 C18 added a ninth member
#     (set-dind-debug.yaml, the dispatch-only dind loglevel lane of
#     2026-12-02) and cf-159 C22 retired it (RESEARCH R8) — nine → EIGHT
#     again, re-fenced in the same commit set that deletes the file;
#     owner ruling 2026-12-09 (retire-github-actions) moves eight → TEN:
#     rulesync.yaml + aislop.yaml, the two PR gates migrated off the dead
#     GitHub Actions budget, re-fenced in the same commit set as the files;
#   - .github is GONE and .github_old/workflows/ holds the archived
#     eight-workflow GitHub fleet byte-preserved (the same 2026-12-09
#     ruling): GitHub only schedules from .github/workflows, so the rename
#     is the stop mechanism and a re-appearing .github is the drift this leg
#     reddens; the archived set still excludes the deleted chart twin;
#   - no live surface cites the deleted GitHub release path;
#   - on the carriers the reconcile touched, every docker-build mention
#     co-names its manual-fallback status (cf-6's x3 legs own the same rule
#     for their files; this leg owns the sweep across the rest, and other
#     tickets' deferred survivors — charts/ values comments, the strata image
#     test, the cf-96 runbook, suites under tests/ — stay with the close-out
#     sweep card per D29's deferral, reported not pinned);
#   - the prose states the REBUILT laws: calendar yy.mm.N tags (the old
#     v-date scheme died with superseded C02), the FORGE_PUSH_TOKEN
#     instance PAT plus the ENUMERATED fleet credentials — per-destination
#     PUSH_CONTAINER_<NAME>_TOKEN / PUSH_CHART_<NAME>_TOKEN secrets riding
#     the pairs file, because the enumeration IS the config (owner ruling
#     2026-12-10; the shared PUSH_TOKEN_GH channel and the built-in fleet
#     it fed are retired, retired spellings ride t5's ban lists) — and
#     contains()-membership ROLE guards with the narrow/widen polarity per
#     file and the substring caveat.
#
# The historical record under .agents/ (plans, notes) is deliberately NOT a
# live surface: append-only, it keeps citing pre-move paths honestly.
# Purely static — bash + git grep + python3 (pyyaml for the guards leg).
#
# Self-safety under my own sweep: the banned release path and the retired
# credential names are composed here so this file (a live surface under
# tests/) does not match its own patterns; cf-6's inventory lines naming
# docker-build are exempt because tests/ is outside this suite's claim
# routes, and the ci-surface ban list is exactly the DELETED twin path.
#
# Round 4 (chunks/C11.md, D47.6): t8 joins — the stale-name sweep for the
# chart-builder workflow rename (its old bare name token is deliberately
# not written in this comment — this suite is a live surface of its own t8
# once the rename lands). It is CONDITIONAL BY DESIGN:
# while the builder still lives under its old name (this HEAD state) the
# sweep is vacuously green — nothing is stale yet; once the renamed file
# lands, every bare name/title token on a live surface must have been
# re-fenced in the same commit set, with the FROZEN/deferred files
# hard-listed (append-only records, the fire-coupled deferrals D47.8) and
# the sanctioned composed forms (os.path.join, path-qualified twin/history
# mentions) passing. That makes the half-renamed intermediate the leg's
# red state — its named purpose — and C11's merge its first full run.
#
# reading: the t-spec's teeth "drop one bare literal into a live file -> red"
# only have meaning once build-charts.yaml exists).
#
# Round 5 (C15 §D): t8 now carries TWO independent sweeps (release-era and
# containers-era), each vacuous until its own rename arms it; the
# containers-era one accepts the D50.3 dated-history exemption on top of
# the composed forms. t1's FJ_SET member, t5's token tuple and t6's
# WIDEN_OK name the builder under its FINAL file — red through the
# C13/C14 waves by design (pin 3: docs + suite move in ONE commit set at
# C15).
#
# Run from anywhere in the worktree:
#   bash tests/services/forgejo-ci-surface.sh
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

checks=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

ok() {
  checks=$((checks + 1))
  printf 'ok: %s\n' "$1"
}

# --- t1 + t2: the workflow inventory, both sides -------------------------------
if ! python3 - <<'PY'
import os, sys

FJ = '.forgejo/workflows'
GH_OLD = '.github_old/workflows'
# cf-6 shipped main-sync (predates), renovate and the container builder;
# cf-55 contributes the chart half ONLY (its container twin was superseded);
# builder-bootstrap is cf-6's public-image dispatch recovery lane — the
# fence moved to five before the file landed (red-first doctrine), so a
# fourth-file-only tree is a designed RED here, not a stale pin. Round 5
# (C15 pin 3): the container builder is renamed — the member below names its
# FINAL file; red until the rename commit lands (pairing law: docs + suite
# move in the same commit). AD-56 adds the sixth member (the coder-template
# publish workflow; its file was renamed 2026-12-10 to push-coder-template.yaml
# for the push-* sidebar grouping) in its own ticket; the fence moves
# five → six with it, in the same commit set as its re-fence (D50.3 pairing).
# cf-159 C07 (D29h): six → EIGHT — push-mirrors.yaml + push-argocd.yaml, the
# two called fan-out workflows, join in the same commit set as the re-fence
# (red-first by the fence law). The names() listdir semantics were verified
# this pass: flat dir of files, exact set-equality, so one re-fence covers
# both new files. cf-159 C18 (owner ruling 2026-12-02): EIGHT → NINE for
# set-dind-debug.yaml, the dispatch-only dind loglevel lane that replaced the
# 14 in-lane toggle steps. cf-159 C22 (2026-12-04, owner ruling on the
# RESEARCH R8 verdict — the lane's POST /loglevel endpoint never existed on
# any Engine release): NINE → EIGHT — the lane file is deleted; the deletion
# and this fence move in the same commit set (fence law). Owner ruling
# 2026-12-09 (retire-github-actions): EIGHT → TEN — rulesync.yaml and
# aislop.yaml, the two PR gates migrated off the exhausted GitHub Actions
# budget; the fence moves in the same commit set as the two files (fence law
# again), and their GitHub originals ride the archive below.
FJ_SET = {'main-sync.yaml', 'renovate.yaml', 'build-containers.yaml', 'build-charts.yaml',
          'builder-bootstrap.yaml', 'push-coder-template.yaml',
          'push-mirrors.yaml', 'push-argocd.yaml',
          'rulesync.yaml', 'aislop.yaml'}
# The archived GitHub fleet the 2026-12-09 rename preserved byte-identically:
# the former gates (rulesync + aislop, since migrated to .forgejo above), the
# render/tool test lanes whose trigger died with the Actions budget, and the
# workflow_dispatch-only manual-fallback builder cf-6 kept. NOT the deleted
# chart twin (the chart half moved at cf-55 and stays deleted in the archive).
# [AD-437 C03, dated: vllm-render-tests.yaml LEFT the set — C03 deleted the
# archived workflow with the charts/vllm + container pair it path-filtered on;
# no surviving referent. The archive fence keeps the seven survivors.]
GH_OLD_SET = {'aislop.yaml', 'rulesync.yaml',
              'gpt-researcher-render-tests.yaml', 'llama-swap-tools-tests.yaml',
              'amd-gpu-render-tests.yaml', 'radiance-render-tests.yaml',
              'docker-build.yaml'}


def names(d):
    if not os.path.isdir(d):
        print(f'FAIL: {d} does not exist', file=sys.stderr)
        sys.exit(1)
    return {e for e in os.listdir(d) if os.path.isfile(os.path.join(d, e))}


fj = names(FJ)
if fj != FJ_SET:
    print(f'FAIL: t1: {FJ} holds {sorted(fj)}, expected exactly {sorted(FJ_SET)} (the ten-workflow forge family — build-charts.yaml is cf-55\'s, push-coder-template.yaml is AD-56\'s (renamed 2026-12-10), builder-bootstrap.yaml is the cf-6 recovery lane, push-mirrors.yaml + push-argocd.yaml are cf-159 C07\'s called fan-outs, rulesync.yaml + aislop.yaml are the 2026-12-09 migrated gates; the C18 set-dind-debug lane retired at C22, nothing else may appear)', file=sys.stderr)
    sys.exit(1)
print('ok: t1: the Forgejo inventory is exactly the ten-workflow family (cf-6 trio + the moved chart builder + the AD-56 coder-template workflow + the bootstrap recovery lane + the C07 fan-out pair + the two 2026-12-09 migrated PR gates; the C18 dind loglevel dispatch lane retired at C22)')

# The budget law of 2026-12-09: GitHub discovers workflows only under
# .github/workflows, so a live .github dir re-arms the retired runs. The
# retirement fence is the dir's ABSENCE — a recreated .github/workflows
# reddens here even if it holds nothing the suite could enumerate wrongly.
if os.path.exists('.github'):
    print('FAIL: t2: .github exists again — GitHub would resume scheduling workflows from it and the Actions budget retirement (owner ruling 2026-12-09) is silently undone', file=sys.stderr)
    sys.exit(1)
gh = names(GH_OLD)
if gh != GH_OLD_SET:
    print(f'FAIL: t2: {GH_OLD} holds {sorted(gh)}, expected the archived seven-workflow GitHub fleet (former gates + render/tool lanes + docker-build.yaml, the manual-fallback builder cf-6 kept) and NOT the chart twin — a stray here means an archived file was deleted, or the archive was widened (the archive is history: it takes edits in the same commit set as a re-fence, never silently)', file=sys.stderr)
    sys.exit(1)
if ('release' + '.' + 'yaml') in gh:
    print('FAIL: t2: the GitHub release twin survived the cutover (it was deleted at cf-55; the archive must not hold it)', file=sys.stderr)
    sys.exit(1)
print('ok: t2: .github is gone (the budget-stop mechanism) and the archive holds exactly the seven preserved workflows, with the release twin still deleted')
PY
then
  fail "t1/t2: see the detail above"
fi
checks=$((checks + 2))

# --- t3: deleted-path sweep — no live surface cites the GitHub release twin ----
# Tracked files only (git grep), the infra-forgejo.sh precedent: vendored
# dependency trees under charts/ are not a live surface, and .agents/ is
# excluded by the explicit root list (append-only history). The pattern is
# composed so this suite never matches itself.
STALE_PAT='\.github/workflows/'release'\.yaml'
if stale=$(git grep -IlE "$STALE_PAT" -- skills tests containers .rulesync .opencode charts services custom-values); then
  printf 'FAIL: t3: live surfaces still citing the deleted GitHub release path:\n%s\n' "$stale" >&2
  exit 1
fi
ok "t3: no tracked live-surface file cites the deleted GitHub twin's workflow path"

# --- t4: builder-claim sweep on the reconciled carriers -------------------------
# docker-build.yaml still EXISTS (cf-6 kept it as the workflow_dispatch-only
# manual fallback), so a path citation is not stale — a CLAIM that it is the
# live builder is. Rule: every line naming docker-build on a carrier this
# reconcile owns must co-name the manual/workflow_dispatch/fallback status
# within its sentence (±1 line, prose wraps). charts/ values comments, the
# strata image test, the cf-96 runbook and other tickets' suites carry
# deferred survivors (D29 follow-up sweep card) and are OUT of these routes
# by ruling, not by oversight.
if ! python3 - <<'PY'
import os, subprocess, sys

ROUTES = ['AGENTS.md', 'skills', '.rulesync', '.opencode',
          'custom-values', 'services',
          os.path.join('containers', 'wekan-mcp'),
          os.path.join('containers', 'renovate-mcp')]
OK_WORDS = ('workflow_dispatch', 'manual', 'fallback', 'Manual', 'Fallback')

hits = subprocess.run(['git', 'grep', '-c', 'docker-build', '--'] + ROUTES,
                      capture_output=True, text=True).stdout
bad = []
for line in hits.splitlines():
    f = line.split(':', 1)[0]
    lines = open(f).read().splitlines()
    for i, l in enumerate(lines):
        if 'docker-build' not in l:
            continue
        window = ' '.join(lines[max(0, i - 1):i + 2])
        if not any(w in window for w in OK_WORDS):
            bad.append(f'{f}:{i + 1}: {l.strip()[:110]}')
if bad:
    print('FAIL: t4: docker-build mentions WITHOUT their manual-fallback status on reconciled carriers:\n  ' + '\n  '.join(bad), file=sys.stderr)
    sys.exit(1)
print('  (mentions all co-named; deferred survivors live outside these routes by ruling)')
PY
then
  fail "t4: see the t4 detail above"
fi
ok "t4: on every carrier the reconcile owns, naming docker-build means manual-fallback (a live-builder claim would mis-describe the forge containers-build split)"

# --- t5: credential law + calendar tags, dead schemes banned (D31/D32 prose) ------
if ! python3 - <<'PY'
import sys

agents = open('AGENTS.md').read()
skill = open('skills/cicd-container-creation/SKILL.md').read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: t5: {msg}', file=sys.stderr)
        sys.exit(1)


# The credential law as LANDED (owner ruling 2026-12-10, enumeration-only):
# AGENTS names the shared instance PAT + the lowercase namespace; every
# fleet destination carries its own PUSH_CONTAINER_<NAME>_TOKEN /
# PUSH_CHART_<NAME>_TOKEN secret — the GitHub-side shared PUSH_TOKEN_GH
# channel died with the built-in fleet it served (the owner deleted the
# secret; the zero-occurrence pins below keep it dead in the docs carriers).
for tok in ('FORGE_PUSH_TOKEN', 'curatedforest'):
    need(tok in agents, f'AGENTS.md does not name {tok} — the instance credential and the lowercase namespace are hard-rule material post-reconcile')
# The ROLE-membership law + its two caveats.
for tok in ('contains(', 'Substring caveat', 'yy.mm.N'):
    need(tok in agents, f'AGENTS.md lost {tok!r} — membership guards / the substring caveat / the calendar tag are the landed laws')
# Dead worlds must not survive as law anywhere. PUSH_TOKEN_GH/PUSH_URL_GH
# joined the roster at the 2026-12-10 enumeration-only ruling: the secrets
# are deleted and no lane consumes them.
DEAD = ('PUSH_TOKEN_FJ', 'FJ_PACKAGE_USER', 'GHCR_PUSH_PAT', 'PUSH_TOKEN_GH', 'PUSH_URL_GH',
        '10000', 'type=gha',
        'UTC-YYYYMMDD', 'HHMM-base10', 'v<run_number>` (immutable)')
for tok in DEAD:
    need(tok not in agents, f'AGENTS.md still carries {tok!r} — a retired scheme re-becomes law the moment it re-enters the rules file')
# The container skill (cf-6-rewritten): the live builder, the calendar tag,
# the forge PAT + the fleet credential family — and none of the retired
# spellings.
for tok in ('build-containers.yaml', 'yy.mm.N', 'FORGE_PUSH_TOKEN', 'PUSH_CONTAINER_'):
    need(tok in skill, f'container-creation SKILL.md lost {tok!r} — it must describe the builder that actually runs (the PUSH_CONTAINER_* fleet family is its credential truth)')
for tok in ('10000', 'type=gha', '%Y%m%d', 'HHMM', 'PUSH_TOKEN_FJ', 'FJ_PACKAGE_USER', 'GHCR_PUSH_PAT', 'PUSH_TOKEN_GH', 'PUSH_URL_GH', 'github.actor', 'secrets.GITHUB_TOKEN'):
    need(tok not in skill, f'container-creation SKILL.md carries {tok!r} — retired scheme/credential prose (the auto-token push and the v-date/offset schemes are dead; the built-in fleet channels died 2026-12-10; docs must not re-teach them)')
PY
then
  fail "t5: see the t5 detail above"
fi
ok "t5: AGENTS + container skill state the landed law (instance FORGE_PUSH_TOKEN + curatedforest + the enumerated PUSH_CONTAINER_*/PUSH_CHART_* fleet credentials per owner ruling 2026-12-10) with every retired scheme absent — the shared PUSH_TOKEN_GH channel zero in both carriers"

# --- t6: ROLE guard membership is consistent across the .forgejo family ---------------
if ! python3 - <<'PY'
import glob, re, sys, yaml

WIDEN_OK = {'build-containers.yaml'}   # the one file whose unset polarity is deliberate

bad = []
for path in sorted(glob.glob('.forgejo/workflows/*.yaml')):
    name = path.rsplit('/', 1)[-1]
    doc = yaml.safe_load(open(path)) or {}
    jobs = doc.get('jobs') or {}
    exprs = [str((job or {}).get('if', '')) for job in jobs.values()]
    exprs += [str(s.get('if', '')) for job in jobs.values()
              for s in (job or {}).get('steps', []) if isinstance(s, dict) and 'if' in s]
    for e in exprs:
        if 'vars.ROLE' not in e:
            continue
        if 'contains(vars.ROLE' not in e:
            bad.append(f'{name}: ROLE guard {e[:90]!r} is not a contains() membership test')
        if re.search(r'vars\.ROLE\s*[=!]=\s*["\x27]', e):
            bad.append(f'{name}: ROLE guard compares ROLE to a STRING value ({e[:90]!r}) — equality polarity is retired (AGENTS Hard rule)')
        if re.search(r'vars\.ROLE\s*[=!]=\s*null', e) and name not in WIDEN_OK:
            bad.append(f'{name}: unset-widen clause in {e[:90]!r} — widen-on-unset is the container builder\'s alone; main-sync/renovate/chart builder stay narrow by the fail-safe reading')
if bad:
    print('FAIL: t6:\n  ' + '\n  '.join(bad), file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t6: see the t6 detail above"
fi
ok "t6: every ROLE guard in every .forgejo workflow is a contains() membership test; the unset-widen clause stays exclusive to build-containers.yaml"

# --- t7: the chart clause in the chart skill names the forge builder -------------------
if ! python3 - <<'PY'
import sys

ref = open('skills/cicd-helm-chart-creation/references/chart-templates.md').read()
agents = open('AGENTS.md').read()


def need(cond, msg):
    if not cond:
        print(f'FAIL: t7: {msg}', file=sys.stderr)
        sys.exit(1)


# The chart-creation reference teaches where bumps/publish run; a reader
# following it must land on the Forgejo reality, not the deleted GitHub one.
need('build-charts.yaml' in ref and 'Forgejo' in ref,
     'chart-templates.md does not situate build-charts.yaml on prod Forgejo — the two build-charts.yaml sentences must describe where CI actually runs')
# 2026-12-09 re-pin (retire-github-actions sweep): 66abe3c74 rewrote the
# chart clause ("publishes DUAL" -> "ships it to both destinations ... via
# GitHub Releases + the gh-pages index ... AND the instance's Helm package
# registry") and this tuple was never moved — the DUAL-publish law survives,
# the literal did not. Surfaced because the t4 exit-first had been hiding
# this leg's red on main since that wave. Re-pinned again 2026-12-10: the
# enumeration-only ruling replaced the both-destinations clause with the
# PUSH_CHART_* fleet wording (the github/helm leg vocabulary stands).
for tok in ('destinations enumerated in the PUSH_CHART_', 'gh-pages', 'package registry'):
    need(tok in agents, f'AGENTS.md lost the chart clause token {tok!r} — the fleet-published chart lane (github legs ship Releases/Pages via cr, helm legs the instance package registry) is the landed law')
PY
then
  fail "t7: see the t7 detail above"
fi
ok "t7: the chart-creation reference + AGENTS carry the chart clause (prod-Forgejo build-charts.yaml, publish to the PUSH_CHART_* enumerated destinations — cr github legs and the instance Helm registry)"

# --- t8: stale-name sweeps, armed by each rename (C11 AC2/D47.6; C15 widen) ----
# EXPLORE's rename law: after a git mv, NO live surface may carry the old
# workflow's bare name or display-title token — every legitimate survivor is
# either a composed twin mention (os.path.join, the path-qualified `".github/"`
# alternation the coord allow-cases use, the dated containers-build history
# line) or a hard-listed append-only record. Pre-rename the sweep is
# vacuously green by design: the name is live truth, nothing lies; the leg's
# red state is the half-renamed intermediate (C11.md's posture — report
# reading: the t-spec's teeth "drop one bare literal into a live file -> red"
# only have meaning once build-charts.yaml exists). Round 5 WIDENS the leg
# (C15 §D): a second sweep, armed by the containers-build ->
# build-containers.yaml rename, bans the bare old file token on live
# surfaces; composed forms + FROZEN records + self-identifying dated
# history exempt (D50.3). The 2026-12-10 rename adds the third sweep, armed
# by the coder lane's file move into the push-* sidebar grouping (the OLD3
# needle below names the old file; the new file arms it): same law, same
# history_free=1 exemption class.
if ! python3 - <<'PY'
import os, re, subprocess, sys

# Needles composed at runtime (t3's STALE_PAT discipline): this live file
# must never carry the plain tokens it bans.
# 2026-12-09 lookbehind (retire-github-actions sweep): the banned token is
# the old workflow's FILE NAME, so a name part preceded by a hyphen or word
# char is a different file — the actualbudget chart's template
# secret-actualbudget-sso-release.y[a]ml (a per-release SSO secret, landed
# after this sweep was written) was matching as a suffix. The lookbehind
# keeps the bare-name teeth (path separator, space, or line edge before the
# name) and stops redding unrelated file names.
OLD = 'release' + '.' + 'yaml'
old_re = re.compile(r'(?<![-\w])' + 'release' + r'[.]' + 'yaml')
title_re = re.compile('Release' + r'[ ]Charts')
OLD2 = 'containers-build' + '.' + 'yaml'
old2_re = re.compile(r'(?<![-\w])' + 'containers-build' + r'[.]' + 'yaml')
OLD3 = 'coder-template-push' + '.' + 'yaml'
old3_re = re.compile(r'(?<![-\w])' + 'coder-template-push' + r'[.]' + 'yaml')

# Hard-listed exemptions (C11.md FROZEN + LEAVE-AS-RECORD + D47.8 fire-
# coupled deferrals — every entry names why it may carry the historical
# token; the follow-up-card sweep removes them file by file).
EXEMPT = {
    os.path.join('charts', 'llama-swap', 'tests', 'evidence', 'c05_expected_evidence.yaml'),  # historical evidence artifact
    os.path.join('tests', 'cf96-deploy', 'readback-runbook.md'),                               # dated runbook, append-only law
    os.path.join('charts', 'amd-gpu', 'tests', 'test_provenance.py'),                          # fire-coupled FAIL prose (charts/** edit mints a release)
    os.path.join('charts', 'radiance', 'tests', 'test_contract.py'),                           #   ...same deferral
    os.path.join('tests', 'multi-repo', 'ha-chart.sh'),                                        #   ...same deferral
    os.path.join('tests', 'multi-repo', 'mosquitto-chart.sh'),                                 #   ...same deferral
}

files = subprocess.run(['git', 'ls-files', '-z'], capture_output=True, text=True).stdout.split('\0')
offenders = []

def sweep(re_path, token_re, extra_res, armed_label, history_free):
    """One rename sweep over every tracked live surface. Returns offenders.
    history_free=1 adds the D50.3 dated-history exemption (second rename
    only — the release-era sweep keeps its original, stricter teeth)."""
    hits = []
    for f in files:
        if not f or f.startswith('.agents' + os.sep):
            continue
        if f in EXEMPT:
            continue
        if os.path.exists(os.path.join('.forgejo', 'workflows', re_path)):
            continue  # the old file is still LIVE truth — vacuous (armed later)
        try:
            text = open(f, encoding='utf-8', errors='replace').read()
        except (IsADirectoryError, OSError):
            continue
        for i, l in enumerate(text.splitlines(), 1):
            for rx in extra_res:
                if rx.search(l):
                    hits.append(f'{f}:{i}: [{armed_label} title token] {l.strip()[:100]}')
                    break
            else:
                for m in token_re.finditer(l):
                    # Composed forms pass (EXPLORE H.1 / C11 AC2): an
                    # os.path.join carrier, or a line that names the GitHub
                    # twin or brackets itself as history ("since renamed",
                    # "moved to"). A bare name claim — stale allow-case
                    # member, forgotten prose cite — matches neither.
                    if 'os.path.join' in l:
                        continue
                    before = l[:m.start()]
                    if before.endswith('/') and re.search(r'(?i)github|renamed|moved to', l):
                        continue
                    if history_free and re.search(r'(?i)since renamed|moved to|\bdated\b|histor|pre-rename|\bera\b', l):
                        continue
                    hits.append(f'{f}:{i}: [{armed_label} bare name token] {l.strip()[:100]}')
    return hits

if os.path.exists(os.path.join('.forgejo', 'workflows', 'build-charts.yaml')):
    offenders += sweep(OLD, old_re, [title_re], 'release-rename', 0)
if os.path.exists(os.path.join('.forgejo', 'workflows', 'build-containers.yaml')):
    offenders += sweep(OLD2, old2_re, [], 'containers-rename', 1)
if os.path.exists(os.path.join('.forgejo', 'workflows', 'push-coder-template.yaml')):
    offenders += sweep(OLD3, old3_re, [], 'coder-template-rename', 1)

if offenders:
    print('FAIL: t8: live surfaces still carry an old workflow name/title after a rename — the git mv and the re-fence ride ONE commit set (C11 AC2; C15 widen; 2026-12-10 coder lane):', file=sys.stderr)
    for o in offenders:
        print('  ' + o, file=sys.stderr)
    sys.exit(1)
PY
then
  fail "t8: see the t8 detail above"
fi
ok "t8: with each rename landed, zero bare old-name/old-title tokens survive on live surfaces (composed twin forms and the hard-listed records pass; each sweep vacuous-green until its own rename arms it — the containers-era sweep joins the release-era one, the coder-template-era one joins both)"

# --- t9: the select family grammar parity (C07 D26/D29e/D30) ----------------------
# The family = workflows that own an ITEM SET (D29f): build-charts (charts),
# build-containers (containers), push-coder-template (templates),
# push-mirrors (destinations), push-argocd (roster clusters). One name on
# all five; the SAME grammar sentence everywhere (BLANK = today per event,
# `all` = full set, comma list with trim). C25/D66 ruling 6 moved
# build-charts from call-only member to the FULL family: all five carry
# both arms now (the standalone-bump safety lives in the ROLE guard and the
# skip chain, pinned in the charts suite, not in a missing arm). The
# executed grammar batteries live in the paired suites (d-series, w-series,
# p8/p9, a9; charts: t48/t49); this leg is the static parity fence — drift
# between consumers is exactly the class D21's per-file-duplication
# decision pays for, so the contract is pinned here.
if ! python3 - <<'PY'
import sys, yaml

FAMILY = {
    'build-charts': {'call': True, 'dispatch': True},  # C25/D66 ruling 6
    'build-containers': {'call': True, 'dispatch': True},
    'push-coder-template': {'call': True, 'dispatch': True},
    'push-mirrors': {'call': True, 'dispatch': True},
    'push-argocd': {'call': True, 'dispatch': True},
}


def bad(msg):
    print(f'FAIL: t9: {msg}', file=sys.stderr)
    sys.exit(1)


def trig(doc):
    return doc.get(True) or doc.get('on') or {}


for name, arms in FAMILY.items():
    path = f'.forgejo/workflows/{name}.yaml'
    try:
        doc = yaml.safe_load(open(path)) or {}
    except OSError:
        bad(f'{path} unreadable (the C07 family member is missing — the t1 fence reddens too)')
        continue
    t = trig(doc)
    if arms['call']:
        wc = t.get('workflow_call')
        sel = ((wc or {}).get('inputs') or {}).get('select') if isinstance(wc, dict) else None
        if not (isinstance(sel, dict) and sel.get('type') == 'string' and sel.get('default') == ''):
            bad(f'{name}: workflow_call inputs.select missing/wrong ({sel!r}) — every family member declares the same string input defaulting empty (D21)')
        desc = str((sel or {}).get('description') or '').lower()
        if not ('all' in desc and 'comma' in desc):
            bad(f'{name}: select description {desc!r} does not carry the grammar (blank/all/comma-list must read identically across the family — D21 single sentence, D29(e) name ratified)')
        if name == 'push-mirrors' and 'delivered' not in desc:
            bad(f'push-mirrors select description {desc!r} misses the D41 fleet-blind wording — the blank arm is every DELIVERED destination')
    if arms['dispatch']:
        wd = t.get('workflow_dispatch')
        dsel = ((wd or {}).get('inputs') or {}).get('select') if isinstance(wd, dict) else None
        if not (isinstance(dsel, dict) and dsel.get('type') == 'string'):
            bad(f'{name}: workflow_dispatch inputs.select missing ({dsel!r}) — the lane stays the escape hatch, the NAME unifies (Task 3)')
        desc = str((dsel or {}).get('description') or '').lower()
        if not ('all' in desc and 'comma' in desc):
            bad(f'{name}: dispatch select description {desc!r} drops the grammar sentence')
    # C25/D66 ruling 6 retired the call-only member: every family member
    # carries the dispatch arm now, so the former elif fence (a dispatch
    # arm on build-charts was the CALL-ONLY violation) is GONE on purpose.

# The retired spellings are GONE from their files (D21: env name follows the
# input name; the dispatch-input rename leaves no alias behind — comment
# mentions of the rename are exempt, code lines are not).
def code_lines(text):
    return '\n'.join(ln for ln in text.splitlines() if not ln.lstrip().startswith('#'))


bc = code_lines(open('.forgejo/workflows/build-containers.yaml').read())
ct = code_lines(open('.forgejo/workflows/push-coder-template.yaml').read())
if 'MANUAL_CONTAINERS' in bc:
    bad('build-containers.yaml still maps MANUAL_CONTAINERS — the detect env unifies to SELECT (D21)')
if 'MANUAL_TEMPLATES' in ct:
    bad('push-coder-template.yaml still maps MANUAL_TEMPLATES — the detect env unifies to SELECT (D21)')
if 'inputs.containers' in bc:
    bad('build-containers.yaml still reads event.inputs.containers — the dispatch input was RENAMED select')
if 'inputs.templates' in ct:
    bad('push-coder-template.yaml still reads event.inputs.templates — the dispatch input was RENAMED select')
for path in ('scripts/forgejo-container-detect.sh', 'scripts/coder-template-detect.sh', 'scripts/mirror-push.sh'):
    try:
        src = open(path).read()
    except OSError:
        bad(f'{path} unreadable (a family grammar carrier)')
        continue
    if 'MANUAL_CONTAINERS' in code_lines(src) or 'MANUAL_TEMPLATES' in code_lines(src):
        bad(f'{path} still consumes a MANUAL_* env — SELECT is the unified contract (D21)')
    if 'SELECT' not in src:
        bad(f'{path} never names SELECT — the env contract drifted from the input name (D21)')
    head = '\n'.join(ln for ln in src.splitlines() if ln.lstrip().startswith('#')).lower()
    if not ('all' in head and 'comma' in head):
        bad(f'{path} header does not document the blank/all/comma grammar — the family sentence must read identically at every consumer (the per-file-duplication cost D21 accepted is paid for by THIS pin)')

# C11 (D41): mirror-push.sh is the PAIRS-FILE carrier — its header must name
# the channel and the three key aspects (no dead C10 joined-blob spellings),
# and the file holds zero route truth (the notes runbook is the sole URL
# home, the filter regex is name-shaped).
mp = open('scripts/mirror-push.sh').read()
mp_head = '\n'.join(ln for ln in mp.splitlines() if ln.lstrip().startswith('#'))
if 'MIRROR_PUSH_PAIRS_FILE' not in mp_head:
    bad('mirror-push.sh header does not name MIRROR_PUSH_PAIRS_FILE — D41: the pairs file is the script\'s ONLY config input, the header documents the channel')
for aspect in ('_TARGET', '_TOKEN', '_BRANCH'):
    if aspect not in mp_head:
        bad(f'mirror-push.sh header does not name the {aspect} aspect of the per-destination key triple (D41(1)/(7): the three-key schema is the documented config)')
for dead in ('MIRROR_PUSH_TARGETS', 'MIRROR_PUSH_TOKENS'):
    if dead in mp:
        bad(f'mirror-push.sh still names {dead} — the joined-records grammar is dead vocabulary (D41, D42(9))')
for host in ('git.scifi.farm', 'github.com', 'scifi.farm', 'spencerslab.com'):
    if host in mp:
        bad(f'mirror-push.sh carries host literal {host!r} — the fleet-blind script holds zero route truth (D41)')
PY
then
  fail "t9: see the t9 detail above"
fi
ok "t9: the five family workflows declare the one select name with the identical grammar sentence (call arms everywhere, dispatch arms on ALL FIVE lanes — C25/D66 ruling 6 joined charts to the dispatch family; push-mirrors reads 'delivered' per D41), the containers/templates input names and MANUAL_* envs are gone, every grammar carrier documents the same blank/all/comma contract, and mirror-push.sh names the PAIRS-FILE channel with all three key aspects and zero dead C10 spellings or host literals (D21/D26/D29e/D30/D41)"

# --- t10: the family NON-membership pin (D30: OQ-C07-b narrow, OQ-C07-c out) ------
# main-sync takes no select input (D27 verbatim), and renovate.yaml +
# builder-bootstrap.yaml stay OUT of the family (no grounded item set —
# D29f costed, D30 ruled: a follow-up card may design their semantics, none
# created). A future ruling MOVES this pin; today it fences both answers.
if ! python3 - <<'PY'
import sys, yaml


def bad(msg):
    print(f'FAIL: t10: {msg}', file=sys.stderr)
    sys.exit(1)


for name in ('main-sync', 'renovate', 'builder-bootstrap'):
    path = f'.forgejo/workflows/{name}.yaml'
    doc = yaml.safe_load(open(path)) or {}
    t = doc.get(True) or doc.get('on') or {}
    if not isinstance(t, dict):
        bad(f'{name}: no on: mapping')
    for arm in ('workflow_call', 'workflow_dispatch'):
        blk = t.get(arm)
        if isinstance(blk, dict) and 'select' in (blk.get('inputs') or {}):
            bad(f'{name}: the {arm} arm declares select — D30 puts main-sync (input-free, D27) and the two edge members OUT of the family')
    raw = open(path).read()
    if 'inputs.select' in raw:
        bad(f'{name} references inputs.select — a non-member must not read the family input (D27/D30)')
PY
then
  fail "t10: see the t10 detail above"
fi
ok "t10: main-sync/renovate/builder-bootstrap carry no select input and no inputs.select read (D30: OQ-C07-b NARROW + OQ-C07-c OUT — the fence moves only by a fresh owner ruling)"

printf 'PASS: forgejo-ci-surface checks (%d ok)\n' "$checks"
