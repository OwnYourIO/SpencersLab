# feat-voice-pipecat-ha C10 (a) — /vendor StaticFiles mount
# (chunks/C10.md AC1; agent-test, 2026-12-27).
#
# Static only, matching the C03/C08 pattern: pipecat is not installed
# in test sessions, so bot.py is checked by AST + text instead of
# being imported. Every arm is DESIGNED-RED on the pre-C10 tree —
# bot.py registers only /, /health and /ws, so the C08 import map's
# ./vendor/ targets resolve to /vendor/<file> and 404 — and green
# only when dev adds the StaticFiles mount at /vendor over
# static/vendor/ resolved from Path(__file__). The /, /health and
# /ws arms are unchanged-behaviour guards: they stay green pre-C10
# and go red if the mount lands by dropping or shadowing a route.

from __future__ import annotations

import ast
from pathlib import Path

import pytest

CONTAINER_DIR = Path(__file__).resolve().parent.parent  # containers/pipecat
BOT = CONTAINER_DIR / "bot.py"
STATIC_DIR = CONTAINER_DIR / "static"
VENDOR_DIR = STATIC_DIR / "vendor"

# The two bundles named by C10 AC1 — the import-map targets of the
# C08 client page, pinned 1.20.0 / 1.9.1.
VENDOR_BUNDLES = (
    "client-js-1.20.0.js",
    "websocket-transport-1.9.1.js",
)


def _source() -> str:
    assert BOT.is_file(), (
        "containers/pipecat/bot.py missing — C10 has not landed the bot")
    return BOT.read_text()


def _tree() -> ast.Module:
    try:
        return ast.parse(_source())
    except SyntaxError as exc:  # the syntax gate itself
        pytest.fail(f"C10 AC1: bot.py does not parse: {exc}")


def _imported(tree) -> dict[str, str]:
    """alias -> full dotted name for every `from X import Y`."""
    out = {}
    for node in ast.walk(tree):
        if isinstance(node, ast.ImportFrom) and node.module:
            for alias in node.names:
                out[alias.asname or alias.name] = f"{node.module}.{alias.name}"
    return out


def _decorated_function(tree, attr: str, path: str):
    """The top-level `@app.<attr>("<path>")` handler node, or None."""
    for node in tree.body:
        if not isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            continue
        for dec in node.decorator_list:
            if (isinstance(dec, ast.Call)
                    and isinstance(dec.func, ast.Attribute)
                    and dec.func.attr == attr
                    and isinstance(dec.func.value, ast.Name)
                    and dec.func.value.id == "app"
                    and dec.args
                    and isinstance(dec.args[0], ast.Constant)
                    and dec.args[0].value == path):
                return node
    return None


def _top_level_mounts(tree) -> list[ast.Call]:
    """Every top-level `app.mount(...)` call — a mount nested inside a
    function would register only when that function runs, never at
    import, so the contract is on the module-level statements."""
    mounts = []
    for node in tree.body:
        if (isinstance(node, ast.Expr)
                and isinstance(node.value, ast.Call)
                and isinstance(node.value.func, ast.Attribute)
                and node.value.func.attr == "mount"
                and isinstance(node.value.func.value, ast.Name)
                and node.value.func.value.id == "app"):
            mounts.append(node.value)
    return mounts


def _is_staticfiles_call(node) -> bool:
    return (isinstance(node, ast.Call)
            and ((isinstance(node.func, ast.Name)
                  and node.func.id == "StaticFiles")
                 or (isinstance(node.func, ast.Attribute)
                    and node.func.attr == "StaticFiles")))


def _keyword(call: ast.Call, name: str):
    for kw in call.keywords:
        if kw.arg == name:
            return kw.value
    return None


def _file_relative_vendor_expr(expr) -> bool:
    """True when an expression builds static/vendor from __file__ —
    a Path(__file__) chain naming both segments. A bare relative
    string would resolve against the working directory, which
    differs between the image (/app) and a dev checkout."""
    if expr is None:
        return False
    names = {n.id for n in ast.walk(expr) if isinstance(n, ast.Name)}
    constants = {n.value for n in ast.walk(expr)
                 if isinstance(n, ast.Constant) and isinstance(n.value, str)}
    return "__file__" in names and {"static", "vendor"} <= constants


def _assignments(tree) -> dict[str, ast.expr]:
    """Top-level name -> value expression, for indirection through a
    module-level constant (e.g. VENDOR_DIR = Path(__file__) ...)."""
    out = {}
    for node in tree.body:
        if isinstance(node, ast.Assign) and len(node.targets) == 1 \
                and isinstance(node.targets[0], ast.Name):
            out[node.targets[0].id] = node.value
        elif isinstance(node, ast.AnnAssign) \
                and isinstance(node.target, ast.Name) \
                and node.value is not None:
            out[node.target.id] = node.value
    return out


