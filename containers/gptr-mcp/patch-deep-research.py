#!/usr/bin/env python3
"""Forward research_observer into DeepResearchSkill's nested researchers.

DeepResearchSkill.process_query() spawns one GPTResearcher per sub-query
and does not forward the parent's research_observer. The fetch events
those nested researchers emit therefore reach a None observer and the
scraped/fetch_failed counts stay 0 for every deep run. This build-time
step adds the one forwarding line next to the existing mcp_configs /
mcp_strategy forwarding in the installed gpt_researcher package, and
fails the build if the anchor does not occur exactly once, so a pin
move that reshapes the call stops the build instead of silently
shipping counts that read 0.
"""

import os
import sys


def locate_deep_research() -> str | None:
    # Scan sys.path for the installed file instead of importing the
    # package: importing gpt_researcher pulls its whole dependency
    # tree, which this build-time step does not need.
    for entry in sys.path:
        candidate = os.path.join(entry, "gpt_researcher", "skills", "deep_research.py")
        if os.path.isfile(candidate):
            return candidate
    return None


def main() -> int:
    path = locate_deep_research()
    if path is None:
        print("FAIL: gpt_researcher/skills/deep_research.py not found on sys.path", file=sys.stderr)
        return 1
    with open(path, encoding="utf-8") as fh:
        text = fh.read()

    anchor = "mcp_strategy=self.researcher.mcp_strategy\n"
    if text.count(anchor) != 1:
        print(
            f"FAIL: expected exactly one {anchor.strip()!r} anchor in {path}, "
            f"got {text.count(anchor)} (GPTR_RESEARCHER_VERSION moved?)",
            file=sys.stderr,
        )
        return 1
    if "research_observer=self.researcher.research_observer" in text:
        print(f"FAIL: {path} already forwards research_observer", file=sys.stderr)
        return 1

    indent = " " * 24
    # The anchor is the call's last keyword, so it carries no trailing
    # comma; the inserted line needs one added to the anchor first.
    patched = text.replace(
        anchor,
        anchor.rstrip("\n")
        + f",\n{indent}research_observer=self.researcher.research_observer,\n",
        1,
    )
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(patched)
    print(f"patched {path}: research_observer forwarded to nested researchers")
    return 0


if __name__ == "__main__":
    sys.exit(main())