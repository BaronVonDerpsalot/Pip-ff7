"""Pip voice studio: a little web page on this PC that records straight into ../kept-assets/voice/studio/.

    python tools/voice/studio/studio.py          (or double-click start.bat)

The list of lines is script.json beside this file, and assets/voice/pip_lines.json (his hellos and fart lines, which the
game reads too), plus one "hum along" line for every music track this PC has. Recordings stay outside git: one folder per line, every take
kept and numbered, with studio.json (the takes ticked for the game, notes, his own extra lines) beside them. Nothing is deleted:
a binned take moves to _binned/. Only this computer can reach the page.
"""
import json
import os
import re
import subprocess
import sys
import threading
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[2]
DATA = Path(os.environ.get("PIP_VOICE_DIR", REPO.parent / "kept-assets" / "voice" / "studio"))
PORT = int(os.environ.get("PIP_VOICE_PORT", "8765"))
ID = re.compile(r"^[a-z0-9_-]{1,80}$")
TAKE = re.compile(r"^[a-z0-9_-]{1,80}__\d{2,4}\.wav$")
MAX_BYTES = 64 * 1024 * 1024
LOCK = threading.Lock()
USING = threading.Lock()
# Where each track or pool is heard, in the order the hum-along list shows them.
PLACES = {"marsh": "the marsh", "marsh_own": "the marsh", "sky": "the marsh", "wickwater": "around Wickwater",
          "organ": "the Organ Courtyard", "market": "the Lantern Market", "reeds": "Reed Row", "band": "Bandstand Green",
          "hall": "Committee Hall", "baths": "the Steam Baths", "festival": "the festival", "murk": "the murk fight",
          "exit": "the end card", "credits": "the credits", "divide_duchess": "The Divide, the Duchess's bank",
          "divide_archduke": "The Divide, the Archduke's bank", "race": "the kart race", "vespa": "the kart race",
          "uppbeat_road": "Tidesend's roads and the Strand", "quay_songs": "Bell Tower Quay", "uppbeat_night": "Tad's evening",
          "uppbeat_fight": "road fights"}


def music() -> dict:
    """The tracks this PC can play, in the repo or in the private local_music/: id -> name and [(stem file, gain)].
    A track in stems is heard as the game's first (calmest) mood."""
    found = {}
    for root in (REPO / "assets/music", REPO / "local_music/tracks"):
        for info in sorted(root.glob("*/track.json")):
            tid = info.parent.name
            if tid == "placeholder" or not ID.match("hum_" + tid):
                continue
            try:
                d = json.loads(info.read_text(encoding="utf-8"))
                files = [(info.parent / d["stems"][s], g) for s, g in d["moods"][0]["mix"].items() if g > 0]
                name = str(d.get("name", tid)).split(" (")[0]   # without the notes on where it came from
            except (ValueError, KeyError, IndexError, TypeError, AttributeError):
                continue
            if files and all(f.is_file() for f, _ in files):
                name = name if " " in name else name.replace("-", " ")
                found[tid] = {"name": name[:1].upper() + name[1:], "files": files}
    return found


def hum() -> list:
    """The "hum along" part: one line a track, those with a known place first. Empty when there is no music here."""
    game = json.loads((REPO / "assets/music/screen_music.json").read_text(encoding="utf-8"))
    folder = {tid: path.split("/")[-2] for tid, path in game["tracks"].items()}   # the game's id -> the track's folder
    heard = {}
    for place, where in PLACES.items():
        for tid in game.get("pools", {}).get(place, [place]):
            heard.setdefault(folder.get(tid, tid), []).append(where)
    found = music()
    order = [t for t in heard if t in found] + sorted(t for t in found if t not in heard)
    lines = [{"id": "hum_" + t, "say": found[t]["name"], "takes": 1, "music": t, "gains": [g for _, g in found[t]["files"]],
              "how": "Heard: " + ", ".join(dict.fromkeys(heard[t])) + "." if t in heard else "A minigame or spare tune."}
             for t in order]
    missing = len(set(folder.values()) - set(found))
    why = ("Headphones on. Press Record: the track starts with you. Press Record again when you've had enough. "
           "Hum, la-la or whistle it as Pip. Do as few or as many as you like.")
    if missing:
        why += f" ({missing} of the game's tracks aren't on this PC, so they aren't listed.)"
    return [{"id": "hum", "name": "Hum along", "why": why, "lines": lines}] if lines else []


def state() -> dict:
    path = DATA / "studio.json"
    saved = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
    # Any number of takes per line can be ticked. Older files hold one name per line.
    stars = {k: [v] if isinstance(v, str) else v for k, v in saved.get("stars", {}).items()}
    return {"stars": stars, "notes": saved.get("notes", {}), "custom": saved.get("custom", [])}


def save_state(s: dict) -> None:
    DATA.mkdir(parents=True, exist_ok=True)
    tmp = DATA / "studio.json.tmp"
    tmp.write_text(json.dumps(s, indent=1), encoding="utf-8")
    tmp.replace(DATA / "studio.json")


def script() -> list:
    """Every part to record: setting up, then any marked "top", then the lines the game picks from by itself, then the rest."""
    parts = json.loads((HERE / "script.json").read_text(encoding="utf-8"))["parts"]
    rest = sorted(parts[1:], key=lambda p: not p.get("top", False))
    top = sum(p.get("top", False) for p in rest)
    game = json.loads((REPO / "assets/voice/pip_lines.json").read_text(encoding="utf-8"))["parts"]
    return parts[:1] + rest[:top] + hum() + game + rest[top:]


