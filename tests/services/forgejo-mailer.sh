#!/usr/bin/env bash
# Focused acceptance for cf-206 C01 (2026-12-cf-206-feat-forgejo-email-smtp-relay):
# the infra Forgejo mailer config reaches the rendered app.ini with
# SMTP_PORT=587 and watcher notifications on. Criteria 1-4 + 6 of
# chunks/C01.md: the static legs parse custom-values/infra/prod-values.yaml,
# the render leg proves the deep-merge into the infra-forgejo-inline-config
# Secret's stringData.
#
# The dependency build + render run on a COPY under /tmp/opencode (repo
# convention: charts/**/charts is gitignored). The chart's only dep is the
# OCI forgejo chart, so no services/** umbrella build — and no curatedforest
# helm repo entry — is involved; that is what keeps this suite runnable while
# infra-forgejo.sh is red at t1 on the proxy-local lock skew.
#
# The render leg supplies all FIVE bitwardenIds.forgejo* keys as --set
# dummies (forgejo-s3 included — the infra slice declares it, dev's does
# not): the dummies keep the real Bitwarden UUIDs out of the render. The
# release name must be infra-forgejo — without it the Secret renders as
# forgejo-inline-config and would not match the ArgoCD release.
#
# helm discovery mirrors tests/services/infra-forgejo.sh; an unreachable OCI
# registry skips (not fails) the render leg, the static legs still run.
#
# Run from the repo root (or anywhere in the worktree):
#   bash tests/services/forgejo-mailer.sh
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

FORGEJO_CHART="charts/forgejo"
INFRA_CV="custom-values/infra/prod-values.yaml"

checks=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

ok() {
  checks=$((checks + 1))
  printf 'ok: %s\n' "$1"
}

skip() {
  printf 'skip: %s\n' "$1" >&2
}

# --- helm discovery (infra-forgejo.sh convention) ---------------------------
find_helm() {
  local cand
  if [ -n "${HELM_BIN:-}" ] && [ -x "${HELM_BIN}" ]; then
    printf '%s' "$HELM_BIN"
    return 0
  fi
  if command -v helm >/dev/null 2>&1; then
    command -v helm
    return 0
  fi
  if [ -x /home/coder/.local/bin/helm ]; then
    printf '%s' "/home/coder/.local/bin/helm"
    return 0
  fi
  cand=$(find /tmp/opencode -maxdepth 4 -type f -name helm -perm -u+x 2>/dev/null | head -n 1 || true)
  if [ -n "$cand" ]; then
    printf '%s' "$cand"
    return 0
  fi
  return 1
}

download_helm() {
  local version=3.21.4 arch dir tar expected
  command -v curl >/dev/null 2>&1 || return 1
  command -v tar >/dev/null 2>&1 || return 1
  case "$(uname -m)" in
    x86_64) arch=amd64 ;;
    aarch64 | arm64) arch=arm64 ;;
    *) return 1 ;;
  esac
  dir=/tmp/opencode/forgejo-mailer-helm-download
  mkdir -p "$dir"
  tar="$dir/helm-v${version}-linux-${arch}.tar.gz"
  curl -fsSL --max-time 120 -o "$tar" \
    "https://get.helm.sh/helm-v${version}-linux-${arch}.tar.gz" >/dev/null 2>&1 || return 1
  curl -fsSL --max-time 30 -o "${tar}.sha256sum" "https://get.helm.sh/helm-v${version}-linux-${arch}.tar.gz.sha256sum" >/dev/null 2>&1 || return 1
  (cd "$dir" && sha256sum -c "$(basename "$tar").sha256sum" >/dev/null 2>&1) || return 1
  tar -xzf "$tar" -C "$dir" || return 1
  expected=$(find "$dir" -type f -name helm -perm -u+x | head -n 1 || true)
  [ -n "$expected" ] || return 1
  printf '%s' "$expected"
}

helm_bin=$(find_helm || true)
[ -n "$helm_bin" ] || helm_bin=$(download_helm || true)

WORK=$(mktemp -d /tmp/opencode/forgejo-mailer.XXXXXX)

# Copy the forgejo chart into WORK and helm-dependency-build it there. Prints
# the copy path on success; on a registry-unreachable failure writes a flag
# file (a subshell cannot set the parent's skip variable) and prints a skip
# note, leaving stdout empty.
build_copy() {
  local chart="$1" flagfile="$2"
  local copy="$WORK/$(printf '%s' "$chart" | tr '/' '_')"
  cp -R "$chart"/. "$copy"/
  local log="$copy/dependency-build.log"
  if ! (cd "$copy" && "$helm_bin" dependency build .) >"$log" 2>&1; then
    if grep -qiE 'dial tcp|no such host|connection refused|TLS handshake|network is unreachable|Failed to download|failed to fetch|could not download' "$log"; then
      : >"$flagfile"
      printf 'skip: render leg: helm dependency build could not reach the registry for %s here (log kept at %s)\n' "$chart" "$log" >&2
      return 0
    fi
    tail -n 30 "$log" >&2
    printf 'FAIL: render leg: helm dependency build failed for %s (log kept at %s)\n' "$chart" "$log" >&2
    exit 1
  fi
  printf '%s' "$copy"
}

