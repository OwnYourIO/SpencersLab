# feat-voice-pipecat-ha C08 — browser client served from the FastAPI app
# (chunks/C08.md AC1/AC2/AC3; agent-test, 2026-12-24).
#
# Static only, matching the C03 pattern: pipecat is not installed in
# test sessions, so bot.py is checked by AST + text, and the page /
# vendor / Dockerfile surface by file inspection. Every client arm is
# DESIGNED-RED on the pre-C08 tree — no static/ directory, no GET /
# route, header-only /ws auth, no static/ COPY — and green only when
# dev lands the vendored, import-mapped client from EXPLORE rework
# scout 2. The chart guard arms are the exception: they stay green
# pre-C08 and go red if charts/pipecat is touched (AC5,
# verification-only).

from __future__ import annotations

import ast
import json
import re
import shutil
import subprocess
from pathlib import Path

import pytest
import yaml

CONTAINER_DIR = Path(__file__).resolve().parent.parent  # containers/pipecat
REPO_ROOT = CONTAINER_DIR.parent.parent
BOT = CONTAINER_DIR / "bot.py"
STATIC_DIR = CONTAINER_DIR / "static"
INDEX = STATIC_DIR / "index.html"
VENDOR_DIR = STATIC_DIR / "vendor"
DOCKERFILE = CONTAINER_DIR / "Dockerfile"

CLIENT_JS = "@pipecat-ai/client-js"
WEBSOCKET_TRANSPORT = "@pipecat-ai/websocket-transport"
PINNED = {CLIENT_JS: "1.20.0", WEBSOCKET_TRANSPORT: "1.9.1"}


# --- helpers ---------------------------------------------------------------


def _bot_source() -> str:
    assert BOT.is_file(), (
        "containers/pipecat/bot.py missing — C08 has not landed the bot")
    return BOT.read_text()


def _bot_tree() -> ast.Module:
    try:
        return ast.parse(_bot_source())
    except SyntaxError as exc:  # the syntax gate itself
        pytest.fail(f"C08 AC6: bot.py does not parse: {exc}")


def _index_html() -> str:
    assert INDEX.is_file(), (
        "containers/pipecat/static/index.html missing — C08 has not "
        "landed the client page")
    return INDEX.read_text()


def _dockerfile() -> str:
    assert DOCKERFILE.is_file(), (
        "containers/pipecat/Dockerfile missing — C08 has not landed the container")
    return DOCKERFILE.read_text()


def _decorated_function(tree, attr: str, path: str):
    """(node, source segment) of the top-level `@app.<attr>("<path>")` handler."""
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
                segment = ast.get_source_segment(_bot_source(), node) or ""
                return node, segment
    return None, ""


def _calls(node) -> list[ast.Call]:
    return [n for n in ast.walk(node) if isinstance(n, ast.Call)]


def _call_attr(call, attr: str) -> bool:
    return (isinstance(call.func, ast.Attribute) and call.func.attr == attr
            or isinstance(call.func, ast.Name) and call.func.id == attr)


def _importmap(page: str) -> dict:
    """The parsed `imports` object of the page's import map."""
    blocks = re.findall(
        r'<script[^>]*type\s*=\s*["\']importmap["\'][^>]*>(.*?)</script>',
        page, re.DOTALL | re.IGNORECASE)
    assert blocks, (
        "C08 AC3: index.html has no <script type=\"importmap\"> — the "
        "packages must resolve through an import map over ./vendor/")
    try:
        parsed = json.loads(blocks[0])
    except json.JSONDecodeError as exc:
        pytest.fail(f"C08 AC3: import map is not valid JSON: {exc}")
    imports = parsed.get("imports") or {}
    assert isinstance(imports, dict) and imports, (
        "C08 AC3: import map has no non-empty \"imports\" object")
    return imports


def _steps(text: str) -> list[str]:
    """Logical Dockerfile steps, continuations joined, comments out."""
    steps: list[str] = []
    current: list[str] | None = None
    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if re.match(r"^(FROM|RUN|COPY|CMD|ENTRYPOINT|ENV|ARG|WORKDIR|USER|LABEL|ADD)\b", line):
            if current:
                steps.append(" ".join(current))
            current = [line]
        elif current is not None:
            current.append(line)
    if current:
        steps.append(" ".join(current))
    return steps