def use() -> dict:
    """Puts the takes into this PC's copy of the game (local_music/sfx, never in git)."""
    if not USING.acquire(blocking=False):
        return {"error": "it's already doing that, give it a minute"}
    try:
        run = subprocess.run([sys.executable, str(HERE / "use_takes.py"), "--private", str(DATA)], capture_output=True,
                             text=True, encoding="utf-8", errors="replace", env={**os.environ, "PYTHONIOENCODING": "utf-8"})
    finally:
        USING.release()
    lines = (run.stdout if run.returncode == 0 else run.stderr).strip().splitlines()
    last = lines[-1] if lines else "no reason given"
    return {"done": last} if run.returncode == 0 else {"error": last}


def takes() -> dict:
    if not DATA.exists():
        return {}
    out = {}
    for folder in DATA.iterdir():
        if folder.is_dir() and ID.match(folder.name) and folder.name != "_binned":
            names = sorted(p.name for p in folder.glob("*.wav"))
            if names:
                out[folder.name] = names
    return out


def next_number(line: str) -> int:
    """Counts binned takes too, so a number is never reused."""
    used = [int(p.stem.rsplit("__", 1)[1]) for d in (DATA / line, DATA / "_binned") for p in d.glob(line + "__*.wav")]
    return max(used, default=0) + 1


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args) -> None:
        pass

    def send(self, code: int, body: bytes, kind: str = "application/json") -> None:
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def json(self, obj, code: int = 200) -> None:
        self.send(code, json.dumps(obj).encode())

    def local(self) -> bool:
        """Refuses other web pages: the Host must be us, and a write must carry our own header."""
        ok = self.headers.get("Host", "") in (f"localhost:{PORT}", f"127.0.0.1:{PORT}")
        return ok and (self.command == "GET" or self.headers.get("X-Pip-Studio") == "1")

    def do_GET(self) -> None:
        if not self.local():
            return self.json({"error": "not allowed"}, 403)
        url = urlparse(self.path)
        q = {k: v[0] for k, v in parse_qs(url.query).items()}
        if url.path == "/":
            return self.send(200, (HERE / "studio.html").read_bytes(), "text/html; charset=utf-8")
        if url.path == "/api/all":
            return self.json({"parts": script(), "takes": takes(), "folder": str(DATA), **state()})
        if url.path == "/music" and q.get("n", "").isdigit():
            files = music().get(q.get("track", ""), {}).get("files", [])
            if int(q["n"]) < len(files):
                return self.send(200, files[int(q["n"])][0].read_bytes(), "audio/ogg")
        if url.path == "/take" and ID.match(q.get("line", "")) and TAKE.match(q.get("file", "")):
            path = DATA / q["line"] / q["file"]
            if path.is_file():
                return self.send(200, path.read_bytes(), "audio/wav")
        self.json({"error": "not found"}, 404)

    def do_POST(self) -> None:
        if not self.local():
            return self.json({"error": "not allowed"}, 403)
        url = urlparse(self.path)
        q = {k: v[0] for k, v in parse_qs(url.query).items()}
        size = int(self.headers.get("Content-Length", 0))
        if size > MAX_BYTES:
            return self.json({"error": "too big"}, 413)
        body = self.rfile.read(size)
        if url.path == "/api/use":
            return self.json(use())
        line, name = q.get("line", ""), q.get("file", "")
        if url.path != "/api/custom" and (not ID.match(line) or line == "_binned"):
            return self.json({"error": "bad line"}, 400)
        with LOCK:
            if url.path == "/api/take":
                if body[:4] != b"RIFF":
                    return self.json({"error": "not a wav"}, 400)
                (DATA / line).mkdir(parents=True, exist_ok=True)
                name = f"{line}__{next_number(line):02d}.wav"
                with open(DATA / line / name, "xb") as f:
                    f.write(body)
                return self.json({"file": name})
            s = state()
            if url.path == "/api/bin" and TAKE.match(name) and (DATA / line / name).is_file():
                (DATA / "_binned").mkdir(exist_ok=True)
                (DATA / line / name).replace(DATA / "_binned" / name)
                s["stars"][line] = [n for n in s["stars"].get(line, []) if n != name]
            elif url.path == "/api/star" and TAKE.match(name):
                s["stars"][line] = sorted(set(s["stars"].get(line, [])) ^ {name})
            elif url.path == "/api/note":
                s["notes"][line] = body.decode("utf-8", "replace")[:500]
            elif url.path == "/api/custom":
                say = body.decode("utf-8", "replace").strip()[:200]
                if not say:
                    return self.json({"error": "empty"}, 400)
                slug = re.sub(r"[^a-z0-9]+", "-", say.lower()).strip("-")[:40] or "line"
                new = f"own_{slug}_{len(s['custom']) + 1}"
                s["custom"].append({"id": new, "say": say, "how": "Your own line.", "takes": 1})
            else:
                return self.json({"error": "not found"}, 404)
            save_state(s)
        self.json({"ok": True})


def main() -> None:
    address = f"http://localhost:{PORT}/"
    ThreadingHTTPServer.allow_reuse_address = os.name != "nt"  # on Windows it would let a second studio share the port
    try:
        server = ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
    except OSError:
        print(f"Already running? Opening {address}")
        webbrowser.open(address)
        return
    print(f"Pip voice studio: {address}\nRecordings go to {DATA}\nClose this window to stop.")
    if "--no-browser" not in sys.argv:
        webbrowser.open(address)
    server.serve_forever()


if __name__ == "__main__":
    main()
