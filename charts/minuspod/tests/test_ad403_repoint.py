# AD-403 C02 contract (MinusPod side): the repoint onto the litellm front.
# Q5 puts whisper+LLM traffic behind litellm with a virtual key; Q6 moves the
# image to the plain tag; Q7's Bitwarden item already exists, so the chart
# keeps its OVERRIDE_VIA_CUSTOM_VALUES sentinel and the REAL UUID rides
# custom-values/media only (repo sentinel law). Written before the dev edit:
# the repoint arms are designed-red until C02 lands; never weaken them.

from __future__ import annotations

import re
import shutil
import subprocess
from pathlib import Path
from urllib.parse import urlparse

import pytest
import yaml

CHART_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = CHART_DIR.parent.parent
VALUES = CHART_DIR / "values.yaml"
CUSTOM_VALUES = REPO_ROOT / "custom-values" / "media" / "prod-values.yaml"

REAL_UUID = "039cde29-c261-4591-bae7-b527002c5b7e"
KEY_NAME = "minuspod-litellm-key"


def _helm() -> str | None:
    return shutil.which("helm")


def _render_es() -> dict:
    helm = _helm()
    assert helm, "helm not on PATH (export PATH=$HOME/.local/bin:$PATH)"
    proc = subprocess.run(
        [helm, "template", "minuspod", str(CHART_DIR),
         "--set", "domain=test.example.com",
         "--set", "bitwardenIds.minuspod=test-uuid",
         "--set", f"bitwardenIds.{KEY_NAME}=test-uuid"],
        capture_output=True, text=True, cwd=REPO_ROOT,
    )
    assert proc.returncode == 0, f"helm template failed:\n{proc.stderr}"
    eds = [d for d in yaml.safe_load_all(proc.stdout)
           if d and d.get("kind") == "ExternalSecret"
           and d.get("metadata", {}).get("name") == "minuspod"]
    assert len(eds) == 1, f"expected exactly one minuspod ExternalSecret, got {len(eds)}"
    return eds[0]


@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_base_urls_point_at_the_litellm_front():
    # AC 3: both endpoint keys leave the raw llama front for the litellm front
    # (the services/gpu ingress `litellm` alias, D37) — no `llama.` host may
    # survive in either key, and both stay /v1 OpenAI-compatible legs.
    es = _render_es()
    data = es["spec"]["target"]["template"]["data"]
    for key in ("OPENAI_BASE_URL", "WHISPER_API_BASE_URL"):
        url = str(data.get(key, ""))
        assert url, f"{key} missing from the rendered ExternalSecret"
        host = urlparse(url).hostname or ""
        assert "llama." not in host, (
            f"{key} still points at the raw llama front ({host!r}) — C02 repoint not landed")
        assert host.startswith("litellm."), (
            f"{key} host {host!r} is not the litellm front alias")
        assert url.rstrip("/").endswith("/v1"), (
            f"{key} ({url!r}) lost its /v1 OpenAI-compatible suffix")


@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_api_keys_rides_the_externalsecret_not_plaintext_env():
    # AC 3: the two API keys are ExternalSecret secretKeys (the template's own
    # first-boot law: plaintext env keys land in the DB), and the old
    # `not-needed` env entries are gone from values.
    es = _render_es()
    secret_keys = {e.get("secretKey") for e in es["spec"].get("data", [])}
    for key in ("OPENAI_API_KEY", "WHISPER_API_KEY"):
        assert key in secret_keys, (
            f"{key} is not an ExternalSecret secretKey — the C02 key wiring has not landed")
    src = VALUES.read_text()
    assert "not-needed" not in src, (
        "values.yaml still carries a `not-needed` plaintext env key (AC 3)")


@pytest.mark.skipif(not _helm(), reason="helm not on PATH")
def test_image_tag_is_plain_and_sentinel_chains_1to1():
    # AC 3 (Q6 plain tag) + AC 4 (sentinel 1:1 with the real UUID in
    # custom-values, and no real UUID inside the chart).
    vals = yaml.safe_load(VALUES.read_text())
    tag = vals["app-template"]["controllers"]["minuspod"]["containers"]["app"]["image"]["tag"]
    assert str(tag) == "2.104.30", (
        f"image tag is {tag!r}; Q6 ruled the plain 2.104.30 (no bundled whisper.cpp)")
    ids = vals.get("bitwardenIds", {})
    assert ids.get(KEY_NAME) == "OVERRIDE_VIA_CUSTOM_VALUES", (
        f"charts/minuspod bitwardenIds.{KEY_NAME} must be the repo sentinel, "
        "not a real UUID (repo sentinel law)")
    chart_blob = "\n".join(p.read_text() for p in CHART_DIR.rglob("*.yaml"))
    assert REAL_UUID not in chart_blob, (
        "a real Bitwarden UUID leaked into the chart tree — real UUIDs live "
        "only in custom-values/")
    cv = yaml.safe_load(CUSTOM_VALUES.read_text())
    cv_ids = cv.get("minuspod", {}).get("bitwardenIds", {})
    assert cv_ids.get(KEY_NAME) == REAL_UUID, (
        f"custom-values minuspod.bitwardenIds.{KEY_NAME} must carry the ruled "
        f"UUID {REAL_UUID} (Q7: the item already exists)")
    # Sentinel 1:1: every chart sentinel key has exactly one custom-values entry.
    for key, value in ids.items():
        if value == "OVERRIDE_VIA_CUSTOM_VALUES":
            assert cv_ids.get(key), (
                f"sentinel {key} has no custom-values/media entry (1:1 law)")
    assert not re.search(r"OVERRIDE_VIA_CUSTOM_VALUES", str(cv_ids.get(KEY_NAME, ""))), (
        "custom-values carries a placeholder string instead of the real UUID")