# --- GET / serving (AC1) ---------------------------------------------------


def test_get_root_route_returns_fileresponse_for_static_index_html():
    """C08 AC1: GET / is registered and returns a FileResponse over
    static/index.html — the same FastAPI app serves the page."""
    tree = _bot_tree()
    node, segment = _decorated_function(tree, "get", "/")
    assert node is not None, (
        "C08 AC1: no @app.get(\"/\") route — the client page is not served")
    responses = [c for c in _calls(node)
                 if _call_attr(c, "FileResponse")]
    assert responses, (
        "C08 AC1: the GET / handler never calls FileResponse")
    # The path may be built inline in the handler or via a
    # module-level constant — either way bot.py must name it.
    assert "index.html" in _bot_source() and "static" in _bot_source(), (
        "C08 AC1: bot.py never names static/index.html")


def test_static_index_html_exists_in_container_tree():
    """C08 AC1: the page exists where bot.py resolves it, so the
    FileResponse has a real file to serve."""
    assert INDEX.is_file(), (
        "containers/pipecat/static/index.html missing — C08 has not "
        "landed the client page")
    assert INDEX.stat().st_size > 0, "static/index.html is empty"


def test_health_and_ws_routes_still_registered():
    """C08 task: explicit routes stay registered — adding GET / must
    not drop or shadow /health and /ws."""
    tree = _bot_tree()
    for attr, path in (("get", "/health"), ("websocket", "/ws")):
        node, _ = _decorated_function(tree, attr, path)
        assert node is not None, (
            f"C08: @app.{attr}({path!r}) is no longer registered")


def test_static_path_resolved_relative_to_bot_py():
    """C08 task: the page path resolves relative to bot.py (__file__),
    so the same code serves from /app in the image and from a dev
    checkout — no absolute or cwd-dependent path."""
    source = _bot_source()
    assert "__file__" in source, (
        "C08: no __file__-relative path in bot.py — static/index.html "
        "must resolve relative to bot.py")
    assert "static" in source and "index.html" in source, (
        "C08: bot.py never names static/index.html")


# --- /ws auth, both token channels (AC2) -----------------------------------


def test_ws_auth_still_compares_bearer_header_with_compare_digest():
    """C08 AC2: the header channel is unchanged from C03 — the
    Authorization header is compared with secrets.compare_digest
    against the Bearer form."""
    _, segment = _decorated_function(_bot_tree(), "websocket", "/ws")
    assert segment, "C08 AC2: no @app.websocket(\"/ws\") handler"
    assert re.search(r'headers\.get\(\s*["\']authorization["\']',
                     segment, re.IGNORECASE), (
        "C08 AC2: /ws no longer reads the authorization header")
    assert "compare_digest" in segment, (
        "C08 AC2: /ws auth no longer uses secrets.compare_digest")
    assert "Bearer" in segment, (
        "C08 AC2: the header comparison no longer uses the Bearer form")


def test_ws_auth_accepts_query_param_token_as_fallback():
    """C08 AC2 / C08-Q1: browsers cannot set WebSocket upgrade
    headers, so /ws also accepts ?token= — read from the query
    params and used as the fallback when no header token is given."""
    _, segment = _decorated_function(_bot_tree(), "websocket", "/ws")
    assert segment, "C08 AC2: no @app.websocket(\"/ws\") handler"
    assert re.search(r'query_params\.get\(\s*["\']token["\']', segment) \
        or re.search(r'query_params\[\s*["\']token["\']', segment) \
        or ("query_params" in segment and "token" in segment), (
        "C08 AC2: /ws never reads a ?token= query param — the "
        "browser client cannot present the token any other way")
    assert "compare_digest" in segment, (
        "C08 AC2: the ?token= fallback must go through the same "
        "compare_digest check, not an == comparison")


def test_ws_auth_header_checked_before_query_token():
    """C08-Q1: header first, ?token= fallback — when both are
    present the header shape stays authoritative."""
    _, segment = _decorated_function(_bot_tree(), "websocket", "/ws")
    if "query_params" in segment and re.search(
            r"headers\.get\(\s*['\"]authorization", segment, re.IGNORECASE):
        assert segment.lower().index("authorization") < segment.index("query_params"), (
            "C08-Q1: the header read must precede the ?token= read")
    else:  # auth factored into a helper — the file order is the shape
        source = _bot_source()
        assert source.lower().index("authorization") < source.index("query_params"), (
            "C08-Q1: the header read must precede the ?token= read")


