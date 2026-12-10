# cf-143 C02 — the image pin + digest ledger (chunks/C02.md Tests bullet 6;
# AC5; DECISIONS D2). Posture: upstream public image `docker.io/stilldeadcode/
# radiance:<engine tag>` with a datasource=docker renovate pin comment,
# pullPolicy IfNotPresent, and BOTH digests as labeled LEDGER COMMENTS — the
# amd64 image manifest sha and the tag's index sha — "which is which" spelled
# out, plus the tag-rebuild caution (the unified-vulkan-262 precedent: tags
# CAN be rebuilt in place) and why there is no digest FIELD (repo has no
# image.digest precedent — tags + ledger only).
#
# cf-161 C02 re-anchor (2026-11-30, dated — replaced, never silently deleted):
# the 1.17.0-era figures above (tag 1.17.0, manifest 6fb0e99b…, index
# c2acbaa3…) are the CLOSED provenance; the ledger rode the Q1 pin trio —
# 2.4.1 with manifest 31011253… and index 35eeee19… (Docker Hub API, re-
# verified 2026-11-30 per the C02 precondition; the retired digests are BAN
# needles: R.REFUSED_IMAGE_DIGESTS). [2026-12-07 cf-161 D39-A, dated: owner
# ruling A moved the trio 2.4.1 -> 2.6.0 — manifest faa9d6fd…, index
# b613c282… (Docker Hub, RESEARCH round 6 [S16]); the 2.4.1 pair joined the ban
# needles and the values ledger is the authority the constants mirror.]
# [2026-12-08 cf-161 D44, dated: owner ruling moved the trio 2.6.0 -> 2.7.0 so
# the parked q435 lane can boot (RESEARCH round 10: 2.7.0 closes both gfx1100
# kernel gaps); manifest f5f8d668…, index bb04d773… re-read live off the Docker
# Hub API 2026-12-08; the 2.6.0 pair joined the ban needles.]
# [2026-12-10 cf-161 D58, dated: owner ruling moved the trio 2.7.0 -> 2.9.0;
# manifest e89e74c1…, index cd312e7a… re-read live off the Docker Hub API
# 2026-12-10 (tag pushed 16:35:48Z); the 2.7.0 pair joined the ban needles.] The
# pack ledger moves with the Q3 pack swap (IQR-V4 flash, IQ8R-DFlash q27 —
# registry-grounded bytes/LFS).
#
# Red state at handoff (designed): every leg red until C02 lands. Pure file
# reads — no helm, no skip.
#
# Window-join flattening carried from the cf-143 C07 landing round (same
# str.join-of-lists bug class as charts/amd-gpu/tests/test_provenance.py,
# fixed pre-emptively on the sibling form; no bar moved).

from __future__ import annotations

import re

import yaml

import radiance_testlib as R


def _values_text() -> str:
    return R.chart_values_text()


def _image_block_values() -> dict:
    vals = R.chart_values()
    nodes = []

    def walk(node):
        if isinstance(node, dict):
            if "repository" in node and "tag" in node:
                nodes.append(node)
            for v in node.values():
                walk(v)
        elif isinstance(node, list):
            for v in node:
                walk(v)

    walk(vals)
    serve = [n for n in nodes if n.get("repository") == R.IMAGE_REPO]
    assert serve, f"C02 AC5: no image spec on {R.IMAGE_REPO} in charts/radiance/values.yaml (nodes: {nodes})"
    return serve[0]


def test_renovate_pin_comment_parses():
    """The regex the repo's docker-pin idiom demands: '# renovate:
    datasource=docker depName=docker.io/stilldeadcode/radiance' directly
    above the tag line (the llama-swap precedent shape)."""
    lines = _values_text().splitlines()
    tag_idx = [i for i, ln in enumerate(lines)
               if re.match(r"^\s*tag:\s*[\"']?" + re.escape(R.IMAGE_TAG) + r"[\"']?\s*(#.*)?$", ln)]
    assert tag_idx, (
        f"C02 AC5 / cf-161: no image tag line `tag: {R.IMAGE_TAG}` in charts/radiance/values.yaml "
        "— the pin trio is a DECISIONS move, never a drive-by (the 1.17.0 boot-incompatibility "
        "that motivated the C02 trio is era; a lagging line still reddens here)"
    )
    window = " ".join(ln for i in tag_idx for ln in lines[max(0, i - 6):i + 1])
    assert re.search(
        r"#\s*renovate:\s*datasource=docker\s+depName=docker\.io/stilldeadcode/radiance", window
    ), (
        f"C02 AC5: the tag lacks its `# renovate: datasource=docker depName=docker.io/"
        f"stilldeadcode/radiance` pin comment (window: {window[:200]!r}) — renovate tracking "
        "for the radiance docker pin is a plan Commands deliverable"
    )