def _vendor_mount() -> ast.Call:
    """The top-level app.mount("/vendor", StaticFiles(...)) call, or
    fail naming C10 AC1. Shared by the arms that grade its shape."""
    mounts = [m for m in _top_level_mounts(_tree())
              if m.args and isinstance(m.args[0], ast.Constant)
              and m.args[0].value == "/vendor"]
    assert len(mounts) == 1, (
        f"C10 AC1: want exactly one top-level app.mount(\"/vendor\", ...), "
        f"found {len(mounts)} — the import map resolves ./vendor/ to "
        "/vendor/<file>, so without the mount every bundle 404s")
    return mounts[0]


# --- /vendor mount shape (AC1) --------------------------------------------


def test_staticfiles_imported_from_fastapi_staticfiles():
    """C10 AC1: StaticFiles comes from fastapi.staticfiles — the
    Starlette mount helper the chunk names, not a re-implementation."""
    imports = _imported(_tree())
    assert imports.get("StaticFiles") == "fastapi.staticfiles.StaticFiles", (
        f"C10 AC1: StaticFiles import is {imports.get('StaticFiles')!r}, "
        "want fastapi.staticfiles.StaticFiles")


def test_vendor_mount_serves_staticfiles_named_vendor():
    """C10 AC1: app.mount("/vendor", StaticFiles(directory=...),
    name="vendor") — the mount path is the import map's ./vendor/
    target made absolute, and the name pins it in the route table."""
    mount = _vendor_mount()
    assert len(mount.args) >= 2 and _is_staticfiles_call(mount.args[1]), (
        "C10 AC1: the /vendor mount's second argument is not a "
        f"StaticFiles(...) call: {ast.dump(mount.args[1]) if len(mount.args) > 1 else mount.args!r}")
    name = _keyword(mount, "name")
    assert isinstance(name, ast.Constant) and name.value == "vendor", (
        "C10 AC1: the /vendor mount must carry name=\"vendor\"")


def test_vendor_mount_directory_resolved_from_path_file():
    """C10 AC1: the StaticFiles directory is static/vendor resolved
    from Path(__file__) exactly like INDEX_HTML — inline, or through
    a module-level constant built the same way. A cwd-relative
    directory would serve from a dev checkout and miss in /app."""
    mount = _vendor_mount()
    staticfiles = mount.args[1]
    directory = _keyword(staticfiles, "directory")
    if directory is None and staticfiles.args:
        directory = staticfiles.args[0]  # positional directory form
    assert directory is not None, (
        "C10 AC1: StaticFiles(...) carries no directory — the mount "
        "has no directory to serve")
    if _file_relative_vendor_expr(directory):
        return
    if isinstance(directory, ast.Name):
        bound = _assignments(_tree()).get(directory.id)
        assert bound is not None and _file_relative_vendor_expr(bound), (
            f"C10 AC1: the /vendor directory resolves through "
            f"{directory.id!r}, which is not a Path(__file__)-built "
            "static/vendor path")
        return
    pytest.fail(
        "C10 AC1: the /vendor StaticFiles directory is not a "
        "Path(__file__)-resolved static/vendor path: "
        + (ast.get_source_segment(_source(), directory) or ast.dump(directory)))


def test_vendor_bundles_named_by_ac1_exist_and_are_nontrivial():
    """C10 AC1: GET /vendor/client-js-1.20.0.js and
    /vendor/websocket-transport-1.9.1.js resolve because the files
    exist under static/vendor/ as real bundles — a missing or stub
    file cannot serve, whatever the mount says."""
    for name in VENDOR_BUNDLES:
        bundle = VENDOR_DIR / name
        assert bundle.is_file(), (
            f"C10 AC1: containers/pipecat/static/vendor/{name} missing — "
            "the /vendor mount has nothing to serve for it")
        assert bundle.stat().st_size > 1024, (
            f"C10 AC1: static/vendor/{name} is "
            f"{bundle.stat().st_size} bytes — a placeholder, not a bundle")


# --- unchanged routes (AC1) -----------------------------------------------


def test_root_health_and_ws_routes_still_registered():
    """C10 AC1: adding the mount must not drop or shadow the
    explicit routes — /, /health and /ws stay registered, and /
    still serves static/index.html."""
    tree = _tree()
    root = _decorated_function(tree, "get", "/")
    assert root is not None, "C10 AC1: @app.get(\"/\") is no longer registered"
    assert "FileResponse" in (ast.get_source_segment(_source(), root) or ""), (
        "C10 AC1: GET / no longer returns a FileResponse")
    for attr, path in (("get", "/health"), ("websocket", "/ws")):
        assert _decorated_function(tree, attr, path) is not None, (
            f"C10 AC1: @app.{attr}({path!r}) is no longer registered")