def test_ws_auth_mismatch_closes_4401_before_accept():
    """C08 AC2: a mismatch (or absence) on EITHER channel closes
    4401 before accept() — a wrong token never reaches the pipeline."""
    node, segment = _decorated_function(_bot_tree(), "websocket", "/ws")
    assert node is not None, "C08 AC2: no @app.websocket(\"/ws\") handler"
    closes = [c for c in _calls(node) if _call_attr(c, "close")]
    assert any(
        any(kw.arg == "code" and isinstance(kw.value, ast.Constant)
            and kw.value.value == 4401 for kw in call.keywords)
        or (call.args and isinstance(call.args[0], ast.Constant)
            and call.args[0].value == 4401)
        for call in closes), (
        "C08 AC2: /ws no longer closes with code 4401 on auth failure")
    assert "4401" in segment and ".accept(" in segment, (
        "C08 AC2: /ws must close 4401 and accept on success")
    assert segment.index("4401") < segment.index(".accept("), (
        "C08 AC2: the 4401 close must precede accept()")


# --- index.html client shape (AC3) -----------------------------------------


def test_index_html_importmap_maps_both_packages_to_local_vendor():
    """C08 AC3: the import map resolves both official packages to
    committed ./vendor/ bundles — pinned 1.20.0 / 1.9.1, no CDN."""
    imports = _importmap(_index_html())
    for package in (CLIENT_JS, WEBSOCKET_TRANSPORT):
        target = imports.get(package)
        assert target, (
            f"C08 AC3: import map does not map {package} — the page "
            "must import only through the map")
        assert target.startswith("./vendor/"), (
            f"C08 AC3: {package} maps to {target!r}, want a ./vendor/ "
            "bundle (runtime CDN imports are ruled out, C08-Q2)")
        assert target.endswith((".js", ".mjs")), (
            f"C08 AC3: {package} maps to {target!r}, not an ESM bundle")


def test_index_html_imports_only_via_importmap_no_remote_urls():
    """C08 AC3 / C08-Q2: every module import uses a bare specifier
    resolved by the import map — no direct ./vendor/ imports and no
    remote (http/https) module URL anywhere in the page."""
    page = _index_html()
    remote = re.findall(r"https?://[^\s\"'<>]+", page)
    assert not remote, (
        f"C08 AC3: index.html carries remote URL(s) {remote} — the "
        "client must not depend on a runtime CDN")
    for cdn in ("esm.sh", "cdn.jsdelivr", "unpkg.com", "cdnjs"):
        assert cdn not in page, (
            f"C08 AC3: index.html references {cdn} — vendored bundles only")
    sources = re.findall(r"""from\s+["']([^"']+)["']""", page)
    sources += re.findall(r"""import\s+["']([^"']+)["']""", page)
    assert CLIENT_JS in sources and WEBSOCKET_TRANSPORT in sources, (
        f"C08 AC3: imports are {sources!r} — both packages must be "
        "imported through the import map")
    assert set(sources) <= {CLIENT_JS, WEBSOCKET_TRANSPORT}, (
        f"C08 AC3: import sources {sources!r} go beyond the two "
        "import-mapped packages")


def test_index_html_token_input_backed_by_sessionstorage():
    """C08 AC3: the token input persists in sessionStorage (read on
    load, written on change) so a refresh does not re-prompt."""
    page = _index_html()
    assert re.search(r'<input[^>]*(?:id|name)\s*=\s*["\'][^"\']*token[^"\']*["\']',
                     page, re.IGNORECASE), (
        "C08 AC3: no token <input> (id/name containing 'token')")
    token_get = re.search(
        r'sessionStorage\.getItem\(\s*(["\'][^"\']*token[^"\']*["\']'
        r'|[A-Za-z_]*token[A-Za-z_]*)', page, re.IGNORECASE)
    token_set = re.search(
        r'sessionStorage\.setItem\(\s*(["\'][^"\']*token[^"\']*["\']'
        r'|[A-Za-z_]*token[A-Za-z_]*)', page, re.IGNORECASE)
    assert token_get, (
        "C08 AC3: the token is never read back from sessionStorage")
    assert token_set, (
        "C08 AC3: the token is never written to sessionStorage")
    assert "localStorage" not in page, (
        "C08 AC3: the token must ride sessionStorage, not localStorage")