# --- t1: static mailer + service keys in the infra custom-values ------------
# Criterion 1: SMTP_PORT "587" beside the four pre-existing mailer keys.
# Criterion 2: service.ENABLE_NOTIFY_MAIL true (watcher/event mail defaults
# off in Forgejo 17 and needs this flag on top of [mailer] ENABLED).
if python3 - "$INFRA_CV" "$WORK/t1-count" <<'PY'
import sys, yaml

src, count_file = sys.argv[1], sys.argv[2]
ok_n = 0

def ok(msg):
    global ok_n
    ok_n += 1
    print(f'ok: {msg}')

def bad(msg):
    print(f'FAIL: t1: {msg}', file=sys.stderr)
    sys.exit(1)

with open(src) as f:
    d = yaml.safe_load(f) or {}

cfg = (((d.get('forgejo') or {}).get('forgejo') or {}).get('gitea') or {}).get('config')
if not isinstance(cfg, dict):
    bad(f'{src} has no forgejo.forgejo.gitea.config block to carry the mailer config')

mailer = cfg.get('mailer')
if not isinstance(mailer, dict):
    bad('no forgejo.forgejo.gitea.config.mailer block')

# str() on SMTP_PORT so a quoted "587" and a bare 587 both satisfy criterion 1;
# the rendered app.ini carries the same line either way.
if str(mailer.get('SMTP_PORT')) != '587':
    bad(f"mailer.SMTP_PORT is {mailer.get('SMTP_PORT')!r}, expected \"587\" (without it Forgejo 17 infers port 25, which the relay does not serve)")
for k, v in (('ENABLED', True), ('SMTP_ADDR', 'smtp-relay-mail'),
             ('FROM', 'git@spencerslab.com'), ('PROTOCOL', 'smtp')):
    if mailer.get(k) != v:
        bad(f'mailer.{k} is {mailer.get(k)!r}, expected {v!r} (pre-existing key must survive the change)')
ok('t1: mailer block carries SMTP_PORT "587" beside ENABLED/SMTP_ADDR/FROM/PROTOCOL (criterion 1)')

svc = cfg.get('service')
if not isinstance(svc, dict):
    bad('no forgejo.forgejo.gitea.config.service block — ENABLE_NOTIFY_MAIL has no home in the infra slice')
if svc.get('ENABLE_NOTIFY_MAIL') is not True:
    bad(f'service.ENABLE_NOTIFY_MAIL is {svc.get("ENABLE_NOTIFY_MAIL")!r}, expected true')
ok('t1: service.ENABLE_NOTIFY_MAIL is true (criterion 2)')

with open(count_file, 'w') as f:
    f.write(str(ok_n))
PY
then
  checks=$((checks + $(cat "$WORK/t1-count")))
else
  exit 1
fi

# --- t2: no-new-secret (static) ----------------------------------------------
# Criterion 6: the change adds no OVERRIDE_VIA_CUSTOM_VALUES sentinel and no
# new bitwardenIds key. Pinned here because infra-forgejo.sh t6 — which also
# pins the exact five-key set — is red at HEAD on the proxy-local lock skew
# and never reaches that leg on this branch.
if python3 - "$INFRA_CV" "$WORK/t2-count" <<'PY'
import sys, yaml

src, count_file = sys.argv[1], sys.argv[2]
ok_n = 0
SENTINEL = 'OVERRIDE_VIA_CUSTOM_VALUES'
WANT = {'forgejo', 'forgejo-admin', 'forgejo-pg', 'forgejo-sso', 'forgejo-s3'}

def ok(msg):
    global ok_n
    ok_n += 1
    print(f'ok: {msg}')

def bad(msg):
    print(f'FAIL: t2: {msg}', file=sys.stderr)
    sys.exit(1)

raw = open(src).read()
if SENTINEL in raw:
    bad(f'{src} carries the {SENTINEL} sentinel (criterion 6: the change adds none — the relay needs no client auth)')
with open(src) as f:
    d = yaml.safe_load(f) or {}
fbw = ((d.get('forgejo') or {}).get('bitwardenIds'))
if not isinstance(fbw, dict):
    bad('no forgejo.bitwardenIds block to pin')
if set(fbw) != WANT:
    bad(f'forgejo.bitwardenIds keys are {sorted(fbw)}, expected exactly {sorted(WANT)} (no key may be added)')
ok('t2: no OVERRIDE_VIA_CUSTOM_VALUES sentinel and forgejo.bitwardenIds still exactly the 5 expected keys (criterion 6)')

with open(count_file, 'w') as f:
    f.write(str(ok_n))
