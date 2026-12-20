"""One OpenSSH process per command: the argv the runbook pins, its execution,
and the exit-code contract.

Nothing here ever interpolates a command into a shell string. The command is the
final element behind ``--`` of one argument vector handed straight to the ssh
binary, so a command carrying quotes, a pipe, ``$()`` or a newline reaches the
target as a single argv element and the local shell is never involved.
"""

from __future__ import annotations

import asyncio
import os
import shutil
import signal
import tempfile
from pathlib import Path

from .config import Config

# The three Warpgate/approval exit codes are statements, not stream dumps: the
# caller (an agent) must stop rather than retry or reword a denied or unanswered
# command. Every wording carries "must not be retried"/"rephrase" on purpose.
DENIED = "The command was denied by the approver. Do not retry or rephrase it."
APPROVAL_FAILED = (
    "The approval path failed, so the command did not run. "
    "Do not retry or rephrase it; report the failure instead."
)
APPROVAL_TIMEOUT = (
    "The approval request timed out, so the command did not run. "
    "Do not retry or rephrase it."
)
CALL_TIMEOUT = (
    "The SSH call exceeded its timeout and the command may have been killed "
    "partway. Do not retry or rephrase it without checking the target's state."
)


def build_argv(cfg: Config, target: str, command: str) -> list[str]:
    """The runbook's fixed argument vector, in order.

    The port, the known-hosts path and the ``<user>:<target>@<host>`` address all
    come from configuration, never from a constant — on gpu the two bastions share
    one address and differ only by port. ``-o UserKnownHostsFile=<pinned>`` is one
    element: ssh's getopt accepts an option and its value in the same argument
    (verified against OpenSSH), and keeping it joined matches the runbook's order
    byte-for-byte. ``ControlMaster=no``/``ControlPath=none`` disable multiplexing
    by hard rule 5 — one command, one process, no reuse.
    """
    return [
        "ssh",
        "-T",
        "-p",
        str(cfg.port),
        "-o",
        "BatchMode=yes",
        "-o",
        "ControlMaster=no",
        "-o",
        "ControlPath=none",
        "-o",
        "ForwardAgent=no",
        "-o",
        "StrictHostKeyChecking=yes",
        f"-o UserKnownHostsFile={cfg.known_hosts_path}",
        f"{cfg.user}:{target}@{cfg.host}",
        "--",
        command,
    ]


def prepare_ssh_env(cfg: Config) -> dict[str, str]:
    """Return the ssh child environment with a private, writable HOME.

    The key arrives on a Secret volume at SSH_KEY_PATH and must be reached without
    putting ``-i`` in the argument vector (the runbook's argv is fixed), so it is
    selected through ``$HOME/.ssh/config`` with ``IdentitiesOnly``. That HOME is
    freshly made under a tmpfs path, never under the read-only image layer.

    ssh refuses a private key that is group- or world-accessible. C11 mounts the
    Secret with ``defaultMode: 0400``, which is already acceptable, so the copy to
    a 0600 path is only a belt for a volume that lands too open. Only the file's
    mode and path are ever read; the key's bytes are never logged or returned.
    """
    home = Path(tempfile.mkdtemp(prefix="warpgate-ssh-mcp-home-"))
    os.chmod(home, 0o700)
    ssh_dir = home / ".ssh"
    ssh_dir.mkdir(mode=0o700)

    key_to_use = Path(cfg.ssh_key_path)
    mode = key_to_use.stat().st_mode
    if mode & 0o077:
        hardened = ssh_dir / "id_warpgate"
        shutil.copyfile(key_to_use, hardened)
        os.chmod(hardened, 0o600)
        key_to_use = hardened

    ssh_config = ssh_dir / "config"
    ssh_config.write_text(
        f"Host *\n  IdentityFile {key_to_use}\n  IdentitiesOnly yes\n"
    )
    os.chmod(ssh_config, 0o600)

    env = dict(os.environ)
    env["HOME"] = str(home)
    return env


async def run_remote(
    cfg: Config, env: dict[str, str], target: str, command: str
) -> str:
    """Spawn one ssh process, wait no longer than the call timeout, and map the
    result to the tool's statement.

    The child is its own process group (``start_new_session``); on timeout the
    whole group is signalled, so a hung ssh and the ssh-spawned remote command
    cannot outlive the call. The command's bytes and the key never enter a log —
    the child's streams are returned to the caller, not written to the server log.
    """
    argv = build_argv(cfg, target, command)
    proc = await asyncio.create_subprocess_exec(
        *argv,
        stdin=asyncio.subprocess.DEVNULL,
        stdout=asyncio.subprocess.PIPE,
        stderr=asyncio.subprocess.PIPE,
        env=env,
        start_new_session=True,
    )
    try:
        stdout, stderr = await asyncio.wait_for(
            proc.communicate(), timeout=cfg.call_timeout_s
        )
    except asyncio.TimeoutError:
        _kill_process_group(proc)
        await proc.wait()
        return CALL_TIMEOUT

    code = proc.returncode
    if code == 77:
        return DENIED
    if code == 78:
        return APPROVAL_FAILED
    if code == 79:
        return APPROVAL_TIMEOUT

    out = stdout.decode("utf-8", "replace")
    err = stderr.decode("utf-8", "replace")
    if code == 0:
        return out if out else "The command ran and exited 0 with no output."
    return f"Command exited with code {code}.\n\nstdout:\n{out}\n\nstderr:\n{err}"


def _kill_process_group(proc: asyncio.subprocess.Process) -> None:
    # Kill the group, not just the direct child: ssh's own children (the remote
    # command's shell) share the group created by start_new_session, and killing
    # only ssh would let them keep running past the call.
    try:
        os.killpg(os.getpgid(proc.pid), signal.SIGKILL)
    except (ProcessLookupError, PermissionError):
        # Already gone, or the pid was recycled between reap and kill; either way
        # there is nothing left belonging to this call to stop.
        pass
