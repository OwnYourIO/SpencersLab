#!/bin/sh
# GGUF import attempt for the spellbreak Glimmer lane (AD-519).
# POSIX sh only (busybox ash). Ports the C02 workflow import logic:
# HF listing/selection, help-gated flag greps, exit-code capture, and
# rad-info checks. The only new logic is help-gated --arch and busybox
# applet fallbacks for tools the base image ships only as applets.
# No secrets, no push, no upload, no writes outside $WORK_DIR.

QUANT=${QUANT:-Q4_K_M}
ARCH=${ARCH:-museglimmer}
ATTEMPT_MODE=${ATTEMPT_MODE:-full}
WORK_DIR=${WORK_DIR:-/work}
HF_REPO=${HF_REPO:-spellbreak/Muse-Glimmer-1.5-30B-uncensored-GGUF}

RAD_CONVERT=/opt/radiance/bin/rad-convert
RAD_INFO=/opt/radiance/bin/rad-info
HELP_FILE=$WORK_DIR/rad-convert-help.txt
IMPORT_LOG=$WORK_DIR/import.log
RAD_INFO_FILE=$WORK_DIR/rad-info.txt

echo "QUANT=$QUANT"
echo "ARCH=$ARCH"
echo "ATTEMPT_MODE=$ATTEMPT_MODE"
echo "WORK_DIR=$WORK_DIR"
echo "HF_REPO=$HF_REPO"

case "$ATTEMPT_MODE" in
  full|help-only) ;;
  *)
    echo "unknown ATTEMPT_MODE: $ATTEMPT_MODE (valid: full, help-only)" >&2
    exit 1
    ;;
esac

fail_missing() {
  echo "missing required tool: $1" >&2
  exit 1
}

command -v curl >/dev/null 2>&1 || fail_missing curl
command -v jq >/dev/null 2>&1 || fail_missing jq
[ -x /bin/sh ] || fail_missing /bin/sh
[ -x "$RAD_CONVERT" ] || fail_missing "$RAD_CONVERT"
[ -x "$RAD_INFO" ] || fail_missing "$RAD_INFO"

# Applet resolution: bare commands win when present; otherwise the base
# image's busybox applet is the only copy. Fail loud naming the tool.
SHA256_MODE=""
if command -v sha256sum >/dev/null 2>&1; then
  SHA256_MODE=bare
elif command -v busybox >/dev/null 2>&1 && busybox sha256sum /dev/null >/dev/null 2>&1; then
  SHA256_MODE=busybox
else
  fail_missing "sha256sum (bare or busybox sha256sum)"
fi

STAT_MODE=""
if command -v stat >/dev/null 2>&1; then
  STAT_MODE=bare
elif command -v busybox >/dev/null 2>&1 && busybox stat -c %s /dev/null >/dev/null 2>&1; then
  STAT_MODE=busybox
else
  fail_missing "stat (bare or busybox stat)"
fi

DF_MODE=""
if command -v df >/dev/null 2>&1; then
  DF_MODE=bare
elif command -v busybox >/dev/null 2>&1 && busybox df -h >/dev/null 2>&1; then
  DF_MODE=busybox
else
  fail_missing "df (bare or busybox df)"
fi

FREE_MODE=""
if command -v free >/dev/null 2>&1; then
  FREE_MODE=bare
elif command -v busybox >/dev/null 2>&1 && busybox free >/dev/null 2>&1; then
  FREE_MODE=busybox
else
  fail_missing "free (bare or busybox free)"
fi

do_sha256() {
  if [ "$SHA256_MODE" = busybox ]; then
    busybox sha256sum "$@"
  else
    sha256sum "$@"
  fi
}

do_stat_size() {
  if [ "$STAT_MODE" = busybox ]; then
    busybox stat -c %s "$1"
  else
    stat -c %s "$1"
  fi
}

do_df() {
  if [ "$DF_MODE" = busybox ]; then
    busybox df -h "$@"
  else
    df -h "$@"
  fi
}

do_free() {
  if [ "$FREE_MODE" = busybox ]; then
    busybox free "$@"
  else
    free "$@"
  fi
}

# Print the resolved tool inventory before any download, as the C02 diag did.
do_df
do_free
if command -v id >/dev/null 2>&1; then
  id
elif command -v busybox >/dev/null 2>&1; then
  busybox id
else
  echo "missing required tool: id (bare or busybox id)" >&2
  exit 1
fi

if ! mkdir -p "$WORK_DIR" 2>/dev/null; then
  echo "WORK_DIR not creatable: $WORK_DIR" >&2
  exit 1
fi
if [ ! -d "$WORK_DIR" ]; then
  echo "WORK_DIR is not a directory: $WORK_DIR" >&2
  exit 1
fi
PROBE_FILE=$WORK_DIR/.write-probe.$$
if ! printf 'probe\n' > "$PROBE_FILE" 2>/dev/null; then
  echo "WORK_DIR is not writable: $WORK_DIR (chown the mount to uid 65532, or run with --user 0)" >&2
  exit 1
fi
rm -f "$PROBE_FILE"

