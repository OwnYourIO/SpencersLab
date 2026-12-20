# C21 — charts/warpgate: the seat legs' Password-Manager swap (AC5/AC6/AC7).
#
# Contract graded here (chunks/C21.md):
#   - AC5 contract invariance: the produced Secret NAMES and the set of
#     Secret KEYS each ExternalSecret produces are frozen against the
#     pre-C21 render (the branch tip before C21's first commit, captured
#     2026-12-19); only secretStoreRef, store names and the added property
#     legs may move. This arm is green before AND after the swap — it
#     reddens if dev moves a produced name or key.
#   - AC6: every PM read names bitwarden-login, kind: SecretStore, and
#     carries property: password (D-O's single rule) — with the ONE named
#     exception the 2026-12-20 O-1 hand introduced: WARPGATE_SSO_CLIENT_ID
#     reads the login item's `username` (the client id), every other leg
#     stays password. DESIGNED RED against the BSM-shaped tree.
#   - AC7: the two seats' leg sets are disjoint — a seat's render names no
#     leg key carrying the peer's prefix — and each seat reads its own
#     <inst>-mcp-key leg (the seed-side reader of the one-item-two-readers
#     pair; the umbrella-side twin is graded by surface.sh t18).
#   - the composed-URL one-item law: the <inst>-db leg is read by BOTH the
#     instance ES and the DB ES (one item, two consumers).
#
# Run per-directory: python3 -m pytest charts/warpgate/tests -q

from __future__ import annotations

import pytest

import warpgate_testlib as W

REPO_ROOT = W.REPO_ROOT

# The pre-C21 frozen contract (captured from the branch-tip render,
# 2026-12-19): ES name -> (data[] secretKeys, template data keys).
FROZEN_ES = {
    "warpgate-secret": (
        {"dbPassword", "WARPGATE_ADMIN_PASSWORD", "WARPGATE_ENCRYPTION_KEY",
         "WARPGATE_API_TOKEN", "WARPGATE_SSO_CLIENT_ID", "WARPGATE_SSO_CLIENT_SECRET"},
        {"databaseUrl"},
    ),
    "warpgate-db-app": ({"password"}, {"username"}),
    "warpgate-seed-key": ({"key"}, set()),
}

PM_STORE = {"name": "bitwarden-login", "kind": "SecretStore"}

# Per-seat leg overlay: seven leg keys per bastion (D-O keeps every key),
# values marked with the seat so a cross-seat leg read is visible in the
# rendered remoteRef.key. Owner ruling 2026-12-20 moved every leg key to the
# vault-item convention `<legPath>-warpgate-<suffix>` (legPath = the seat's
# word, dev/admin); the derivation no longer rides appName.
def _legpath(inst: str) -> str:
    return inst[len("warpgate-"):]  # warpgate-dev -> dev, warpgate-admin -> admin


def _legs(inst: str) -> dict:
    lp = _legpath(inst)
    return {f"{lp}-warpgate-{s}": f"{lp}-warpgate-mark-{s}"
            for s in ("db", "password", "encryption-key", "api-token",
                      "sso-client-id", "sso-client-secret", "mcp-key")}


_ok, _reason = W.helm_available()
_requires_helm = pytest.mark.skipif(not _ok, reason=_reason)
_deps_ok, _deps_reason = W.deps_ready()
_requires_deps = pytest.mark.skipif(not _deps_ok, reason=_deps_reason)


def _seat_docs(inst: str) -> list[dict]:
    return W.docs_for(inst, {"bitwardenIds": _legs(inst)})


def _ess(docs: list[dict]) -> dict:
    out = {}
    for d in W.find(docs, "ExternalSecret"):
        name = d["metadata"]["name"]
        spec = d.get("spec") or {}
        keys = {x.get("secretKey") for x in spec.get("data") or []}
        tmpl = ((spec.get("target") or {}).get("template") or {}).get("data") or {}
        out[name] = (keys, set(tmpl))
    return out


# --- AC5: produced names and key sets are frozen --------------------------------


