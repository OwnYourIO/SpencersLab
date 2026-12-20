# C04 AC8 — the image contract: pinned base (never latest), non-root uid
# 65532, exec-form ENTRYPOINT, the OpenSSH client present in the pinned base
# (the RUN-referenced-binary antipattern guard — the presence claim is
# recorded from the base-image layer listing read, dev records it in the
# Dockerfile/Review notes), EXPOSE 8080, and a read-only-rootfs-compatible
# entrypoint.
#
# Run per-directory: python3 -m pytest containers/warpgate-ssh-mcp/tests -q

import re
from pathlib import Path

from conftest import CONTAINER_DIR

DOCKERFILE = CONTAINER_DIR / "Dockerfile"


def _dockerfile() -> str:
    assert DOCKERFILE.is_file(), (
        "containers/warpgate-ssh-mcp/Dockerfile absent — C04 has not landed yet "
        "(designed red)"
    )
    return DOCKERFILE.read_text()


def test_base_is_pinned_and_not_latest():
    t = _dockerfile()
    froms = [m.group(1) for m in re.finditer(r"(?im)^FROM\s+(\S+)", t)]
    assert froms, "no FROM in the Dockerfile"
    for f in froms:
        if f == "scratch":
            continue
        assert ":" in f and not f.endswith(":latest"), f"unpinned/latest base: {f}"


def test_runs_as_uid_65532():
    t = _dockerfile()
    users = re.findall(r"(?im)^USER\s+(\S+)", t)
    assert users, "no USER in the Dockerfile"
    assert "65532" in users, f"USER rows {users!r} do not include uid 65532"


def test_entrypoint_is_exec_form():
    t = _dockerfile()
    m = re.search(r"(?im)^ENTRYPOINT\s+(.+)$", t)
    assert m, "no ENTRYPOINT in the Dockerfile"
    assert m.group(1).strip().startswith("["), "ENTRYPOINT is not exec form (JSON array)"


def test_ssh_client_present():
    t = _dockerfile()
    assert re.search(r"openssh-client|openssh-clients|OpenSSH", t), (
        "C04 AC8: the Dockerfile does not claim the OpenSSH client layer "
        "(the presence constant comes from the base-image layer listing read)"
    )


def test_exposes_8080():
    t = _dockerfile()
    assert re.search(r"(?im)^EXPOSE\s+8080\b", t), "no EXPOSE 8080 in the Dockerfile"


def test_readonly_rootfs_compatible():
    # No writes outside a tmpfs/emptyDir path: the entrypoint must not write
    # into the image layer — the Dockerfile carries no WORKDIR-root write
    # after USER and the package declares its scratch under /tmp.
    t = _dockerfile()
    user_pos = t.find("USER")
    assert user_pos > 0
    tail = t[user_pos:]
    assert not re.search(r"(?im)^RUN\s+.*(touch|mkdir|chmod|chown)\s+/(?!tmp|home|dev)", tail), (
        "C04 AC8: a post-USER RUN writes outside tmpfs/home/dev — the "
        "read-only-rootfs entrypoint contract breaks"
    )