"$RAD_CONVERT" --help > "$HELP_FILE" 2>&1
help_rc=$?
if [ "$help_rc" -ne 0 ]; then
  echo "rad-convert --help failed (exit $help_rc)" >&2
  exit "$help_rc"
fi
if [ ! -s "$HELP_FILE" ]; then
  echo "rad-convert --help produced no output" >&2
  exit 1
fi
echo "rad-convert --help captured to $HELP_FILE"

if [ "$ATTEMPT_MODE" = help-only ]; then
  echo "ATTEMPT_MODE=help-only: stopping after --help capture"
  exit 0
fi

HF_JSON=$WORK_DIR/hf-api.json
curl -fsSL "https://huggingface.co/api/models/$HF_REPO" -o "$HF_JSON" || {
  echo "HF API listing failed for $HF_REPO" >&2
  exit 1
}
echo "=== all siblings[].rfilename ==="
jq -r '.siblings[].rfilename' "$HF_JSON"

echo "=== mmproj / lora / imatrix files (for the record, not downloaded) ==="
jq -r '.siblings[] | select(.rfilename | ascii_downcase | contains("mmproj") or contains("lora") or contains("imatrix")) | "\(.rfilename) size=\(.size // "unavailable")"' "$HF_JSON" || true

CANDIDATES_FILE=$WORK_DIR/.candidates.$$
ALL_FILE=$WORK_DIR/.all-filenames.$$
jq -r '.siblings[].rfilename' "$HF_JSON" > "$ALL_FILE"
: > "$CANDIDATES_FILE"
while IFS= read -r name; do
  case "$name" in
    *"$QUANT"*.gguf)
      case "$name" in
        *mmproj*|*-lora-*|*-imatrix*) ;;
        *) printf '%s\n' "$name" >> "$CANDIDATES_FILE" ;;
      esac
      ;;
  esac
done < "$ALL_FILE"
CANDIDATE_COUNT=$(wc -l < "$CANDIDATES_FILE" | tr -d ' ')
echo "candidates for *${QUANT}*.gguf (excluding mmproj, *-lora-*, *-imatrix*): $CANDIDATE_COUNT"
cat "$CANDIDATES_FILE"
if [ "$CANDIDATE_COUNT" -ne 1 ]; then
  echo "expected exactly one ${QUANT} GGUF candidate, found $CANDIDATE_COUNT" >&2
  rm -f "$CANDIDATES_FILE" "$ALL_FILE"
  exit 1
fi
SELECTED=$(head -n 1 "$CANDIDATES_FILE")
rm -f "$CANDIDATES_FILE" "$ALL_FILE"
if [ -z "$SELECTED" ]; then
  echo "no selected candidate" >&2
  exit 1
fi
API_SIZE=$(jq -r --arg name "$SELECTED" '.siblings[] | select(.rfilename == $name) | .size // "unavailable"' "$HF_JSON")
if [ -z "$API_SIZE" ]; then
  API_SIZE="unavailable"
fi
echo "selected: $SELECTED"
echo "API size: $API_SIZE"
printf '%s\n' "$SELECTED" > "$WORK_DIR/selected-filename.txt"

echo "downloading https://huggingface.co/$HF_REPO/resolve/main/$SELECTED"
curl -fL -o "$WORK_DIR/$SELECTED" "https://huggingface.co/$HF_REPO/resolve/main/$SELECTED" || {
  echo "download failed: $SELECTED" >&2
  exit 1
}
if [ ! -s "$WORK_DIR/$SELECTED" ]; then
  echo "download produced no file: $WORK_DIR/$SELECTED" >&2
  exit 1
fi
echo "downloaded: $SELECTED"
do_sha256 "$WORK_DIR/$SELECTED"
echo "byte size: $(do_stat_size "$WORK_DIR/$SELECTED")"

OUTPUT="muse-glimmer-30b-spellbreak-${QUANT}.rad"
INPUT="$WORK_DIR/$SELECTED"
if [ ! -f "$INPUT" ]; then
  echo "input missing: $INPUT" >&2
  exit 1
fi
if [ ! -s "$HELP_FILE" ]; then
  echo "missing captured --help text: $HELP_FILE" >&2
  exit 1
fi

set -- "$RAD_CONVERT" "$INPUT"
if grep -qE -- '(-o|--output)' "$HELP_FILE"; then
  echo "--output flag present in captured --help; using -o $OUTPUT"
  set -- "$@" -o "$OUTPUT"
else
  echo "no -o/--output in captured --help; running input-only, output name not forced"
fi
if grep -q -- '--arch' "$HELP_FILE"; then
  echo "--arch present in captured --help; using --arch $ARCH"
  set -- "$@" --arch "$ARCH"
else
  echo "--arch not present in captured --help; not adding (pack-as-is first)"
