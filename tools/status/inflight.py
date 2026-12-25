#!/usr/bin/env python3
"""What's in flight on Pip FF7, as one short page: the first thing /pickup runs.

  python3 tools/status/inflight.py            # GitHub, DECISIONS, instructions version, RunPod, Linear if reachable
  python3 tools/status/inflight.py --days 5   # DECISIONS lines from the last 5 days (default 1, newest 15 shown)
  python3 tools/status/inflight.py --no-runpod --no-linear

It prints a summary for a session to read instead of raw API output. It never writes anything
and never stores status: the board stays the only home for status (CLAUDE.md).

GitHub goes through `gh api` (cloud threads and the PC both have it). If that fails (a 403 when the
account's GitHub isn't linked, or no `gh` at all), it falls back to unauthenticated reads of
api.github.com: the repo is public, so that works, at 60 calls an hour per address. Linear is tried at
api.linear.app with LINEAR_API_KEY if set, or with the key the cloud proxy injects; if neither
works, it says so and the /pickup skill reads Linear through the connector instead.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from board import claim_status  # noqa: E402

REPO = "BaronVonDerpsalot/Pip-ff7"
ROOT = Path(__file__).resolve().parents[2]
NOW = dt.datetime.now(dt.timezone.utc)

DOCS_PREFIXES = ("docs/",)
TOOL_PREFIXES = ("tools/", ".claude/", ".github/")
HIGH_STAKES = (".blend", ".ogv")


def _public(path: str):
    """Unauthenticated read of api.github.com (the repo is public; 60 calls an hour)."""
    req = urllib.request.Request("https://api.github.com/" + path.lstrip("/"),
                                 headers={"Accept": "application/vnd.github+json", "User-Agent": "pip-ff7-inflight"})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return json.loads(r.read().decode() or "null")
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"public api.github.com {path} failed: HTTP {e.code}"
                           + (" (rate limit: 60 calls an hour)" if e.code in (403, 429) else "")) from e


_USE_PUBLIC = False


def gh(path: str):
    global _USE_PUBLIC
    if not _USE_PUBLIC:
        try:
            out = subprocess.run(["gh", "api", path], capture_output=True, text=True, timeout=60)
            if out.returncode == 0:
                return json.loads(out.stdout or "null")
            err = out.stderr.strip() or f"gh api {path} failed"
        except FileNotFoundError:
            err = "gh not installed"
        _USE_PUBLIC = True
        print(f"(gh api failed: {err[:120]}. Falling back to unauthenticated api.github.com for the rest of this run.)", file=sys.stderr)
    return _public(path)


def gh_all(path: str, cap: int = 10):
    """Page with per_page/page by hand (--paginate can stop after page one)."""
    items, sep = [], "&" if "?" in path else "?"
    for page in range(1, cap + 1):
        chunk = gh(f"{path}{sep}per_page=100&page={page}")
        items += chunk
        if len(chunk) < 100:
            break
    return items


def age(ts: str) -> str:
    t = dt.datetime.fromisoformat(ts.replace("Z", "+00:00"))
    h = (NOW - t).total_seconds() / 3600
    return f"{h:.0f}h" if h < 48 else f"{h / 24:.0f}d"


def kind_of(files: list[str]) -> str:
    if any(f.endswith(HIGH_STAKES) for f in files) or any("pip_rig" in f or "pip-rig" in f for f in files):
        return "HIGH-STAKES (rig/LFS: needs the user's yes)"
    if all(f.startswith(DOCS_PREFIXES) or f.endswith(".md") for f in files):
        return "docs-only (merge at once)"
    if all(f.startswith(TOOL_PREFIXES) or f.startswith(DOCS_PREFIXES) or f.endswith(".md") for f in files):
        return "tools-only (merge when its own test passes)"
    return "game (merge after import + probe)"


def section_prs() -> None:
    print("## Open PRs")
    try:
        prs = gh_all(f"repos/{REPO}/pulls?state=open")
    except Exception as e:  # noqa: BLE001
        print(f"- GitHub not reachable: {e}")
        return
    if not prs:
        print("- none")
        return
    commits: dict[int, set[str]] = {}
    info = []
    for p in prs:
        n = p["number"]
        files = [f["filename"] for f in gh_all(f"repos/{REPO}/pulls/{n}/files", cap=3)]
        commits[n] = {c["sha"] for c in gh_all(f"repos/{REPO}/pulls/{n}/commits", cap=3)}
        thes = sorted(set(re.findall(r"THE-\d+", f"{p['title']} {p['head']['ref']} {p.get('body') or ''}")))
        handover = [f for f in files if f.startswith("docs/handover/")]
        info.append((p, files, thes, handover))
    heads = {p["number"]: p["head"]["sha"] for p, *_ in info}
    for p, files, thes, handover in sorted(info, key=lambda x: x[0]["number"]):
        n = p["number"]
        on_top_of = [m for m, sha in heads.items() if m != n and sha in commits[n]]
        on_top_of += [q["number"] for q, *_ in info if q["head"]["ref"] == p["base"]["ref"] and q["number"] not in on_top_of]
        shares = [m for m in commits if m != n and m not in on_top_of and n not in
                  [k for k, sh in heads.items() if sh in commits[m]] and commits[n] & commits[m]]
        bits = ["draft" if p["draft"] else "ready", f"idle {age(p['updated_at'])}", kind_of(files)]
        if thes:
            bits.append(",".join(thes))
        if on_top_of:
            bits.append("STACKED on " + ", ".join(f"#{m}" for m in sorted(on_top_of)) + " (merge those first, or supersede)")
        if shares:
            bits.append("SHARES COMMITS with " + ", ".join(f"#{m}" for m in sorted(shares)) + " (one copy of the work is enough)")
        if handover:
            bits.append("holds handover notes: " + ", ".join(handover))
        print(f"- #{n} {p['title'][:80]} — " + "; ".join(bits))
    drafts = sum(1 for p, *_ in info if p["draft"])
    print(f"- {len(info)} open, {drafts} drafts. Under CLAUDE.md 'Commits', only high-stakes or failed-probe work should still be open.")


def section_decisions(days: int) -> None:
    print(f"\n## DECISIONS from the last {days} days")
    path = ROOT / "docs" / "DECISIONS.md"
    since = (NOW - dt.timedelta(days=days)).date()
    hits = []
    for line in path.read_text(encoding="utf-8").splitlines():
        m = re.match(r"- (\d{4}-\d{2}-\d{2})(?: —|:) (.*)", line)
        if m and dt.date.fromisoformat(m.group(1)) >= since:
            hits.append(f"- {m.group(1)}: {m.group(2)[:110]}")
    if len(hits) > 15:
        print(f"- ({len(hits) - 15} older lines left out: grep '^- <date>' docs/DECISIONS.md)")
    print("\n".join(hits[-15:]) or "- none")


def section_instructions() -> None:
    print("\n## Instructions version")
    text = (ROOT / "docs" / "planning.md").read_text(encoding="utf-8")
    m = re.search(r"Pip FF7 rules (v[\w-]+)", text)
    print(f"- planning.md carries {m.group(1) if m else 'no version'}. If your own instructions say an older one, tell the user to paste the new block into this account.")


def section_runpod() -> None:
    print("\n## RunPod")
    ks = ROOT / "tools" / "runpod" / "killswitch.py"
    try:
        out = subprocess.run([sys.executable, str(ks), "status"], capture_output=True, text=True, timeout=40)
        text = (out.stdout or out.stderr).strip().splitlines()
        print("\n".join(f"- {t}" for t in text[:12]) or "- no output")
    except Exception as e:  # noqa: BLE001
        print(f"- not reachable from here ({e.__class__.__name__}); skip unless a job needs a pod")


STARTED_Q = """
query($team: String!, $after: String) {
  issues(first: 50, after: $after, filter: {team: {key: {eq: $team}}, state: {type: {eq: "started"}}}) {
    pageInfo { hasNextPage endCursor }
    nodes { identifier title state { name } labels { nodes { name } }
            comments(last: 5) { nodes { createdAt updatedAt body } } }
  }
}"""

REST_Q = """
query($team: String!) {
  handoff: issues(first: 50, filter: {team: {key: {eq: $team}}, state: {type: {nin: ["completed", "canceled"]}},
                   labels: {parent: {name: {eq: "Handoff"}}}}) {
    nodes { identifier title labels { nodes { name } } }
  }
  polish: issues(first: 50, filter: {team: {key: {eq: $team}}, state: {type: {nin: ["completed", "canceled"]}},
                  labels: {name: {eq: "polish-due"}}}) {
    nodes { identifier title createdAt }
  }
  projects(filter: {name: {eq: "Pip FF7"}}) { nodes { projectUpdates(first: 1) { nodes { createdAt updatedAt body } } } }
}"""


def linear(query: str, **variables) -> dict:
    headers = {"Content-Type": "application/json", "User-Agent": "pip-inflight",
               "Authorization": os.environ.get("LINEAR_API_KEY", "proxy")}
    body = json.dumps({"query": query, "variables": {"team": "THE", **variables}}).encode()
    req = urllib.request.Request("https://api.linear.app/graphql", data=body, headers=headers)
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.loads(r.read())["data"]


def section_linear() -> None:
    print("\n## Linear")
    try:
        started, after = [], None
        while True:
            page = linear(STARTED_Q, after=after)["issues"]
            started += page["nodes"]
            if not page["pageInfo"]["hasNextPage"]:
                break
            after = page["pageInfo"]["endCursor"]
        data = linear(REST_Q)
    except Exception as e:  # noqa: BLE001
        print(f"- not reachable from the script ({e.__class__.__name__}). Read it through the Linear connector (/pickup step 3).")
        return
    groups: dict[str, list[str]] = {"held": [], "released": [], "lapsed": [], "free": []}
    waiting = []
    for i in started:
        names = [l["name"] for l in i["labels"]["nodes"]]
        comments = sorted(i["comments"]["nodes"], key=lambda c: c["createdAt"])
        status, who = claim_status(comments)
        if i["state"]["name"] == "In Review" or ("User" in names and status != "held"):
            waiting.append(i["identifier"])
            continue
        touched = age(max(c["updatedAt"] for c in comments)) if comments else "no comments"
        groups[status].append(f"- {i['identifier']} {i['title'][:70]} — {who + ', ' if who else ''}last touched {touched}")
    for status, title in (("held", "Being worked on (claimed, touched in the last 12h; leave these alone)"),
                          ("released", "Released: free to take"),
                          ("lapsed", "Claim lapsed (over 12h quiet): free to take after reading the baton"),
                          ("free", "In Progress with no claim in the last 5 comments: check before taking")):
        if groups[status]:
            print(f"{title}:")
            print("\n".join(groups[status]))
    print(f"Built, waiting on the user ({len(waiting)}; nothing for an agent to do or read): {', '.join(waiting) or 'none'}")
    print("Handoff inbox:")
    for i in data["handoff"]["nodes"]:
        to = [l["name"] for l in i["labels"]["nodes"] if l["name"].startswith("For ")]
        print(f"- {i['identifier']} {i['title'][:70]} — {', '.join(to) or 'no addressee'}")
    if not data["handoff"]["nodes"]:
        print("- empty")
    polish = sorted(data["polish"]["nodes"], key=lambda i: i["createdAt"])
    print(f"Polish debt ({len(polish)} open; the cap is 5, or 2 of a kind):")
    print("\n".join(f"- {i['identifier']} {i['title'][:70]} — {age(i['createdAt'])} old" for i in polish) or "- none")
    updates = [u for p in data["projects"]["nodes"] for u in p["projectUpdates"]["nodes"]]
    if updates:
        text = re.sub(r"\[([^\]]+)\]\(https?://[^)]+\)", r"\1", updates[0]["body"])
        print(f"\n## Newest roll-up (posted {age(updates[0]['createdAt'])} ago, edited {age(updates[0]['updatedAt'])} ago)\n{text}")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--days", type=int, default=1)
    ap.add_argument("--no-runpod", action="store_true")
    ap.add_argument("--no-linear", action="store_true")
    a = ap.parse_args()
    print(f"# In flight, {NOW:%Y-%m-%d %H:%M} UTC\n")
    section_prs()
    section_decisions(a.days)
    section_instructions()
    if not a.no_runpod:
        section_runpod()
    if not a.no_linear:
        section_linear()


if __name__ == "__main__":
    main()
