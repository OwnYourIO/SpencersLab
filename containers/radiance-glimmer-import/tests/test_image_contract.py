import re
from pathlib import Path

CONTAINER_DIR = Path(__file__).resolve().parent.parent
DOCKERFILE = CONTAINER_DIR / "Dockerfile"
IMPORT_SH = CONTAINER_DIR / "import.sh"


def _dockerfile() -> str:
    assert DOCKERFILE.is_file(), "containers/radiance-glimmer-import/Dockerfile absent"
    return DOCKERFILE.read_text()


def _import_sh() -> str:
    assert IMPORT_SH.is_file(), "containers/radiance-glimmer-import/import.sh absent"
    return IMPORT_SH.read_text()


def test_from_is_exactly_pinned_with_renovate_annotation_above():
    lines = _dockerfile().splitlines()
    from_idx = [i for i, ln in enumerate(lines) if re.match(r"^FROM\s+", ln)]
    assert len(from_idx) == 1, f"expected exactly one FROM, found {len(from_idx)}"
    assert lines[from_idx[0]].strip() == "FROM docker.io/stilldeadcode/radiance:2.13.0"
    assert lines[from_idx[0] - 1].strip() == (
        "# renovate: datasource=docker depName=docker.io/stilldeadcode/radiance"
    )


def test_entrypoint_is_exec_form():
    m = re.search(r"(?m)^ENTRYPOINT\s+(.+)$", _dockerfile())
    assert m, "no ENTRYPOINT in the Dockerfile"
    assert m.group(1).strip() == '["/bin/sh", "/opt/glimmer-import/import.sh"]'


def test_copy_of_import_sh_lands_at_opt_glimmer_import():
    assert re.search(
        r"(?m)^COPY\s+(?:--chmod=\S+\s+)?import\.sh\s+/opt/glimmer-import/import\.sh\s*$",
        _dockerfile(),
    ), "import.sh must be copied to /opt/glimmer-import/import.sh"


def test_runs_as_uid_65532():
    assert re.search(r"(?m)^USER\s+65532\s*$", _dockerfile())


def test_no_apt_apk_or_latest():
    t = _dockerfile()
    assert not re.search(r"(?m)^RUN\b.*\b(apt-get|apk)\b", t)
    assert ":latest" not in t


def test_build_verify_run_proves_binaries_and_sh_syntax():
    t = _dockerfile()
    assert "test -x /opt/radiance/bin/rad-convert" in t
    assert "test -x /opt/radiance/bin/rad-info" in t
    assert "sh -n /opt/glimmer-import/import.sh" in t


def test_import_sh_env_defaults():
    t = _import_sh()
    for token in (
        'QUANT=${QUANT:-Q4_K_M}',
        'ARCH=${ARCH:-museglimmer}',
        'ATTEMPT_MODE=${ATTEMPT_MODE:-full}',
        'WORK_DIR=${WORK_DIR:-/work}',
        'HF_REPO=${HF_REPO:-spellbreak/Muse-Glimmer-1.5-30B-uncensored-GGUF}',
    ):
        assert token in t, f"missing env default: {token}"


def test_import_sh_arch_help_grep_and_busybox_fallback():
    t = _import_sh()
    assert "grep -q -- '--arch'" in t
    assert '--arch "$ARCH"' in t
    assert "busybox sha256sum" in t


def test_import_sh_exactly_one_candidate_selection():
    t = _import_sh()
    assert "expected exactly one" in t
    assert "*mmproj*|*-lora-*|*-imatrix*" in t


def test_import_sh_fail_loud_on_missing_rad():
    t = _import_sh()
    assert "no .rad file" in t
    assert "successful import that produced no .rad is a failure" in t