fi
if grep -q -- '--recipe' "$HELP_FILE"; then
  RECIPE_FILE=""
  for candidate in "$WORK_DIR"/*.recipe; do
    if [ -f "$candidate" ]; then
      RECIPE_FILE=$candidate
      break
    fi
  done
  if [ -n "$RECIPE_FILE" ]; then
    echo "--recipe present in --help and $RECIPE_FILE exists; adding --recipe"
    set -- "$@" --recipe "$RECIPE_FILE"
  else
    echo "--recipe present in --help but no .recipe file in $WORK_DIR; not adding (pack-as-is first)"
  fi
else
  echo "--recipe not present in captured --help; not adding"
fi
if grep -q -- '--draft-model' "$HELP_FILE"; then
  DRAFT_FILE=""
  for candidate in "$WORK_DIR"/*draft*; do
    if [ -f "$candidate" ]; then
      DRAFT_FILE=$candidate
      break
    fi
  done
  if [ -n "$DRAFT_FILE" ]; then
    echo "--draft-model present in --help and $DRAFT_FILE exists; adding --draft-model"
    set -- "$@" --draft-model "$DRAFT_FILE"
  else
    echo "--draft-model present in --help but no draft file in $WORK_DIR; not adding (pack-as-is first)"
  fi
else
  echo "--draft-model not present in captured --help; not adding"
fi
if grep -q -- '--tokenizer' "$HELP_FILE"; then
  if [ -f "$WORK_DIR/tokenizer.json" ]; then
    echo "--tokenizer present in --help and $WORK_DIR/tokenizer.json exists; adding --tokenizer"
    set -- "$@" --tokenizer "$WORK_DIR/tokenizer.json"
  else
    echo "--tokenizer present in --help but no $WORK_DIR/tokenizer.json; not adding (pack-as-is first)"
  fi
else
  echo "--tokenizer not present in captured --help; not adding"
fi
if grep -q -- '--chat-template' "$HELP_FILE"; then
  TEMPLATE_FILE=""
  for candidate in "$WORK_DIR"/*.jinja; do
    if [ -f "$candidate" ]; then
      TEMPLATE_FILE=$candidate
      break
    fi
  done
  if [ -n "$TEMPLATE_FILE" ]; then
    echo "--chat-template present in --help and $TEMPLATE_FILE exists; adding --chat-template"
    set -- "$@" --chat-template "$TEMPLATE_FILE"
  else
    echo "--chat-template present in --help but no .jinja template in $WORK_DIR; not adding (pack-as-is first)"
  fi
else
  echo "--chat-template not present in captured --help; not adding"
fi

echo "exact command: $*"
"$@" > "$IMPORT_LOG" 2>&1
import_rc=$?
cat "$IMPORT_LOG"
echo "import exit code: $import_rc"

RAD_FILE=""
if [ -f "$WORK_DIR/$OUTPUT" ]; then
  RAD_FILE=$OUTPUT
else
  for candidate in "$WORK_DIR"/*.rad; do
    if [ -f "$candidate" ]; then
      RAD_FILE=${candidate##*/}
      break
    fi
  done
fi

if [ "$import_rc" -ne 0 ]; then
  echo "=== IMPORT FAILED ==="
  echo "command: $*"
  echo "exit code: $import_rc"
  echo "input: $INPUT"
  echo "expected output: $OUTPUT"
  echo "=== last 30 lines of import.log ==="
  if command -v busybox >/dev/null 2>&1; then
    busybox tail -n 30 "$IMPORT_LOG"
  else
    tail -n 30 "$IMPORT_LOG"
  fi
  exit "$import_rc"
fi

if [ -z "$RAD_FILE" ] || [ ! -f "$WORK_DIR/$RAD_FILE" ]; then
  echo "no .rad file in $WORK_DIR after a successful import; a successful import that produced no .rad is a failure" >&2
  exit 1
fi
echo "=== IMPORT SUCCEEDED ==="
echo "command: $*"
echo "exit code: 0"
echo "input: $INPUT"
echo "expected output: $OUTPUT"
echo "produced .rad: $RAD_FILE"
do_sha256 "$WORK_DIR/$RAD_FILE"

if [ ! -x "$RAD_INFO" ]; then
  echo "rad-info not found at $RAD_INFO" >&2
  exit 1
fi
"$RAD_INFO" "$WORK_DIR/$RAD_FILE" > "$RAD_INFO_FILE" 2>&1
info_rc=$?
cat "$RAD_INFO_FILE"
echo "rad-info exit code: $info_rc"
if [ "$info_rc" -ne 0 ]; then
  echo "rad-info failed" >&2
  exit "$info_rc"
fi
if [ ! -s "$RAD_INFO_FILE" ]; then
  echo "rad-info produced no output" >&2
  exit 1
fi
echo "=== rad-info fields (as reported; no expected values asserted) ==="
for key in architecture quant context chat-template drafter; do
  if grep -iq "$key" "$RAD_INFO_FILE"; then
    echo "--- $key ---"
    grep -i "$key" "$RAD_INFO_FILE" || true
  else
    echo "no '$key' line in rad-info output"
  fi
done
echo "=== vision/mmproj evidence in import.log ==="
if grep -iqE 'mmproj|vision' "$IMPORT_LOG"; then
  grep -iE 'mmproj|vision' "$IMPORT_LOG" || true
else
  echo "no mmproj/vision line found in import.log"
fi
exit 0
