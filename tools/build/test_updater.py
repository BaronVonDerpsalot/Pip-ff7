#!/usr/bin/env python3
"""Does Christine's updater hold up? Plays a kept gift build against a pretend release page on this machine: good and
broken updates, crashes, no internet, bad downloads. Nothing is published. How-to: docs/recipes/updates.md.

    python3 tools/build/test_updater.py ../builds/gift-base/<base>.exe [--runner <Linux release template>]

About a minute on Linux (Godot's release template with the build's pack). On Windows it runs the .exe itself, one case
at a time, about six minutes; a game window may show for a moment. GitHub does that: .github/workflows/updater.yml.
"""
import argparse
import concurrent.futures
import hashlib
import http.server
import json
import os
import pathlib
import shutil
import signal
import subprocess
import tempfile
import threading
import time

from check_build import RUNNER, WINDOWS
from update import find_godot

PACK = """extends SceneTree
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var p := PCKPacker.new()
	p.pck_start(a[0])
	for i in range(1, a.size(), 2):
		p.add_file(a[i], a[i + 1])
	p.flush()
	quit()
"""
SAVE = b"her save"


class Page(http.server.BaseHTTPRequestHandler):
    """/<case>/<file> comes from Page.files. A file given as (bytes, length) claims that length and stops short."""
    files, asked = {}, []

    def do_GET(self):
        Page.asked.append(self.path)
        body = Page.files.get(self.path)
        if body is None:
            return self.send_error(404)
        body, length = body if isinstance(body, tuple) else (body, len(body))
        self.send_response(200)
        self.send_header("Content-Length", str(length))
        self.end_headers()
        self.wfile.write(body)
        self.close_connection = True

    def log_message(self, *_):
        pass


class Case:
    def __init__(self, name):
        self.name, self.dir = name, WORK / name
        self.home = self.dir / "home"
        root = self.home / ("Godot" if WINDOWS else "godot") / "app_userdata" / "Pip FF7"
        self.updates, self.user = root / "updates", root
        (root / "saves").mkdir(parents=True)
        (root / "saves" / "slot_test.txt").write_bytes(SAVE)
        self.starts, self.faults = 0, []

    def offer(self, version, pack, **changes):
        body = pack.read_bytes()
        Page.files[f"/{self.name}/update-{version}.pck"] = changes.pop("body", body)
        info = {"base": BASE, "version": version, "url": f"update-{version}.pck", "size": len(body),
                "sha256": hashlib.sha256(body).hexdigest()}
        Page.files[f"/{self.name}/update.json"] = json.dumps(info | changes).encode()

    def start(self, seconds=11, crash=None, url=None):
        """One start of the game, closed after `seconds`, or killed as soon as crash(state) is true. Returns its log
        (a release build only writes it out when it closes, so a killed one has none)."""
        self.starts += 1
        log = self.dir / f"start{self.starts}.txt"
        cmd = [str(GAME), "--headless", "--max-fps", "60", "--log-file", str(log)]
        cmd += ["--quit-after", str(seconds * 60), "--"]
        cmd.append("--update-url=" + (url or f"http://127.0.0.1:{PORT}/{self.name}/update.json"))
        env = dict(os.environ, HOME=str(self.home), XDG_DATA_HOME=str(self.home),
                   APPDATA=str(self.home))
        proc = subprocess.Popen(cmd, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                                start_new_session=not WINDOWS)
        end = time.time() + 90
        while proc.poll() is None and time.time() < end and not (crash and crash(self.state())):
            time.sleep(0.05)
        self.check(proc.poll() is not None or crash is not None, "never closed")
        if WINDOWS:
            # By name, for the game it restarted itself as. A kept build's name is its own, never the played game's.
            subprocess.run(["taskkill", "/F", "/IM", GAME.name], capture_output=True)
        else:
            try:
                os.killpg(proc.pid, signal.SIGKILL)  # the game it restarted itself as is in the group too
            except ProcessLookupError:
                pass
        proc.wait()
        return log.read_text(errors="replace") if log.exists() else ""

    def check(self, ok, what):
        if not ok:
            self.faults.append(what)

    def state(self):
        f = self.updates / "state.cfg"
        return f.read_text() if f.exists() else ""

    def has(self, version):
        return (self.updates / f"update-{version}.pck").exists()


READY = "is ready for the next start"
RUNS = "Updater: running update "
KEPT = "Updater: kept update "


def normal(c):
    c.offer(1, GOOD)
    c.check(READY in c.start(), "didn't download it")
    log = c.start()
    c.check(RUNS + "1" in log and KEPT + "1" in log, "didn't run and keep it")
    c.check((c.user / "saves_before_1" / "slot_test.txt").exists(), "didn't copy the saves aside")
    c.check(RUNS + "1" in c.start(), "lost it on the third start")
    c.offer(2, GOOD)
    c.check(READY in c.start(), "didn't download the second one")
    c.check(KEPT + "2" in c.start(), "didn't keep the second one")