def test_image_spec_shape():
    img = _image_block_values()
    assert str(img.get("tag")) == R.IMAGE_TAG, (
        f"C02 AC5 / cf-161: image tag is {img.get('tag')!r}, want {R.IMAGE_TAG!r} — the Q1 pin "
        "trio has not been retargeted (designed-red naming C02)"
    )
    assert img.get("pullPolicy") == "IfNotPresent", (
        f"C02 AC5: pullPolicy {img.get('pullPolicy')!r} — the digest-pinned upstream public "
        "image ships IfNotPresent (the :main+Always law is for OWNYOURIO re-exports only, gotcha 15)"
    )
    assert "digest" not in img, (
        "C02/D2: an image.digest FIELD exists — the repo posture is tag + digest-in-comment "
        "ledger; no chart here uses a digest field (gotcha 15)"
    )


def test_both_digests_ledgered_and_labeled():
    """AC5: BOTH radiance digests present, each labeled with WHICH identity
    it is (amd64 image-manifest vs index) — the RQ0 pin-shape nuance; an
    unlabeled digest pair is the ambiguity the guide's own pin hides."""
    text = _values_text()
    digests = set(re.findall(r"sha256:[0-9a-f]{64}", text))
    assert R.AMD64_IMAGE_MANIFEST in digests, (
        f"C02 AC5 / cf-161: the amd64 image-manifest digest {R.AMD64_IMAGE_MANIFEST[:16]}… is not "
        "ledgered in full 64-hex form (RESEARCH S4: the pin shape matters; valid for "
        f"{R.IMAGE_TAG}@<digest>) — designed-red naming C02's pin trio"
    )
    assert R.INDEX_DIGEST in digests, (
        f"C02 AC5 / cf-161: the tag's index digest {R.INDEX_DIGEST[:16]}… is not ledgered — both "
        "spellings ride the comment, each named (RQ0: 'pin shape matters')"
    )
    retired = [d for d in digests if any(d.startswith(p) for p in R.REFUSED_IMAGE_DIGESTS)]
    assert not retired, (
        f"cf-161 C02 AC3: the retired digests {retired} still ride the ledger — a stale "
        f"digest next to the live {R.IMAGE_TAG} tag is exactly the ambiguity the labeled "
        "ledger exists to kill (the ban set grows with every pin move: 1.17.0, then [2026-12-07 D39-A] 2.4.1, then [2026-12-08 D44] 2.6.0, then [2026-12-10 D58] 2.7.0)"
    )
    flat = " ".join(text.split())
    assert re.search(r"(?i)(amd64|image[- ]?manifest)", flat) and re.search(r"(?i)index", flat), (
        "C02 AC5: the digest ledger never says which is which (amd64 image manifest vs index)"
    )
    assert re.search(r"(?i)rebuild", flat), (
        "C02/D2: the tag-rebuild caution is unrecorded (the unified-vulkan-262 in-place "
        "rebuild precedent — why the digest ledger exists beside a tag pin)"
    )


def test_pack_ledger_comment():
    """The model-path comment carries the pack ledger (C02 task): HF repo,
    exact bytes, lfs sha, ungated — RESEARCH RQ0's pack ledger, the staging
    init's verification authority. C03 carrier re-aim: the ledger is lane data
    and sits in the fn roster block now (the image ledger above stays
    chart-side); same needles, region text of the block is the source."""
    text = R.lane_region_text("radiance")
    flat = " ".join(text.split())
    assert R.PACK_REPO in text, (
        f"C02 / cf-161: the pack ledger omits the HF repo {R.PACK_REPO} — designed-red naming "
        "C02's pack swap (the retired trunk's repo names the refused 1.x container)"
    )
    assert str(R.PACK_BYTES) in flat.replace(",", "").replace("_", "") , (
        f"C02: the pack byte count {R.PACK_BYTES:,} is not in the ledger (registry-grounded — "
        "the IQR-V4 swap moved it; a ledger carrying the old 121,969,901,568 is stale-by-value)"
    )
    assert R.PACK_LFS_SHA in text, (
        f"C02: the pack lfs sha {R.PACK_LFS_SHA[:8]}… is not ledgered in full (the 0af5e962… "
        "sha belongs to the startup-refused 1.x pack)"
    )
    assert re.search(r"(?i)ungated", flat), "C02/RQ0: 'ungated' (gated:False verified) is not stated"
