"""Rendering: the safe text form, the ntfy publish, and the confirm page.

One escaping function feeds every surface (`safe_text`), applied exactly once per
value. Applying it twice would double-encode (`&amp;lt;`), and applying a different
escaping per surface would let the notification and the confirm page describe the same
command differently — which is precisely the disguise the runbook asks this service to
prevent.

The single pass is what makes the size arithmetic below exact: after escaping, the
text is ASCII, so one character is one byte against ntfy's message limit.
"""

from __future__ import annotations

import json
from dataclasses import dataclass

from .config import Config
from .store import STATUS_PENDING, Approval

# ntfy's `message-size-limit` stays at 4096 while APNS/FCM delivery is in play
# (RESEARCH Ask 4: "If FCM and/or APNS is used, the limit should stay 4K"). The
# budget below is the whole rendered publish — headers plus body — not the raw
# command length, because the Actions header carries the tokens and grows first.
NTFY_MESSAGE_SIZE_LIMIT = 4096

PRIORITY_DEV = 3
PRIORITY_ADMIN = 5

TRUNCATION_NOTE = "[truncated — open the confirm page for the full command]"

ACTION_LABEL_APPROVE = "Approve"
ACTION_LABEL_DENY = "Deny"
ACTION_LABEL_CONFIRM = "Read command"

# Characters that always leave the safe form: the backslash first, because escaping
# it is what keeps `\x41` in the output unambiguously ours rather than a literal
# backslash that happens to be followed by "x41".
_LITERAL_ESCAPES = {"\\": "\\\\", "&": "&amp;", "<": "&lt;", ">": "&gt;"}


@dataclass(frozen=True)
class PublishContent:
    headers: dict[str, str]
    body: str

    def rendered_size(self) -> int:
        return rendered_size(self.headers, self.body)


def safe_text(value: str) -> str:
    r"""The canonical safe rendering of untrusted text.

    ASCII control characters become `\xHH` and every other non-printable or non-ASCII
    code point `\uHHHH` — the JSON convention, chosen so the escaped form reads the
    same way to a human and to the next tool that parses it. Either way a command
    cannot forge an extra line in the notification or hide a byte the approver's font
    would render as something innocent. `&`, `<` and `>` become HTML entities, which
    is what lets the same string be dropped into the confirm page without a second
    pass.
    """
    out: list[str] = []
    for char in value:
        literal = _LITERAL_ESCAPES.get(char)
        if literal is not None:
            out.append(literal)
            continue
        code = ord(char)
        if 0x20 <= code < 0x7F:
            out.append(char)
        elif code < 0x20 or code == 0x7F:
            out.append(f"\\x{code:02x}")
        else:
            out.append(f"\\u{code:04x}")
    return "".join(out)


def decisions_url(config: Config, request_id: str) -> str:
    return f"{config.approvals_base_url}/v1/decisions/{request_id}"


def confirm_url(config: Config, approval: Approval) -> str:
    """The admin path's view target. The approve token rides as a query parameter —
    that is the contract's shape for this endpoint, and the same token the Approve
    button would have carried. No separate view token is minted: a second capability
    for the same decision would double the window in which one command can be
    approved.
    """
    return (
        f"{config.approvals_base_url}/v1/confirm/{approval.id}"
        f"?token={approval.approve_token}"
    )