def broken(c):
    c.offer(1, GOOD)
    c.start()
    c.start()
    c.offer(2, BROKEN)
    c.check(READY in c.start(), "didn't download the broken one")
    log = c.start()
    c.check(RUNS + "2" in log and "broke the start" in log, "didn't notice it is broken")
    log = c.start()
    c.check(RUNS + "1" in log and RUNS + "2" not in log, "didn't go back to the last good one")
    c.check(READY not in log and "2" in c.state().split("bad=")[-1].split("]")[0], "would fetch the broken one again")


def crashes(c):
    c.offer(1, GOOD)
    c.start()
    for n in (1, 2):
        c.start(crash=lambda state: f"tries={n}" in state)
        c.check(f"tries={n}" in c.state(), f"didn't count try {n}")
    log = c.start()
    c.check("Godot Engine" in log and RUNS not in log, "still tries it after two crashes")


def closed_early(c):
    c.offer(1, GOOD)
    c.start()
    for _ in range(3):
        c.check(RUNS + "1" in c.start(1), "gave up on it because the game was closed early")
    c.check(KEPT + "1" in c.start(), "didn't keep it afterwards")


def ignored(c, **changes):
    """The game starts as it was, and nothing is left lying about."""
    if changes:
        c.offer(1, GOOD, **changes)
    for _ in range(2):
        log = c.start(url=changes.get("at"))
        c.check("Godot Engine" in log and RUNS not in log and READY not in log, "took it")
        c.check("SCRIPT ERROR" not in log, "script error")
    c.check(not c.has(1) and not list(c.updates.glob("*.part")), "left files behind")


def junk(c):
    Page.files[f"/{c.name}/update.json"] = b"<html>not json"
    ignored(c)


def offline(c):
    c.offer(1, GOOD)
    for _ in range(2):
        log = c.start(url="http://127.0.0.1:9/update.json")
        c.check("Godot Engine" in log and "SCRIPT ERROR" not in log and RUNS not in log, "didn't just start")


CASES = {
    "good update, then a newer one": normal,
    "broken update": broken,
    "crashes twice with it": crashes,
    "closed early": closed_early,
    "nothing published": ignored,
    "junk instead of the manifest": junk,
    "wrong checksum": lambda c: ignored(c, sha256="0" * 64),
    "half a download": lambda c: ignored(c, body=(GOOD.read_bytes()[:100], GOOD.stat().st_size)),
    "for another build": lambda c: ignored(c, base="20200101-000000"),
    "no internet": offline,
}


def make_pack(name, files):
    script = WORK / "pack.gd"
    script.write_text(PACK)
    args = []
    for inside, text in files.items():
        src = WORK / f"{name}_{len(args)}.txt"
        src.write_text(text)
        args += [inside, str(src)]
    out = WORK / f"{name}.pck"
    subprocess.run([find_godot(None), "--headless", "--path", str(WORK), "-s", str(script), "--", str(out)] + args,
                   check=True, capture_output=True)
    return out


def play(item):
    name, run = item
    c = Case(name.replace(" ", "_").replace(",", ""))
    t0 = time.time()
    run(c)
    c.check((c.user / "saves" / "slot_test.txt").read_bytes() == SAVE, "touched a save")
    print(f"{'FAIL' if c.faults else 'PASS'}  {name}: {time.time() - t0:.0f} s"
          + (f"; {'; '.join(c.faults)}; logs in {c.dir}" if c.faults else ""), flush=True)
    return not c.faults


ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
ap.add_argument("exe", type=pathlib.Path, help="a kept gift build, named <its base>.exe")
ap.add_argument("--runner", default=RUNNER)
ap.add_argument("--only", default="")
ARGS = ap.parse_args()
WORK = pathlib.Path(tempfile.mkdtemp(prefix="pipupdater-"))
BASE = ARGS.exe.stem
GAME = ARGS.exe.resolve()
if not WINDOWS:
    GAME = WORK / "pip"
    shutil.copy(ARGS.runner, GAME)
    GAME.chmod(0o755)
    (WORK / "pip.pck").symlink_to(ARGS.exe.resolve())
(WORK / "project.godot").write_text("config_version=5\n")
GOOD = make_pack("good", {"res://update_test.txt": "new"})
# The title's script replaced by one that doesn't parse.
BROKEN = make_pack("broken", {"res://scripts/title_screen.gd.remap": '[remap]\n\npath="res://scripts/title_broken.gd"\n',
                              "res://scripts/title_broken.gd": "extends Control\n\nfunc _ready() -> void:\n\tthis is broken(\n"})
server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Page)
PORT = server.server_port
threading.Thread(target=server.serve_forever, daemon=True).start()
todo = [(n, f) for n, f in CASES.items() if ARGS.only in n]
with concurrent.futures.ThreadPoolExecutor(1 if WINDOWS else 5) as pool:
    fine = all(list(pool.map(play, todo)))
if fine:
    shutil.rmtree(WORK, ignore_errors=True)
print("UPDATER TEST " + ("PASS" if fine else "FAIL"))
raise SystemExit(0 if fine else 1)
