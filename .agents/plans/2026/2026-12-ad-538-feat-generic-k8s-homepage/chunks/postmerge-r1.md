# Post-merge fix lane — review-chunk r1 (2027-01-01)

Verdict: **APPROVED**. Diff under review: 29caced7f (scripts/forgejo-helm-repo-add.sh)
+ ea153c298 (services/proxy-local/prod/values.yaml), base 7a4954332 (main squash of
#702), tip ea153c298. No chunk sheet — the brief lives in STATE.json
`postmerge_2027_01_01`; findings land here for the file bus.

- **Guard sim tree-wide**: 91 URL-shaped rows scanned (85 https / 5 oci / 1 file);
  exactly 1 SCAN-SEES file:// row (charts/homepage generic-k8s), 0 WOULD-ADD
  file://, 0 WOULD-ADD oci://, all 85 https rows still register (homepage
  app-template; the three charts/base rows). awk scan byte-unchanged — the shell
  guard is the single carve point; every `helm repo add` in CI lives in this one
  script and build cells + the publisher invoke only it. `bash -n` clean.
- **t21 verbatim** (extracted suite lines 1612-1782, executed from repo root):
  exit 0. KNOWN gap (recorded, not this lane's): t21's fixture set has no file://
  arm — the new carve is untested at suite level until the owner-lane test wave
  (dev lane is test-denied).
- **Bundle + standalone render** (load-bearing proof): `helm dependency update
  charts/homepage` green with Chart.lock BYTE-IDENTICAL (sha256
  20ea9d8dada7… before == after; git diff empty) and Chart.yaml unmoved; `helm
  package` artifact ships `homepage/charts/generic-k8s/` as exactly 11 UNPACKED
  entries (helm 3.16.4 vendors subcharts as trees, not tgz members) incl. all six
  templates + schema. Render from a NEUTRAL dir (/tmp, no charts/ reachable) off
  the tgz path: `--set generic-k8s.eso.items.lidarr=test-uuid-1234` emits the
  homepage-widgets ExternalSecret (`# Source:
  homepage/charts/generic-k8s/templates/externalsecret.yaml`) with literal key
  HOMEPAGE_VAR_LIDARR, bitwarden-login storeRef, quartet, 1h, creationPolicy
  Owner; bare render emits ZERO widget-ES objects (only the optional envFrom ref
  at line 236) — the sentinel-guard story survives the bundle.
- **Pin drop shape**: ea153c298 deletes exactly ONE line (0+/1-). Live homepage
  `charts:` element key set = blackbox-exporter's #721-converged shape
  ({namespace, ServerSideApply}) both in source and in the base-generator scratch
  render (key sets IDENTICAL incl. generator-injected values/serviceName);
  commented `#version:`/`#repository:` renovate-slot lines byte-untouched;
  base-generator render + proxy-local umbrella render carry 0 `ad-538` revision
  hits; `grep -r ad-538-feat-generic-k8s-homepage services/ custom-values/
  charts/` = 0 hits.
- **t4 pre-existence PROVEN**: the t4 python extracted verbatim from the suite
  dies IDENTICAL red on the 7a4954332 base blob and on the HEAD tree
  (`changes.runs-on is 'ubuntu-26.04'` vs the suite's legacy LABELS set) —
  main-side drift of the suite against AD-226 C02, `.forgejo/` byte-identical
  across the review range, correctly untouched here. PR friction box: name it;
  the re-pin is an owner/test-wave leg.
- **Suites/gates**: `bash tests/base-appset-revision/surface.sh` 6 ok PASS;
  `bash tests/argocd-fanout/disposal.sh` 7 ok PASS (d7 clean on this diff scope);
  `npx rulesync generate --check` up-to-date; `npx aislop ci --changes --base
  7a4954332` exit 0 — 264 files, 0 errors 0 warnings.
- **Commit law**: both subjects open `AD-538 bug:`; `Card: AD-538
  ad-538-bug-repo-add-file-guard` parses via `git interpret-trailers --parse` on
  all three branch commits (incl. the coord b56401c03 plans-record); bodies carry
  no merge/push/rebase/squash/close action verbs and no closing magic keywords
  (`#702 landed` is a dated fact, not a claim); NOTHING pushed — `git ls-remote
  --heads origin` has no ref for the branch, origin/main == base == 7a4954332;
  tree clean apart from the coord's live STATE.json row (excluded per coord
  amendment).
- **Scope honesty**: exactly the two files under review; the header comment
  rewrite carries the why, the date (2027-01-01), the run (4394) and the ticket
  (AD-538); no test edits; no unrelated refactors.

Findings: no blocker, no major. No minors. One nit recorded for close-out: the
`ls -d charts/*/` + unquoted `$dir` idiom in the script predates this diff and
stays (one branch, one concern).
