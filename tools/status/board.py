#!/usr/bin/env python3
"""The everyday Linear jobs from the shell, in a few lines of output.

Loading the Linear connector's tools costs a thread far more reading than the job itself, so use this first and
the connector only for what it can't do (docs/recipes/board-and-tools.md, "board.py").

  python3 tools/status/board.py show THE-12 [--comments 3]
  python3 tools/status/board.py list "In Progress" [--label Code]
  python3 tools/status/board.py claim THE-12 --by wgv --thread "Fix the lamps" [--agent Code]
  python3 tools/status/board.py baton THE-12 baton.md        # edits the baton in place, or posts the first one
  python3 tools/status/board.py comment THE-12 note.md       # "-" reads the text from stdin
  python3 tools/status/board.py state THE-12 "In Review"
  python3 tools/status/board.py owner THE-12 User            # swaps the Owner label, keeps the others
  python3 tools/status/board.py new "Title" body.md --owner Code [--label Tools] [--state Backlog] [--milestone M9]

Uses LINEAR_API_KEY if set, or the key the cloud proxy adds. If neither works it says so: use the connector.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import re
import sys
import urllib.error
import urllib.request

TEAM = "THE"
PROJECT = "Pip FF7"
OWNERS = ("User", "Planning", "Code", "Cowork", "Antigravity")
LAPSE_HOURS = 12
CLAIM = re.compile(r"^\W*Claimed\b", re.I)
RELEASED = re.compile(r"^\W*Released\b|\*\*Released", re.I)
BATON = re.compile(r"^\W*Baton\b", re.I)


def call(query: str, **variables):
    """One GraphQL call. Exits with a plain message on any failure, so a write is never assumed to have worked."""
    req = urllib.request.Request(
        "https://api.linear.app/graphql", data=json.dumps({"query": query, "variables": variables}).encode(),
        headers={"Content-Type": "application/json", "User-Agent": "pip-board",
                 "Authorization": os.environ.get("LINEAR_API_KEY", "proxy")})
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            out = json.loads(r.read())
    except urllib.error.HTTPError as e:
        sys.exit(f"Linear said no (HTTP {e.code}): {e.read().decode(errors='replace')[:300]}")
    except OSError as e:
        sys.exit(f"Linear can't be reached from here ({e}). Use the Linear connector.")
    if out.get("errors"):
        sys.exit(f"Linear said no: {out['errors'][0].get('message', '')[:300]}")
    return out["data"]


def issue(key: str, comments: int = 50) -> dict:
    d = call("""query($id: String!, $n: Int!) { issue(id: $id) { id identifier title url description
        state { name type } projectMilestone { name } team { id } labels { nodes { id name } }
        comments(last: $n) { nodes { id createdAt updatedAt body } } } }""", id=key, n=comments)["issue"]
    d["comments"] = sorted(d["comments"]["nodes"], key=lambda c: c["createdAt"])
    return d


def hours(ts: str) -> float:
    return (dt.datetime.now(dt.timezone.utc) - dt.datetime.fromisoformat(ts.replace("Z", "+00:00"))).total_seconds() / 3600


def claim_status(comments: list[dict]) -> tuple[str, str]:
    """('free' | 'released' | 'lapsed' | 'held', who) from an issue's comments, oldest first."""
    who, held = "", ""
    for c in comments:
        if CLAIM.match(c["body"]):
            m = re.search(r"\baccount (\w+)", c["body"][:300])
            who, held = (m.group(1) if m else "?"), "held"
        if RELEASED.search(c["body"][:600]) and held:
            held = "released"
    if not held:
        return "free", ""
    if held == "held" and min(hours(c.get("updatedAt") or c["createdAt"]) for c in comments) > LAPSE_HOURS:
        held = "lapsed"
    return held, who


def text_from(path: str) -> str:
    text = sys.stdin.read() if path == "-" else open(path, encoding="utf-8").read()
    if not text.strip():
        sys.exit("The text is empty; nothing sent.")
    return text.strip()


def state_id(name: str) -> str:
    nodes = call("query($t: String!) { team(id: $t) { states(first: 30) { nodes { id name } } } }", t=TEAM)["team"]["states"]["nodes"]
    for s in nodes:
        if s["name"].lower() == name.lower():
            return s["id"]
    sys.exit(f"No status '{name}'. There are: {', '.join(s['name'] for s in nodes)}")


def label_id(name: str) -> str:
    nodes = call("query($n: String!) { issueLabels(filter: {name: {eq: $n}}) { nodes { id } } }", n=name)["issueLabels"]["nodes"]
    if len(nodes) != 1:
        sys.exit(f"{len(nodes)} labels are called '{name}'; nothing changed.")
    return nodes[0]["id"]


def update(uid: str, **fields) -> None:
    if not call("mutation($id: String!, $i: IssueUpdateInput!) { issueUpdate(id: $id, input: $i) { success } }",
                id=uid, i=fields)["issueUpdate"]["success"]:
        sys.exit("Linear did not make the change.")


def post(uid: str, body: str) -> None:
    if not call("mutation($i: CommentCreateInput!) { commentCreate(input: $i) { success } }",
                i={"issueId": uid, "body": body})["commentCreate"]["success"]:
        sys.exit("Linear did not post the comment.")


def cmd_show(a) -> None:
    i = issue(a.issue)
    status, who = claim_status(i["comments"])
    print(f"{i['identifier']} {i['title']}\n{i['state']['name']} | {(i['projectMilestone'] or {}).get('name', 'no milestone')} | "
          f"{', '.join(l['name'] for l in i['labels']['nodes'])} | claim: {status} {who}\n{i['url']}\n\n{i['description'] or ''}")
    for c in i["comments"][-a.comments:] if a.comments else []:
        print(f"\n--- {c['createdAt'][:16]}\n{c['body']}")