def test_index_html_connects_via_websockettransport_with_token():
    """C08 AC3: the page connects through WebSocketTransport (the
    vendored 1.9.1 bundle) carrying the token to /ws — the only
    shape a browser WebSocket can present."""
    page = _index_html()
    assert re.search(r"new\s+WebSocketTransport\s*\(", page) \
        or re.search(r"WebSocketTransport\s*\(", page), (
        "C08 AC3: WebSocketTransport is never constructed")
    assert "/ws" in page, "C08 AC3: the client never targets /ws"
    assert "?token=" in page or re.search(r"token\s*:", page), (
        "C08 AC3: the WebSocketTransport connection carries no token "
        "(?token= is the browser-viable channel, EXPLORE rework 2 §2)")


def test_index_html_uses_client_js_and_getusermedia():
    """C08 AC3: the session rides @pipecat-ai/client-js (PipecatClient)
    and the mic comes from standard getUserMedia — no framework."""
    page = _index_html()
    assert "PipecatClient" in page, (
        "C08 AC3: PipecatClient from @pipecat-ai/client-js is absent")
    assert "getUserMedia" in page, (
        "C08 AC3: no getUserMedia — the mic must use the standard API")


def test_index_html_reports_connected_disconnected_and_auth_rejection():
    """C08 task: minimal status feedback — connected, disconnected
    and auth-rejected (4401) states are surfaced, not silent."""
    page = _index_html().lower()
    assert "connected" in page, "C08: no connected status feedback"
    assert "disconnected" in page, "C08: no disconnected status feedback"
    assert "4401" in page or "auth" in page or "rejected" in page, (
        "C08: no auth-rejected status feedback")


# --- vendored bundles -------------------------------------------------------


def test_vendor_bundles_exist_and_are_nontrivial():
    """C08 AC3: both import-map targets exist under static/vendor/
    as real bundles — a stub or missing file cannot serve the page."""
    imports = _importmap(_index_html())
    for package in (CLIENT_JS, WEBSOCKET_TRANSPORT):
        target = imports.get(package)
        assert target, f"C08 AC3: import map has no entry for {package}"
        bundle = STATIC_DIR / target.removeprefix("./")
        assert bundle.is_file(), (
            f"C08 AC3: vendored bundle {target} for {package} is missing")
        assert bundle.stat().st_size > 1024, (
            f"C08 AC3: {target} is {bundle.stat().st_size} bytes — a "
            "placeholder, not a downloaded ESM bundle")


def test_vendor_bundles_name_pinned_versions_and_source_url():
    """C08 task: the pin is auditable — each package's pinned
    version (1.20.0 / 1.9.1) and its download source (esm.sh /
    jsdelivr +esm) are recorded next to or above the bundle."""
    assert VENDOR_DIR.is_dir(), (
        "containers/pipecat/static/vendor/ missing — C08 has not "
        "vendored the client bundles")
    texts = []
    for path in sorted(VENDOR_DIR.rglob("*")):
        if path.is_file():
            texts.append((path, path.read_text(errors="ignore")))
    assert texts, "C08: static/vendor/ holds no files"
    for package, version in PINNED.items():
        pinned = any(
            (package in text and version in text
             and ("esm.sh" in text or "jsdelivr" in text))
            or (package in path.name and version in path.name)
            for path, text in texts)
        assert pinned, (
            f"C08: no vendor file records {package}@{version} with "
            "its esm.sh/jsdelivr source — the pin must be auditable")


# --- Dockerfile -------------------------------------------------------------


