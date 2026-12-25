"""python3 tools/status/test_board.py: checks how a card's claim is read. Touches nothing outside this file."""
import datetime as dt

from board import BATON, claim_status


def at(hours_ago: float, body: str) -> dict:
    t = (dt.datetime.now(dt.timezone.utc) - dt.timedelta(hours=hours_ago)).isoformat()
    return {"createdAt": t, "updatedAt": t, "body": body}


CLAIM = 'Claimed — Code (account hsm, thread "Fix the lamps")'
CASES = [
    ("no comments", [], ("free", "")),
    ("chat only", [at(1, "Looks good")], ("free", "")),
    ("fresh claim", [at(1, CLAIM)], ("held", "hsm")),
    ("old claim, fresh baton", [at(30, CLAIM), at(2, "Baton — Code")], ("held", "hsm")),
    ("quiet for a day", [at(30, CLAIM), at(24, "Baton — Code")], ("lapsed", "hsm")),
    ("released", [at(3, CLAIM), at(1, "Released 25 Dec, 03:00 UTC: free for any account")], ("released", "hsm")),
    ("claimed again after release", [at(9, CLAIM), at(8, "Released"), at(1, CLAIM.replace("hsm", "m35"))], ("held", "m35")),
    ("the word released in passing", [at(1, CLAIM), at(1, "The new build is released to the PC")], ("held", "hsm")),
]

bad = 0
for name, comments, want in CASES:
    got = claim_status(comments)
    ok = got == want
    bad += not ok
    print(f"{'PASS' if ok else 'FAIL'} {name}: {got}")
for body, want in (("**Baton:** done", True), ("Baton — Code", True), ("The baton is above", False)):
    ok = bool(BATON.match(body)) == want
    bad += not ok
    print(f"{'PASS' if ok else 'FAIL'} baton {body!r}")
raise SystemExit(1 if bad else 0)