def build_publish(approval: Approval, config: Config) -> PublishContent:
    """Render the notification, truncated to the message limit if it does not fit.

    A command that overflows loses its tail and gains a `view` action to the confirm
    page, which always renders the full command: truncation never hides the decision,
    it moves the detail one tap away.
    """
    command = safe_text(approval.command)
    content = _render(approval, config, command, with_view=False, note="")
    if content.rendered_size() <= NTFY_MESSAGE_SIZE_LIMIT:
        return content

    trimmed = _render(approval, config, "", with_view=True, note=TRUNCATION_NOTE)
    # The preview is followed by a newline before the note, so the empty render above
    # is one byte light: reserve it, or the belt below fires on an off-by-one and
    # halves a preview that already fit.
    budget = NTFY_MESSAGE_SIZE_LIMIT - trimmed.rendered_size() - 1
    preview = command[: max(0, budget)].rstrip("\\")
    content = _render(approval, config, preview, with_view=True, note=TRUNCATION_NOTE)
    # Belt for the arithmetic above: keep shortening while the render is over the
    # limit. Every pass drops at least one byte, so this terminates.
    while content.rendered_size() > NTFY_MESSAGE_SIZE_LIMIT and preview:
        preview = preview[: len(preview) // 2]
        content = _render(
            approval, config, preview, with_view=True, note=TRUNCATION_NOTE
        )
    return content


def _render(
    approval: Approval, config: Config, command: str, *, with_view: bool, note: str
) -> PublishContent:
    admin = approval.topic == config.topic_admin
    if note:
        command_block = f"{command}\n{note}" if command else note
    else:
        command_block = command
    body = (
        f"host: {safe_text(approval.host)}\n"
        f"user: {safe_text(approval.user)}\n"
        f"sha256: {approval.sha256[:16]}\n"
        f"command:\n{command_block}"
    )
    return PublishContent(
        headers={
            "Title": f"Warpgate approval: {safe_text(approval.user)}@{safe_text(approval.host)}",
            "Priority": str(PRIORITY_ADMIN if admin else PRIORITY_DEV),
            "Tags": "warning" if admin else "computer",
            "Actions": actions_header(approval, config, with_view=with_view),
            "Content-Type": "text/plain; charset=utf-8",
        },
        body=body,
    )


def actions_header(approval: Approval, config: Config, *, with_view: bool) -> str:
    """The ntfy `Actions` header.

    Dev path: two `http` actions that post their token in a JSON body, so approval is
    one tap on an unlocked phone. Admin path: a `view` action that opens the confirm
    page plus an `http` Deny — the asymmetry is deliberate, an admin command must
    never be approvable from a lock screen.

    The syntax is ntfy's short header form (actions separated by `;`, values quoted
    when they carry punctuation), and ntfy accepts at most three actions — which is
    what the truncated dev case needs, and no more.
    """
    target = decisions_url(config, approval.id)
    actions: list[str] = []
    if approval.topic == config.topic_admin or with_view:
        actions.append(f"view, {ACTION_LABEL_CONFIRM}, {confirm_url(config, approval)}")
    if approval.topic != config.topic_admin and approval.approve_token:
        actions.append(
            _http_action(ACTION_LABEL_APPROVE, target, approval.approve_token)
        )
    if approval.deny_token:
        actions.append(_http_action(ACTION_LABEL_DENY, target, approval.deny_token))
    return "; ".join(actions)


def _http_action(label: str, url: str, token: str) -> str:
    body = json.dumps({"token": token}, separators=(",", ":"))
    return (
        f"http, {label}, {url}, method=POST, "
        f"headers.Content-Type=application/json, body='{body}', clear=true"
    )


def rendered_size(headers: dict[str, str], body: str) -> int:
    header_bytes = sum(
        len(f"{name}: {value}".encode("utf-8")) + 2 for name, value in headers.items()
    )
    return header_bytes + len(body.encode("utf-8")) + 2


def confirm_page(approval: Approval) -> str:
    """The confirm page: the full command, escaped, with Approve and Deny controls.

    There is no script on this page. The buttons are plain form posts, which is why
    the decisions endpoint also accepts a form-encoded body: a page that hands out a
    single-use capability token should not run code of its own in the approver's
    browser.
    """
    rows = "".join(
        f"<tr><th>{label}</th><td>{value}</td></tr>"
        for label, value in (
            ("host", safe_text(approval.host)),
            ("user", safe_text(approval.user)),
            ("request", safe_text(approval.id)),
            ("sha256", safe_text(approval.sha256)),
            ("wrapper source ip", safe_text(approval.source_ip)),
            ("asked at", safe_text(approval.created_at)),
            ("expires at", safe_text(approval.expires_at)),
        )
    )
    target = safe_text(f"/v1/decisions/{approval.id}")
    closing = ""
    if approval.status != STATUS_PENDING:
        closing = (
            f'<p class="state">This request is <strong>{safe_text(approval.status)}</strong>.'
            " No decision can be taken here.</p>"
        )
        buttons = ""
    else:
        buttons = (
            f'<form method="post" action="{target}">'
            f'<input type="hidden" name="token" value="{safe_text(approval.approve_token)}">'
            '<button class="approve" type="submit" name="decision" value="approve">Approve</button>'
            "</form>"
            f'<form method="post" action="{target}">'
            f'<input type="hidden" name="token" value="{safe_text(approval.deny_token)}">'
            '<button class="deny" type="submit" name="decision" value="deny">Deny</button>'
            "</form>"
        )
    return (
        "<!doctype html>\n"
        '<html lang="en"><head><meta charset="utf-8">'
        '<meta http-equiv="Content-Security-Policy" '
        "content=\"default-src 'none'; form-action 'self'; style-src 'unsafe-inline'\">"
        '<meta name="referrer" content="no-referrer">'
        "<title>Warpgate approval</title>"
        "<style>body{font:16px/1.5 system-ui,sans-serif;margin:2rem auto;max-width:44rem;"
        "padding:0 1rem}table{border-collapse:collapse;margin:0 0 1rem}th{text-align:left;"
        "padding:.2rem 1rem .2rem 0;font-weight:600;white-space:nowrap}td{padding:.2rem 0}"
        "pre{background:#f2f2f2;padding:1rem;overflow-x:auto;white-space:pre-wrap;"
        "word-break:break-all;border-left:4px solid #888}button{font:inherit;padding:.6rem "
        "1.4rem;margin:.3rem 0;border:0;cursor:pointer;color:#fff;border-radius:4px}"
        "button.approve{background:#1c7c3c}button.deny{background:#a12622}.state{font-weight:600}"
        "</style></head><body>"
        "<h1>Approve this command?</h1>"
        f"<table><tbody>{rows}</tbody></table>"
        f"<pre>{safe_text(approval.command)}</pre>"
        f"{closing}{buttons}"
        "<p>Both buttons are single-use: whichever you press spends this request, and a"
        " second tap does nothing. If you do nothing, the command is denied when the"
        " request expires.</p>"
        "</body></html>\n"
    )
