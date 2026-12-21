# AD-403 C01 contract: the spotDL playlists ConfigMap fill. The card carries
# the owner-verified 200-URL list; ruling Q2 drops the six editorial 37i9
# shelves, so the ConfigMap lands 194 user playlists and no OVERRIDE_NEEDED
# sentinel survives (chunk AC 1-3). Written before the dev fill: every arm
# here is designed-red until C01 lands; never weaken them to go green.

from __future__ import annotations

import re
import shutil
import subprocess
from pathlib import Path

import pytest
import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = CHART_DIR.parent.parent
TEMPLATE = CHART_DIR / "templates" / "configmap-spotdl-playlists.yaml"

EXPECTED_URLS = 194
DROPPED_SHELF_PREFIX = "37i9"
URL_RE = re.compile(r"^https://open\.spotify\.com/playlist/[A-Za-z0-9]{22}$")


def _helm() -> str | None:
    return shutil.which("helm")


def _render() -> str:
    helm = _helm()
    assert helm, "helm not on PATH (export PATH=$HOME/.local/bin:$PATH)"
    proc = subprocess.run(
        [helm, "template", "spotdl", str(CHART_DIR), "--set", "domain=test.example.com"],
        capture_output=True, text=True, cwd=REPO_ROOT,
    )
    assert proc.returncode == 0, f"helm template failed:\n{proc.stderr}"
    return proc.stdout


def _playlist_lines(text: str) -> list[str]:
    return [ln.strip() for ln in text.splitlines()
            if ln.strip() and not ln.strip().startswith("#")]


@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_template_file_has_no_sentinel_and_194_urls():
    # AC 1 + AC 3: the source template itself — 194 URL lines, the six ruled
    # editorial shelves gone, and no OVERRIDE_NEEDED wording left behind.
    src = TEMPLATE.read_text()
    assert "OVERRIDE_NEEDED" not in src, (
        "the OVERRIDE_NEEDED sentinel wording survived the fill (AC 3)")
    urls = [ln for ln in _playlist_lines(src) if "open.spotify.com/playlist" in ln]
    assert len(urls) == EXPECTED_URLS, (
        f"template carries {len(urls)} playlist URLs; Q2 ruled {EXPECTED_URLS}")
    assert not [u for u in urls if DROPPED_SHELF_PREFIX in u], (
        f"editorial {DROPPED_SHELF_PREFIX} shelves still in the list (Q2 ruled them OUT)")


@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_rendered_configmap_urls_unique_wellformed_and_sentinel_free():
    # AC 1 (rendered shape) + AC 2: every URL is a full 22-char-id link, no
    # duplicates, and the render carries no OVERRIDE sentinel string.
    out = _render()
    assert "OVERRIDE" not in out, "rendered manifests still carry an OVERRIDE sentinel (AC 2)"
    cms = [d for d in yaml.safe_load_all(out)
           if d and d.get("kind") == "ConfigMap"
           and "playlists.txt" in (d.get("data") or {})]
    assert len(cms) == 1, f"expected exactly one playlists ConfigMap, got {len(cms)}"
    body = cms[0]["data"]["playlists.txt"]
    assert "OVERRIDE" not in body, "playlists.txt body still carries OVERRIDE wording"
    urls = _playlist_lines(body)
    urls = [ln for ln in urls if "open.spotify.com" in ln]
    assert len(urls) == EXPECTED_URLS, (
        f"rendered playlists.txt carries {len(urls)} URLs; Q2 ruled {EXPECTED_URLS}")
    bad = [u for u in urls if not URL_RE.match(u)]
    assert not bad, f"malformed playlist URLs (want full 22-char-id links): {bad[:5]}"
    dupes = sorted({u for u in urls if urls.count(u) > 1})
    assert not dupes, f"duplicate playlist URLs: {dupes}"
    assert not [u for u in urls if DROPPED_SHELF_PREFIX in u], (
        f"editorial {DROPPED_SHELF_PREFIX} shelves survived into the render (Q2)")