PY
then
  checks=$((checks + $(cat "$WORK/t2-count")))
else
  exit 1
fi

# --- t3: render proof (criterion 3) -------------------------------------------
# The release name infra-forgejo and the five bitwardenIds dummies are law
# (plan Commands); stringData carries one KEY=value line per ini key, keyed
# by section name.
skip_helm=0
if [ -z "$helm_bin" ]; then
  skip "t3: render leg not run — no helm binary on PATH or in /tmp/opencode, and none could be downloaded (run the plan's Commands manually)"
  skip_helm=1
else
  fj_copy=$(build_copy "$FORGEJO_CHART" "$WORK/fj-skip")
  [ -f "$WORK/fj-skip" ] && skip_helm=1
fi

if [ "$skip_helm" -eq 0 ]; then
  block="$WORK/infra-forgejo-block.yaml"
  if ! python3 - "$INFRA_CV" "$block" <<'PY'
import sys, yaml

src, dst = sys.argv[1], sys.argv[2]
with open(src) as f:
    d = yaml.safe_load(f)
block = (d or {}).get('forgejo')
if not isinstance(block, dict):
    print(f'FAIL: t3: {src} has no top-level forgejo: block to extract', file=sys.stderr)
    sys.exit(1)
with open(dst, 'w') as f:
    yaml.safe_dump(block, f)
PY
  then
    exit 1
  fi

  render_out="$WORK/render.yaml"
  render_err="$WORK/render.err"
  if ! "$helm_bin" template infra-forgejo "$fj_copy" -f "$block" \
    --set bitwardenIds.forgejo=u --set bitwardenIds.forgejo-admin=u \
    --set bitwardenIds.forgejo-pg=u --set bitwardenIds.forgejo-sso=u \
    --set bitwardenIds.forgejo-s3=u --set domain=spencerslab.com \
    >"$render_out" 2>"$render_err"; then
    tail -n 30 "$render_err" >&2
    fail "t3: helm template of $FORGEJO_CHART with the infra forgejo: block failed (log kept at $render_err)"
  fi
  [ -s "$render_out" ] || fail "t3: the render produced nothing"

  if python3 - "$render_out" "$WORK/t3-count" <<'PY'
import sys, yaml

render, count_file = sys.argv[1], sys.argv[2]
ok_n = 0

def ok(msg):
    global ok_n
    ok_n += 1
    print(f'ok: {msg}')

def bad(msg):
    print(f'FAIL: t3: {msg}', file=sys.stderr)
    sys.exit(1)

try:
    with open(render) as f:
        docs = [d for d in yaml.safe_load_all(f) if d]

    secs = [d for d in docs
            if d.get('kind') == 'Secret'
            and (d.get('metadata') or {}).get('name', '').endswith('inline-config')]
    if len(secs) != 1:
        bad(f'expected exactly 1 inline-config Secret in the render, found {len(secs)} (release name must be infra-forgejo)')
    sd = secs[0].get('stringData') or {}

    def section(name):
        kv = {}
        for line in (sd.get(name) or '').splitlines():
            line = line.strip()
            if not line:
                continue
            k, _, v = line.partition('=')
            kv[k] = v
        return kv

    mailer = section('mailer')
    want_mailer = {'ENABLED': 'true', 'SMTP_ADDR': 'smtp-relay-mail',
                   'FROM': 'git@spencerslab.com', 'PROTOCOL': 'smtp',
                   'SMTP_PORT': '587'}
    for k, v in want_mailer.items():
        if mailer.get(k) != v:
            bad(f'stringData.mailer {k} is {mailer.get(k)!r}, expected {v!r}')
    ok('t3: rendered [mailer] carries SMTP_PORT=587 beside the four pre-existing keys (criterion 3)')

    service = section('service')
    want_service = {'ENABLE_NOTIFY_MAIL': 'true',
                    'ALLOW_ONLY_EXTERNAL_REGISTRATION': 'true',
                    'DISABLE_REGISTRATION': 'false'}
    for k, v in want_service.items():
        if service.get(k) != v:
            bad(f'stringData.service {k} is {service.get(k)!r}, expected {v!r} (the slice deep-merges over the chart service: block, it does not replace it)')
    ok('t3: rendered [service] carries ENABLE_NOTIFY_MAIL=true alongside the chart keys (deep-merge, criterion 3)')

    with open(count_file, 'w') as f:
        f.write(str(ok_n))
except SystemExit:
    raise
except Exception as e:
    bad(f'the render could not be evaluated ({type(e).__name__}: {e})')
PY
  then
    checks=$((checks + $(cat "$WORK/t3-count")))
  else
    exit 1
  fi
fi

# A successful run is the only moment the /tmp workspace can go — a failed
# run keeps it so every "log kept at" pointer still resolves.
rm -rf "$WORK"

printf 'PASS: forgejo-mailer checks (%d ok)\n' "$checks"