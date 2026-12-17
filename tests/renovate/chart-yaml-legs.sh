#!/usr/bin/env bash
# C01 acceptance checks (2026-11-cf-95-bug-fix-renovate), AC3: the contracts
# of the renovate.json packageRules over the Chart.yaml dependency pins, plus
# the permanent dead-annotation enumeration gates (Chart.yaml comment grammar
# and tracked Dockerfiles).
#
# AD-166 C01 retired the manager this suite used to centre on (#9 "Override
# changelog/source URL") and with it legs k1-k6, which pinned its registryUrl
# capture (card failures #1/#2: the generic \S+ capture had fed
# mariadb-operator's `repository: oci://...` line to the helm datasource, which
# fetches <registryUrl>/index.yaml — the card's
# `ERROR: cannot parse url` — until the RE2-safe https?:// scoping fix,
# DECISIONS D6). It could not do its stated job either: a regex manager copies
# only the groups named in its validMatchFields whitelist, so its sourceUrl
# capture was dropped in silence and the '# changelog:' annotation never reached
# the changelog fetcher (AD-166 DECISIONS D08). The release-notes contract is
# packageRules-side now (k11-k15); the ids k1-k6 stay retired instead of being
# renumbered, because the chunk's Tests section and the review notes cite k11
# upward.
#
#  - the release-notes packageRules (AD-166 C01 AC1/AC6, amended by C03 D33):
#    the census spans all 38 rules — the 26-rule tail behind the `.agents/**`
#    kill-switch (AD-166's 22 + AD-218's dotnet + AD-217's mariadb + AD-216's
#    MinusPod + AD-224's node) plus two pre-kill-switch carriers enriched in
#    place: the alpine/helm hold (cf-214 `sourceUrl`) and the llama-swap scope
#    rule (AD-207 `sourceUrl` + `changelogUrl`). Full census: 23 `sourceUrl` /
#    8 `changelogUrl` (the
#    dashboards rule is the only templated one) / 1 digest rule with
#    `fetchChangeLogs: "off"`. `versioning` rides three carriers — wekan and
#    seaweedfs, both `semver-coerced` (D33-1A, extended by D35), plus the
#    llama-swap rule's unified-vulkan regex (AD-207). The wekan rule stays
#    scoped to `services/home/prod/**`, where
#    the built-in helmv3 manager reads the dep names the rule matches.
#  - the `.agents/**` packageRule (card failure #3): vendored hash-locked
#    skill content must never receive dependency PRs (DECISIONS D2); its
#    template placeholders are not published packages.
#  - the negative packageRule pin: the draft's grafana-16541 SILENCE rule was
#    superseded by user answer #3 (live-successor replacement in C02) — a
#    resurrected silence rule would hide that replacement.
#  - the containers/ datasource enumeration gate (DECISIONS D10): the dead
#    `datasource=docker depName=debian` annotation on the coder-workspace
#    FROM line is removed, and no future `# renovate:` datasource token that
#    no Dockerfile-facing leg can capture may return silently.
#
# The regexes under test are extracted from renovate.json at run time (never
# duplicated here) and executed over the real Chart.yaml / .agents files in
# node, so the checks bind to the config that dev actually writes, not to a
# copy of it. Mutation checks (k15) prove the count assertions are live,
# per the RE2-safety convention in DECISIONS.md (the local repro had no RE2
# and fell back to RegExp — patterns are validated by Node RegExp emulation).
#
# This repo has no unit-test suite (AGENTS.md "Pipeline specifics"); each
# check prints one pass/fail line; any fail makes the script exit non-zero.
# Hermetic: no network — the mariadb/chrome/grafana liveness probes stay in
# plan Commands for dev/review.
#
# Usage: bash tests/renovate/chart-yaml-legs.sh
#   RENOVATE_CONFIG=<abs path> bash tests/renovate/chart-yaml-legs.sh
# RENOVATE_CONFIG defaults to the repo's renovate.json; the override exists to
# run the same contract against a simulated final config (same convention as
# dockerfile-pins.sh).

set -u

cd "$(git rev-parse --show-toplevel)" || { echo "fail: cannot resolve repo root via git"; exit 2; }