def test_dockerfile_copies_whole_static_directory_after_requirements():
    """C08 task: COPY lands the whole static/ tree (index.html +
    vendor/) in the image, after the requirements layer so a
    requirements edit still re-runs its install first — a
    static/index.html-only COPY would strand the vendor bundles."""
    steps = _steps(_dockerfile())
    copies = [s for s in steps if s.startswith("COPY")]
    static_copies = [s for s in copies
                     if re.search(r"\bCOPY\s+(?:--\S+\s+)*static/?\s", s)
                     or s.rstrip().endswith(" static/ .")
                     or s.rstrip().endswith(" static .")]
    assert static_copies, (
        f"C08: no COPY of the static/ directory in the Dockerfile "
        f"(COPY steps: {copies!r}) — vendor/ must ride along")
    assert not any(re.search(r"\bCOPY\s+(?:--\S+\s+)*static/index\.html\b", s)
                   for s in copies), (
        "C08: only static/index.html is copied — the vendor/ bundles "
        "would be missing from the image")
    install = next((i for i, s in enumerate(steps)
                    if s.startswith("RUN") and "pip install" in s
                    and "requirements.txt" in s), None)
    assert install is not None, "C08: no pip install -r requirements.txt step"
    static_index = steps.index(static_copies[0])
    assert static_index > install, (
        "C08: the static/ COPY must sit after the requirements layer")
    user_indexes = [i for i, s in enumerate(steps) if s.startswith("USER")]
    assert user_indexes and static_index < user_indexes[-1], (
        "C08: the static/ COPY must land before the runtime USER switch")


def test_dockerfile_introduces_no_node_build_stage():
    """C08-Q2: vendored bundles mean no node stage — one python
    stage, no npm/yarn/pnpm, no node_modules layer."""
    steps = _steps(_dockerfile())
    froms = [s for s in steps if s.startswith("FROM")]
    assert len(froms) == 1 and "node" not in froms[0], (
        f"C08-Q2: Dockerfile stages are {froms!r} — a node build "
        "stage is ruled out")
    assert not any(re.search(r"\b(npm|yarn|pnpm)\b", s) for s in steps), (
        "C08-Q2: a package-manager step appeared in the Dockerfile")
    assert "node_modules" not in _dockerfile(), (
        "C08-Q2: node_modules in the Dockerfile — no node build stage")


# --- chart guard (AC5, verification-only) -----------------------------------


def test_chart_files_unmodified():
    """C08 AC5: charts/pipecat is verification-only — no chart file
    may be added, changed or deleted by this chunk."""
    if shutil.which("git") is None or not (REPO_ROOT / ".git").exists():
        pytest.skip("git not available — cannot guard chart immutability")
    status = subprocess.run(
        ["git", "status", "--porcelain", "--", "charts/pipecat"],
        capture_output=True, text=True, cwd=REPO_ROOT)
    diff = subprocess.run(
        ["git", "diff", "--name-only", "HEAD", "--", "charts/pipecat"],
        capture_output=True, text=True, cwd=REPO_ROOT)
    assert status.returncode == 0 and diff.returncode == 0, (
        f"git guard failed: {status.stderr} {diff.stderr}")
    assert not status.stdout.strip() and not diff.stdout.strip(), (
        "C08 AC5: charts/pipecat changed — this chunk is "
        f"verification-only: {status.stdout or diff.stdout}")


def test_chart_still_forwards_7860_to_voice_ingress():
    """C08 AC5: the Service/ingress already forward every path on
    7860 to voice.spencerslab.com, so GET / needs no chart change —
    pin the port and the gpu-pipecat ingress entry."""
    values = yaml.safe_load(
        (REPO_ROOT / "charts" / "pipecat" / "values.yaml").read_text())
    ports = set()
    for svc in ((values.get("app-template") or {}).get("service") or {}).values():
        for port in (svc.get("ports") or {}).values():
            if isinstance(port, dict) and isinstance(port.get("port"), int):
                ports.add(port["port"])
            elif isinstance(port, dict):
                for key in ("containerPort", "port"):
                    if isinstance(port.get(key), int):
                        ports.add(port[key])
    assert 7860 in ports, (
        f"C08 AC5: chart service ports are {sorted(ports)}, want 7860")
    gpu = yaml.safe_load(
        (REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml").read_text())
    assert "pipecat" in (gpu.get("charts") or {}), (
        "C08 AC5: no pipecat charts: entry in services/gpu/prod")
    matches = [v for v in ((gpu.get("ingress") or {}).get("subdomains") or {}).values()
               if isinstance(v, dict) and v.get("service") == "gpu-pipecat"]
    assert matches and matches[0].get("port") == 7860, (
        "C08 AC5: the gpu-pipecat ingress entry no longer targets 7860")