@_requires_helm
@_requires_deps
def test_produced_contract_is_invariant():
    for inst in ("warpgate-admin", "warpgate-dev"):
        got = _ess(_seat_docs(inst))
        assert set(got) == set(FROZEN_ES), (
            f"C21 AC5: {inst} renders ExternalSecrets {sorted(got)}, "
            f"want the frozen set {sorted(FROZEN_ES)}"
        )
        for name, (keys, tmpl) in FROZEN_ES.items():
            assert got[name] == (keys, tmpl), (
                f"C21 AC5: {inst}/{name} produces keys {sorted(got[name][0])} + "
                f"template {sorted(got[name][1])}, want {sorted(keys)} + {sorted(tmpl)}"
            )


# --- AC6: every read is bitwarden-login / SecretStore / property password --------


@_requires_helm
@_requires_deps
def test_every_read_is_the_pm_login_shape():
    for inst in ("warpgate-admin", "warpgate-dev"):
        for d in W.find(_seat_docs(inst), "ExternalSecret"):
            name = d["metadata"]["name"]
            spec = d.get("spec") or {}
            sr = spec.get("secretStoreRef") or {}
            assert {"name": sr.get("name"), "kind": sr.get("kind")} == PM_STORE, (
                f"C21 AC6: {inst}/{name} secretStoreRef {sr!r}, want {PM_STORE} "
                "(2026-12-19 Password-Manager-only ruling)"
            )
            for x in spec.get("data") or []:
                rr = x.get("remoteRef") or {}
                secret_key = x.get("secretKey")
                # The 2026-12-20 O-1 hand: the owner handed ONE login item
                # per instance carrying the SSO client id as its username and
                # the client secret as its password, so the client-id leg
                # reads `username` — the ONE named exception to D-O's
                # password rule (the token-proxy template's one-item shape).
                # Every other leg stays password; the exception is graded as
                # exactly that leg, never as a blanket pass.
                want = "username" if secret_key == "WARPGATE_SSO_CLIENT_ID" else "password"
                assert rr.get("property") == want, (
                    f"C21 AC6: {inst}/{name} leg {secret_key!r} carries "
                    f"property {rr.get('property')!r}, want {want} (D-O; the "
                    "SSO client-id leg alone reads the item's username)"
                )


# --- AC7: the seats' leg sets are disjoint ---------------------------------------


@_requires_helm
@_requires_deps
def test_seat_leg_sets_are_disjoint():
    for inst, peer in (("warpgate-admin", "warpgate-dev"), ("warpgate-dev", "warpgate-admin")):
        docs = _seat_docs(inst)
        for d in W.find(docs, "ExternalSecret"):
            for x in (d.get("spec") or {}).get("data") or []:
                key = str((x.get("remoteRef") or {}).get("key"))
                assert key, (
                    f"C21 AC7: {inst}/{d['metadata']['name']} leg "
                    f"{x.get('secretKey')!r} rendered an empty remoteRef.key — "
                    "the template reads a leg key the overlay does not carry"
                )
                assert key.startswith(f"{_legpath(inst)}-warpgate-"), (
                    f"C21 AC7: {inst} seat reads leg {key!r} — every leg key "
                    "must carry this seat's own <legPath>-warpgate- prefix "
                    "(D-L's per-seat leg discipline is the surviving fence)"
                )
                assert _legpath(peer) not in key, (
                    f"C21 AC7: {inst} seat names the peer prefix in leg {key!r}"
                )


# --- the composed-URL one-item law: <inst>-db feeds both ESes --------------------


@_requires_helm
@_requires_deps
def test_db_leg_is_one_item_two_readers():
    for inst in ("warpgate-admin", "warpgate-dev"):
        docs = _seat_docs(inst)
        leg = {}
        for d in W.find(docs, "ExternalSecret"):
            for x in (d.get("spec") or {}).get("data") or []:
                secret_key = x.get("secretKey")
                if secret_key in ("dbPassword", "password"):
                    leg[d["metadata"]["name"]] = (x.get("remoteRef") or {}).get("key")
        assert set(leg) == {"warpgate-secret", "warpgate-db-app"}, (
            f"C21: the db leg readers are {sorted(leg)}, want both ESes"
        )
        assert len(set(leg.values())) == 1, (
            f"C21: the two ESes read different items ({leg}) — the database "
            "password is ONE item with two consumers"
        )
        assert list(leg.values())[0] == f"{_legpath(inst)}-warpgate-mark-db", (
            f"C21: the db legs read {leg!r}, not the seat's own "
            f"<legPath>-warpgate-db leg"
        )