RENOVATE="${RENOVATE_CONFIG:-renovate.json}"
HOME_CHART="services/home/prod/Chart.yaml"

# node comes from nvm in this environment; a login shell may not have it.
if ! command -v node >/dev/null 2>&1; then
  export NVM_DIR=/home/coder/.nvm
  [ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh" >/dev/null 2>&1
fi

[ -f "$RENOVATE" ] || { echo "fail: precondition: $RENOVATE is missing"; exit 1; }
[ -f "$HOME_CHART" ] || { echo "fail: precondition: $HOME_CHART is missing"; exit 1; }
command -v node >/dev/null 2>&1 || { echo "fail: node is not available (PATH and nvm)"; exit 1; }

mapfile -t CHART_YAMLS < <(git ls-files | grep -E '(^|/)Chart\.yaml$')
[ "${#CHART_YAMLS[@]}" -ge 1 ] || { echo "fail: precondition: no tracked Chart.yaml files"; exit 1; }
mapfile -t REAL_DOCKERFILES < <(git ls-files 'containers' | grep -E '(^|/)Dockerfile$')
[ "${#REAL_DOCKERFILES[@]}" -ge 1 ] || { echo "fail: precondition: no tracked Dockerfiles under containers/"; exit 1; }
mapfile -t AGENTS_FILES < <(git ls-files '.agents')
[ "${#AGENTS_FILES[@]}" -ge 1 ] || { echo "fail: precondition: nothing tracked under .agents/"; exit 1; }

TMPDIR_LEGS=$(mktemp -d /tmp/opencode/chart-yaml-legs.XXXXXX) || { echo "fail: mktemp failed"; exit 2; }
trap 'rm -rf "$TMPDIR_LEGS"' EXIT

# A missing manager, a regex error, or a tuple mismatch is a fail line, never
# a crash — the script must say WHY the contract is unmet, not die on it.
cat > "$TMPDIR_LEGS/check.mjs" <<'EOF'
import { readFileSync } from 'node:fs';

const argv = process.argv.slice(2);
const cfgPath = argv[0];
// Grouped positional args: --charts <files> --home <file> --dockerfiles <files> --agents <files>
function group(flag) {
  const out = [];
  const i = argv.indexOf(flag);
  if (i === -1) return out;
  for (let j = i + 1; j < argv.length && !argv[j].startsWith('--'); j++) out.push(argv[j]);
  return out;
}
const chartYamls = group('--charts');
const dockerfiles = group('--dockerfiles');
const agentsFiles = group('--agents');
const homeChart = argv[argv.indexOf('--home') + 1];

const cfg = JSON.parse(readFileSync(cfgPath, 'utf8'));
const read = (p) => readFileSync(p, 'utf8');

let pass = 0, fail = 0;
const ok = (m) => { pass++; console.log(`pass: ${m}`); };
const bad = (m) => { fail++; console.log(`fail: ${m}`); };

const managers = Array.isArray(cfg.customManagers) ? cfg.customManagers : [];
const matchStringsOf = (m) =>
  (Array.isArray(m.matchStrings) ? m.matchStrings : []).map((s) => (typeof s === 'string' ? s : s.match));
const patternsOf = (m) => (Array.isArray(m.managerFilePatterns) ? m.managerFilePatterns : []);

const key = (d) => `${d.depName || ''}|${d.registryUrl || ''}|${d.currentValue || ''}|${d.sourceUrl || ''}`;

function runPatterns(pats, text) {
  const deps = [];
  for (const pat of pats) {
    let re;
    try { re = new RegExp(pat, 'g'); }
    catch (e) { return { error: `regex ${JSON.stringify(pat)} is invalid: ${e.message}` }; }
    for (const m of text.matchAll(re)) {
      const g = m.groups || {};
      deps.push({ depName: g.depName || '', registryUrl: g.registryUrl || '', currentValue: g.currentValue || '', sourceUrl: g.sourceUrl || '' });
    }
  }
  return { deps };
}

// --- k7 [AC3]: exactly one blanket .agents/** silence rule ------------------
{
  const rules = Array.isArray(cfg.packageRules) ? cfg.packageRules : [];
  const hits = rules.filter((r) => Array.isArray(r.matchFileNames) && r.matchFileNames.includes('.agents/**'));
  if (hits.length !== 1) {
    bad(`k7: ${hits.length} packageRules carry matchFileNames ".agents/**", expected exactly 1 — without it the built-in homeassistant-manager leg scans the vendored ha-integration-dev manifest templates (card failures pypi my-hub-api / my-service-api) and PRs against hash-locked skills-lock content (DECISIONS D2)`);
  } else {
    const r = hits[0];
    const keysOk = JSON.stringify(r.matchFileNames) === JSON.stringify(['.agents/**']);
    const enabledOk = r.enabled === false;
    const descOk = typeof r.description === 'string' && r.description.trim() !== '';
    if (keysOk && enabledOk && descOk) ok('k7: one blanket rule, matchFileNames exactly [".agents/**"], enabled === false (boolean), non-empty description (D2)');
    else bad(`k7: the .agents rule is malformed — matchFileNames ${JSON.stringify(r.matchFileNames)} (must be exactly [".agents/**"]), enabled ${JSON.stringify(r.enabled)} (must be boolean false — a string or {} value does not disable), description ${descOk ? 'ok' : 'missing'}`);
  }
}

// --- k8 [AC3 negative pin]: no rule for the superseded grafana-16541 silence
{
  const rules = Array.isArray(cfg.packageRules) ? cfg.packageRules : [];
  const blob = JSON.stringify(rules);
  if (blob.includes('Speedtest Exporter') || blob.includes('16541')) {
    bad(`k8: a packageRule mentions "Speedtest Exporter" or 16541 — the draft's SILENCE choice was superseded by user answer #3 (live-successor replacement in C02); a silence rule here would bury the dead pin instead of fixing it`);
  } else {
    ok('k8: no packageRule references the superseded grafana-16541 silence (C02 replaces the pin at its site instead)');
  }
}

// --- k9 [.agents control]: no custom regex manager extracts deps from .agents
// (the blanket k7 rule is what silences the BUILT-IN homeassistant-manifest
// leg over the same tree — that leg is not executable offline; its coverage
// is pinned by the C01 AC5 dry-run, which must show 0 lookup attempts for
// files under .agents/).
{
  const toRe = (p) => new RegExp(p.slice(1, p.lastIndexOf('/')));
  let targeted = 0, extracted = 0;
  const offenders = [];
  for (const f of agentsFiles) {
    const applying = managers.filter((m) => m.customType === 'regex' && patternsOf(m).some((p) => { try { return toRe(p).test(f); } catch { return false; } }));
    if (!applying.length) continue;
    targeted++;
    const text = read(f);
    for (const m of applying) {
      const res = runPatterns(matchStringsOf(m), text);
      if (res.error) { offenders.push(`${f}: ${res.error}`); continue; }
      extracted += res.deps.length;
      for (const d of res.deps) offenders.push(`${f} -> ${key(d)}`);
    }
  }
  if (offenders.length) bad(`k9: ${offenders.slice(0, 3).join(' ; ')}${offenders.length > 3 ? ` (+${offenders.length - 3} more)` : ''} — a custom regex manager extracts deps from .agents content; the k7 blanket rule must stay, and dev must not add a manager leg that PRs against synced content`);
  else ok(`k9: the ${targeted} tracked .agents files matched by custom-manager filePatterns produce 0 extracted deps (built-in leg silence: k7 rule + AC5 dry-run)`);
}

// --- k10 [AC3 / D10]: permanent dead-annotation enumeration gate -----------
// Supported datasource tokens = what the Dockerfile-facing legs can capture:
// the git-pin group, the containers/*/Dockerfile manager's group, the two
// git-refs legs' datasourceTemplate, and `docker` for FROM-line pins — the
// BUILT-IN dockerfile manager (config:recommended leaves it enabled) tracks
// FROM images under the docker datasource (owner ruling 2026-11-22; live
// witnesses: Renovate's own bumps of data.forgejo.org/forgejo/runner
// 75e7f9083 and of debian:13-slim 966e8ac4f). A datasource=docker
// annotation above an ARG line is still wired by nothing — that stays the
// D10 case. Hardcoded per chunk AC3's verbatim set — derivation from the
// config would admit manager #1's datasourceTemplate=docker, which belongs
// to chart/service templates, not to the Dockerfile-facing capture this
// gate enumerates (how the coder-workspace `datasource=docker` FROM
// annotation was judged dead-in-the-annotation and removed at D10).
const SUPPORTED = ['github-tags', 'github-releases', 'git-refs', 'node-version', 'golang-version', 'forgejo-releases', 'npm', 'docker'];
{
  const dead = [];
  let counted = 0;
  for (const f of dockerfiles) {
    read(f).split('\n').forEach((line, i) => {
      if (!/#\s*renovate:/.test(line)) return;
      counted++;
      const m = /#\s*renovate:\s*datasource=(\S+)(?:\s+registryUrl=\S+)?\s+depName=(\S+)/.exec(line);
      if (!m) { dead.push(`${f}:${i + 1} — "# renovate:" line no manager can parse: ${line.trim()}`); return; }
      if (!SUPPORTED.includes(m[1])) dead.push(`${f}:${i + 1} — dead annotation datasource=${m[1]} depName=${m[2]} (no Dockerfile-facing leg captures it; supported: ${SUPPORTED.join('|')})`);
    });
  }
  if (dead.length) for (const d of dead) bad(`k10: ${d}`);
  else ok(`k10: all ${counted} "# renovate:" annotations across ${dockerfiles.length} tracked Dockerfiles carry a datasource the legs capture (D10 gate)`);
}

// --- k11 [C01 T1/AC1]: the release-notes rule census -------------------------
// The release-notes rules are the tail of packageRules (AD-166 appended 22
// behind the .agents/** kill-switch — its C01 added 23, its C03 deleted the
// no-op golang rule — and AD-218/AD-217/AD-216/AD-224 added dotnet, mariadb,
// MinusPod and node, AD-221 added catthehacker/ubuntu, AD-230 widened the
// vocabulary with matchDepNames on the toolhive-operator rule, and AD-227
// added the gnetId-1860 sourceUrl rule), sharing one
// vocabulary: a match scope, a description, and sourceUrl / changelogUrl /
// fetchChangeLogs in any combination (the census counts carriers, not rules:
// llama-swap, external-dns, mariadb, MinusPod, erpnext (AD-248) and — since
// AD-247's C01 link-only reloader enrichment — reloader carry two fields). AD-229/
// AD-230 widened the match-scope key to matchDepNames on the toolhive-operator
// rule — the D33-1A-style vocabulary expansion, the rule's own shape pinned by
// toolhive-oci-depname-rule.sh. Full census 28 / 17-or-18 / 1 across all 49
// rules (AD-250 C02's link-only golang changelogUrl rule is the 11th
// changelogUrl carrier and AD-234 C02's srsolutions/ilias rule is the 26th
// sourceUrl carrier, the AD-240 docker changelog-source rule the 27th
// sourceUrl + 14th changelogUrl carrier, and AD-278's debian digest-only
// changelogUrl rule the 17th changelogUrl carrier; AD-235 C02 is conditional:
// the seaweedfs carrier's changelogUrl ships only on a gap verdict, so the
// link expectation derives from that rule's own state — both C02 outcomes
// land green, and any carrier outside the sanctioned 17 + optional seaweedfs
// 18th still reddens; AD-226's github-runners hold carries none of
// the three): the tail's
// 26 / 15 / 1 plus the two
// pre-kill-switch carriers enriched in place (rule 5 alpine/helm hold —
// cf-214; rule 8 llama-swap scope rule — AD-207). `versioning` rides three
// carriers: wekan + seaweedfs `semver-coerced` (D33-1A + D35) plus the
// llama-swap unified-vulkan regex (AD-207).
const rules = Array.isArray(cfg.packageRules) ? cfg.packageRules : [];
const NOTES_KEYS = ['description', 'matchDatasources', 'matchUpdateTypes', 'matchPackageNames',
  'matchDepNames', 'matchFileNames', 'sourceUrl', 'changelogUrl', 'fetchChangeLogs', 'versioning'];
const atIdx = (rs, pred) => rs.map((r, i) => (r && pred(r) ? i : -1)).filter((i) => i >= 0);
const census = (rs) => ({
  src: atIdx(rs, (r) => typeof r.sourceUrl === 'string'),
  link: atIdx(rs, (r) => typeof r.changelogUrl === 'string'),
  off: atIdx(rs, (r) => r.fetchChangeLogs === 'off'),
});
const censusText = (c) => `sourceUrl ${c.src.length} / changelogUrl ${c.link.length} / fetchChangeLogs-off ${c.off.length}`;
// AD-235: the seaweedfs changelogUrl enrichment is conditional (C02 ships it
// only on a gap verdict; the round-1 verdict was no-gap), so the link
// expectation derives from the ruled carrier's own state — 17 when it carries
// no changelogUrl, 18 when it does. Deriving from the ONE ruled carrier keeps
// the census live against unrelated carriers while both C02 outcomes land
// green; the enriched value itself is pinned in the k14 leg.
const SW_RELEASES_URL = 'https://github.com/seaweedfs/seaweedfs/releases';
const swRule = rules.find((r) => Array.isArray(r.matchPackageNames)
  && r.matchPackageNames.includes('seaweedfs')
  && r.sourceUrl === 'https://github.com/seaweedfs/seaweedfs');
const swEnriched = !!swRule && typeof swRule.changelogUrl === 'string';
const shapeOk = (c) => c.src.length === 28 && c.link.length === (swEnriched ? 18 : 17) && c.off.length === 1;
{
  const c = census(rules);
  const problems = [];
  if (rules.length !== 49) problems.push(`packageRules has ${rules.length} entries, expected 49 (the 12 rules ahead of AD-166 — indices 0–11, the .agents/** kill-switch at 11 — the 22 AD-166 release-notes rules behind it, plus AD-218's dotnet, AD-217's mariadb, AD-216's MinusPod, AD-224's node, AD-221's catthehacker/ubuntu and AD-227's gnetId-1860 sourceUrl rules (inserted mid-tail at index 32), AD-226's github-runners hold rule inserted at index 39 immediately before catthehacker, which stays last — tail-position law, and AD-250 C02's link-only golang changelogUrl rule inserted at index 39 immediately before the AD-226 github-runners hold, and AD-234 C02's srsolutions/ilias sourceUrl rule inserted at index 40 immediately after the AD-250 golang rule (mid-tail behind every pinned slot, catthehacker stays last), and AD-248 C02's erpnext helm link-only rule inserted at index 35, loki-adjacent (same helm/link-only class), shifting golang from index 39 to 40 and the AD-234 rule from index 40 to 41 — all arrivals coexist, catthehacker stays last, and AD-228 inserts the apache/tika changelogUrl rule as the 45th, last in the tail after catthehacker (AD-248's arrival never displaced it), and the AD-240 docker changelog-source rule is the 46th, inserted at index 42 immediately before the github-runners hold rule (docker==hold-1), and AD-280 C02's busybox link-only changelogUrl rule is the 47th, inserted at index 43 immediately before the github-runners hold rule (busybox==hold-1; tika stays last — owner-owned tail), and and AD-279 C03's gpt-researcher link-only rule is the 48th, inserted at index 45 between the github-runners hold and catthehacker (tail-position law; tika stays last — owner-owned tail), and AD-278's debian digest-only changelogUrl rule is the 49th, inserted at index 46 immediately before catthehacker (the AD-228 tika tail stays last — owner-owned)`);
  if (!shapeOk(c)) problems.push(`expected 28 sourceUrl + ${swEnriched ? 18 : 17} changelogUrl + 1 fetchChangeLogs-off rule, got ${censusText(c)}`);
  const killIdx = rules.findIndex((r) => Array.isArray(r.matchFileNames) && r.matchFileNames.includes('.agents/**'));
  const notesIdx = [...c.src, ...c.link, ...c.off];
  // The sanctioned pre-kill-switch carriers are exactly the two in-place
  // enrichments — rule 5 (alpine/helm hold, cf-214 sourceUrl) and rule 8
  // (llama-swap scope rule, AD-207 sourceUrl+changelogUrl). The slot law this
  // leg guarded — appended rules never shift the pinned baseline slots — is
  // enforced by the k2/v3 byte-identity pins (all at index <= killIdx); any
  // other carrier ahead of the kill-switch is a release-notes field landed on
  // a baseline rule outside the sanctioned pair.
  const ahead = [...new Set(notesIdx.filter((i) => killIdx >= 0 && i < killIdx))].sort((a, b) => a - b);
  if (JSON.stringify(ahead) !== JSON.stringify([5, 8])) problems.push(`pre-kill-switch release-notes carriers are ${ahead}, expected exactly [5, 8] — the alpine/helm hold (cf-214) and the llama-swap scope rule (AD-207), enriched in place; the appended tail stays behind the .agents/** kill-switch so the earlier rules keep the slots the count and byte-identity pins in forgejo-move-config.sh and services-values-pins.sh rely on`);
  for (const i of notesIdx) {
    // The T1 key vocabulary governs the appended release-notes rules (the
    // tail); the pre-kill-switch carriers are hold/scope rules whose own
    // vocabulary (rule 5's allowedVersions hold) the k2/v3 byte-identity pins
    // bind — an allowedVersions there is the hold's law, not a leak.
    if (i > killIdx) {
      const outside = Object.keys(rules[i]).filter((k) => !NOTES_KEYS.includes(k));
      if (outside.length) problems.push(`rule ${i} carries ${outside.join(', ')} — no key outside ${NOTES_KEYS.join('/')} may appear in a new rule (T1)`);
    }
    if (!(typeof rules[i].description === 'string' && rules[i].description.trim())) problems.push(`rule ${i} carries no description — every rule in this file has one, and descriptions are what explain_config shows`);
  }
  const templatedSrc = c.src.filter((i) => rules[i].sourceUrl.includes('{{'));
  if (templatedSrc.length) problems.push(`rules ${templatedSrc} template their sourceUrl — T1 requires literals: packageRule-stage template resolution for sourceUrl is unverified in 44.181.5 (RESEARCH Q2)`);
  const templatedLink = c.link.filter((i) => rules[i].changelogUrl.includes('{{'));
  if (templatedLink.length !== 1) problems.push(`${templatedLink.length} changelogUrl rules are templated, expected exactly 1 — the custom.grafana-dashboards {{packageName}} link; the Loki rule is a literal URL`);
  const looseOff = c.off.filter((i) => JSON.stringify(rules[i].matchUpdateTypes) !== JSON.stringify(['digest']));
  if (looseOff.length) problems.push(`rules ${looseOff} set fetchChangeLogs off without scoping matchUpdateTypes to exactly ["digest"] — the hygiene rule (D16) must not silence version updates`);
  // D33-1A widened the vocabulary with `versioning`; D35 ruled the coerced
  // carrying set to exactly {wekan, seaweedfs}. AD-207 added a third carrier
  // in place — the llama-swap scope rule's unified-vulkan regex, the rule's
  // own versioning predating its release-notes fields. The census keeps the
  // exception bounded — an unbounded key is a silent hole.
  const vers = [...new Set(notesIdx.filter((i) => rules[i].versioning !== undefined))];
  const coerced = vers.filter((i) => rules[i].versioning === 'semver-coerced');
  const regexed = vers.filter((i) => typeof rules[i].versioning === 'string' && rules[i].versioning.startsWith('regex:'));
  const versOk = vers.length === 3
    && JSON.stringify(coerced.map((i) => rules[i].matchPackageNames).sort()) === JSON.stringify([['seaweedfs'], ['wekan']])
    && regexed.length === 1
    && JSON.stringify(rules[regexed[0]].matchPackageNames) === JSON.stringify(['ghcr.io/mostlygeek/llama-swap']);
  if (!versOk) problems.push(`notes rules carrying versioning: ${JSON.stringify(vers.map((i) => [rules[i].matchPackageNames, rules[i].versioning]))} — exactly wekan + seaweedfs "semver-coerced" (D33-1A, D35) plus the llama-swap unified-vulkan regex (AD-207)`);
  if (problems.length) for (const pr of problems) bad(`k11: ${pr}`);
  else ok(`k11: the ${rules.length} rules carry ${censusText(c)}, the tail sits after the .agents/** kill-switch (the two pre-kill-switch carriers are the sanctioned in-place enrichments), and the tail stays inside the T1 key vocabulary with versioning on the ruled carriers only (wekan + seaweedfs semver-coerced — D33-1A + D35 — plus the llama-swap regex, AD-207)`);
}

// --- k12 [C01 T2/AC6]: the dead override manager must not come back ----------
{
  const offenders = [];
  managers.forEach((m, i) => {
    for (const text of matchStringsOf(m)) {
      if (text.includes('sourceUrl')) offenders.push(`leg ${i} captures sourceUrl (${text})`);
      else if (/changelog/i.test(text)) offenders.push(`leg ${i} parses the retired "# changelog:" grammar (${text})`);
    }
  });
  if (offenders.length) for (const o of offenders) bad(`k12: ${o} — a regex manager copies only its validMatchFields groups, so the capture is dropped in silence: the annotation reads as wired and delivers no notes (AD-166 D08)`);
  else ok(`k12: none of the ${managers.length} customManager legs captures sourceUrl or the retired "# changelog:" grammar — packageRules are the only release-notes override`);
}

// --- k13 [C01 T3/AC6]: no retired-annotation line survives a Chart.yaml ------
{
  const hits = [];
  for (const f of chartYamls) {
    read(f).split('\n').forEach((line, i) => {
      if (/#\s*(changelog|sourceUrl)\s*:/.test(line)) hits.push(`${f}:${i + 1}: ${line.trim()}`);
    });
  }
  if (hits.length) for (const h of hits) bad(`k13: ${h} — no manager reads it since C01 deleted leg #9, so it is inert config: delete the line (T3) or, for prose, reword it away from the annotation grammar (T4)`);
  else ok(`k13: no "# changelog:" or "# sourceUrl:" comment line in any of the ${chartYamls.length} tracked Chart.yaml files`);
}

// --- k14 [C01 T1 rule 1]: the wekan rule names the home chart's helm deps ----
// The built-in helmv3 manager sets depName to the dependency's name field and
// ignores the alias, so the rule must name wekan and be scoped to the file that
// declares the split wekan pods (OQ4, D10). D35 adds the seaweedfs counterpart
// here: the rule located by its upstream sourceUrl must carry the same
// semver-coerced versioning (0/6 tag pairs under the helm default, 6/6
// coerced; compare-links-only, the same fix class as wekan).
{
  const wk = rules.filter((r) => Array.isArray(r.matchPackageNames) && r.matchPackageNames.includes('wekan')
    && typeof r.sourceUrl === 'string');
  const sw = rules.filter((r) => Array.isArray(r.matchPackageNames) && r.matchPackageNames.includes('seaweedfs')
    && r.sourceUrl === 'https://github.com/seaweedfs/seaweedfs');
  const ENTRY = /^\s*-\s+name:/;
  const home = read(homeChart).split('\n');
  const deps = [];
  for (let i = 0; i < home.length; i++) {
    if (!/^\s*-\s+name:\s*wekan\s*$/.test(home[i])) continue;
    let version = '', repository = '';
    for (let j = i + 1; j < home.length && !ENTRY.test(home[j]); j++) {
      const v = /^\s*version:\s*(\S+)\s*$/.exec(home[j]);
      if (v) version = v[1];
      const rep = /^\s*repository:\s*(\S+)\s*$/.exec(home[j]);
      if (rep) repository = rep[1];
    }
    deps.push({ line: i + 1, version, repository });
  }
  const problems = [];
  if (wk.length !== 1) problems.push(`${wk.length} packageRules name wekan and carry a sourceUrl, expected exactly 1 (T1 rule 1)`);
  if (!deps.length) problems.push(`${homeChart} declares no "- name: wekan" dependency — the scoped rule would be dead config`);
  const malformed = deps.filter((d) => !/^\d[\w.+-]*$/.test(d.version) || !/^https?:\/\//.test(d.repository));
  if (malformed.length) problems.push(`${homeChart} wekan deps ${JSON.stringify(malformed)} are not the name/version/repository trio the built-in helmv3 manager tracks`);
  if (wk.length === 1 && !problems.length) {
    if (JSON.stringify(wk[0].matchDatasources) !== JSON.stringify(['helm'])) problems.push(`the wekan rule's matchDatasources is ${JSON.stringify(wk[0].matchDatasources)}, expected ["helm"]`);
    if (JSON.stringify(wk[0].matchFileNames) !== JSON.stringify(['services/home/prod/**'])) problems.push(`the wekan rule's matchFileNames is ${JSON.stringify(wk[0].matchFileNames)}, expected ["services/home/prod/**"] (OQ4 keeps the compare-links-only rule on this file)`);
    if (wk[0].sourceUrl !== 'https://github.com/wekan/wekan') problems.push(`the wekan rule's sourceUrl is ${JSON.stringify(wk[0].sourceUrl)}, expected "https://github.com/wekan/wekan"`);
    if (wk[0].versioning !== 'semver-coerced') problems.push(`the wekan rule's versioning is ${JSON.stringify(wk[0].versioning)}, expected "semver-coerced" (D33-1A: under the inherited helm default 0 of 29 tag pairs resolve, which is what suppresses the whole Release Notes section)`);
  }
  if (sw.length !== 1) problems.push(`${sw.length} packageRules name seaweedfs with sourceUrl https://github.com/seaweedfs/seaweedfs, expected exactly 1 (D35)`);
  else if (sw[0].versioning !== 'semver-coerced') problems.push(`the seaweedfs rule's versioning is ${JSON.stringify(sw[0].versioning)}, expected "semver-coerced" (D35: 0 of 6 tag pairs resolve under the inherited helm default — the wekan lesson)`);
  // AD-235 branch-aware: when the conditional enrichment ships, the rule
  // carries the literal releases link; when it does not, absence IS the
  // recorded no-op verdict — neither state fails, a third URL does.
  if (sw.length === 1 && sw[0].changelogUrl !== undefined && sw[0].changelogUrl !== SW_RELEASES_URL) {
    problems.push(`the seaweedfs rule's changelogUrl is ${JSON.stringify(sw[0].changelogUrl)}, expected ${SW_RELEASES_URL} when the AD-235 enrichment ships (link-only; absent = the recorded no-op verdict)`);
  }
  if (problems.length) for (const pr of problems) bad(`k14: ${pr}`);
  else ok(`k14: the wekan rule (${wk[0].sourceUrl}, ${JSON.stringify(wk[0].matchFileNames)}) names the ${deps.length} wekan deps of ${homeChart} (version ${deps.map((d) => d.version).join('/')}), and the seaweedfs rule is semver-coerced (D35), changelogUrl ${sw.length === 1 && typeof sw[0].changelogUrl === 'string' ? 'present (AD-235 enrichment shipped)' : 'absent (AD-235 no-op verdict)'}`);
}

// --- k15 mutation [C01 AC1]: the k11 census is live, not vacuous -------------
{
  const c = census(rules);
  if (!shapeOk(c)) bad(`k15: mutation not runnable — the k11 shape (28/17/1) has not landed (${censusText(c)}); this line goes green in the commit k11 does`);
  else {
    const without = (i) => census(rules.filter((_, j) => j !== i));
    const after = [without(c.src[0]), without(c.link[0]), without(c.off[0])];
    if (after.some(shapeOk)) bad(`k15: mutation dead — dropping one release-notes rule still reads ${after.map(censusText).join(' ; ')}; the census would pass on a config that is missing rules`);
    else ok(`k15: mutation live — dropping one sourceUrl / changelogUrl / digest-off rule reads ${after.map(censusText).join(' ; ')} (k11 reddens on each)`);
  }
}

console.log(`=== chart-yaml-legs: ${pass} passed, ${fail} failed ===`);
process.exit(fail === 0 ? 0 : 1);
EOF

node "$TMPDIR_LEGS/check.mjs" "$RENOVATE" \
  --charts "${CHART_YAMLS[@]}" \
  --home "$HOME_CHART" \
  --dockerfiles "${REAL_DOCKERFILES[@]}" \
  --agents "${AGENTS_FILES[@]}"