def cmd_list(a) -> None:
    cursor, n = None, 0
    flt = {"team": {"key": {"eq": TEAM}}, "state": {"name": {"eqIgnoreCase": a.state}}}
    if a.label:
        flt["labels"] = {"name": {"eq": a.label}}
    while True:
        d = call("""query($f: IssueFilter, $c: String) { issues(first: 100, after: $c, filter: $f) { pageInfo { hasNextPage endCursor }
            nodes { identifier title labels { nodes { name } } } } }""", f=flt, c=cursor)["issues"]
        for i in d["nodes"]:
            n += 1
            print(f"{i['identifier']} {i['title'][:80]} [{', '.join(l['name'] for l in i['labels']['nodes'])}]")
        if not d["pageInfo"]["hasNextPage"]:
            break
        cursor = d["pageInfo"]["endCursor"]
    print(f"{n} issues")


def cmd_claim(a) -> None:
    i = issue(a.issue)
    status, who = claim_status(i["comments"])
    if i["state"]["type"] in ("completed", "canceled"):
        sys.exit(f"{a.issue} is {i['state']['name']}; not claimed.")
    if status == "held" and i["state"]["name"] == "In Progress":
        sys.exit(f"{a.issue} is held by {who} and was touched in the last {LAPSE_HOURS} hours; not claimed.")
    update(i["id"], stateId=state_id("In Progress"))
    post(i["id"], f'Claimed — {a.agent} (account {a.by}, thread "{a.thread}")')
    print(f"{a.issue} claimed for {a.by} and set In Progress (was {i['state']['name']}, claim {status})")


def cmd_baton(a) -> None:
    body = text_from(a.file)
    if not BATON.match(body):
        sys.exit("A baton's first word is 'Baton' (docs/handover/TEMPLATE.md); nothing sent.")
    i = issue(a.issue)
    old = [c for c in i["comments"] if BATON.match(c["body"])]
    if not old:
        post(i["id"], body)
        print(f"{a.issue}: first baton posted")
        return
    if not call("mutation($id: String!, $i: CommentUpdateInput!) { commentUpdate(id: $id, input: $i) { success } }",
                id=old[-1]["id"], i={"body": body})["commentUpdate"]["success"]:
        sys.exit("Linear did not edit the baton.")
    print(f"{a.issue}: baton edited in place ({len(old[-1]['body'])} to {len(body)} characters)")


def cmd_comment(a) -> None:
    body = text_from(a.file)
    post(issue(a.issue, 1)["id"], body)
    print(f"{a.issue}: comment posted")


def cmd_state(a) -> None:
    i = issue(a.issue, 1)
    update(i["id"], stateId=state_id(a.state))
    print(f"{a.issue}: {i['state']['name']} to {a.state}")


def cmd_owner(a) -> None:
    i = issue(a.issue, 1)
    keep = [l["id"] for l in i["labels"]["nodes"] if l["name"] not in OWNERS]
    update(i["id"], labelIds=keep + [label_id(a.owner)])
    print(f"{a.issue}: owner is now {a.owner}")


def cmd_new(a) -> None:
    body = text_from(a.file)
    d = call("""query($t: String!, $p: String!) { team(id: $t) { id } projects(filter: {name: {eq: $p}}) { nodes { id
        projectMilestones(first: 50) { nodes { id name } } } } }""", t=TEAM, p=PROJECT)
    project = d["projects"]["nodes"][0]
    fields = {"teamId": d["team"]["id"], "projectId": project["id"], "title": a.title, "description": body,
              "stateId": state_id(a.state), "labelIds": [label_id(n) for n in [a.owner, *a.label]]}
    if a.milestone:
        hits = [m for m in project["projectMilestones"]["nodes"] if m["name"].lower().startswith(a.milestone.lower())]
        if len(hits) != 1:
            sys.exit(f"{len(hits)} milestones start with '{a.milestone}'; nothing made.")
        fields["projectMilestoneId"] = hits[0]["id"]
    made = call("mutation($i: IssueCreateInput!) { issueCreate(input: $i) { success issue { identifier url } } }", i=fields)["issueCreate"]
    if not made["success"]:
        sys.exit("Linear did not make the issue.")
    print(f"{made['issue']['identifier']} {made['issue']['url']}")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)

    def add(name: str, fn, *args: str):
        p = sub.add_parser(name)
        p.set_defaults(fn=fn)
        for x in args:
            p.add_argument(x)
        return p

    add("show", cmd_show, "issue").add_argument("--comments", type=int, default=3)
    add("list", cmd_list, "state").add_argument("--label")
    p = add("claim", cmd_claim, "issue")
    p.add_argument("--by", required=True, choices=("m35", "wgv", "hsm"))
    p.add_argument("--thread", required=True)
    p.add_argument("--agent", default="Code")
    add("baton", cmd_baton, "issue", "file")
    add("comment", cmd_comment, "issue", "file")
    add("state", cmd_state, "issue", "state")
    sub_owner = add("owner", cmd_owner, "issue")
    sub_owner.add_argument("owner", choices=OWNERS)
    p = add("new", cmd_new, "title", "file")
    p.add_argument("--owner", required=True, choices=OWNERS)
    p.add_argument("--label", action="append", default=[])
    p.add_argument("--state", default="Backlog")
    p.add_argument("--milestone")
    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
