#!/usr/bin/env python3
"""Turns whole recorded tracks (mp3, wav...) into one-stem tracks the music engine can play and fade between.

    python tools/music/make_plain_tracks.py local_music/tracks marsh=a.mp3 organ=b.mp3 ...

For each `<id>=<file>` it writes local_music/tracks/<id>/main.ogg (loudness-matched to about -16 LUFS so the
districts sit at the same level, Vorbis q5) and a track.json: one stem, one mood ("explore"), looping the whole
file. The tempo is a nominal 60 bpm, so a "beat" is a second: these tracks don't steer anything by the beat.
Needs ffmpeg and ffprobe on the PATH. Output is private (ripped CD tracks): `local_music/` is git-ignored.
"""
import json, os, subprocess, sys

out_root = sys.argv[1]
for arg in sys.argv[2:]:
    name, src = arg.split("=", 1)
    d = os.path.join(out_root, name)
    os.makedirs(d, exist_ok=True)
    ogg = os.path.join(d, "main.ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", src, "-af", "loudnorm=I=-16:TP=-1.5:LRA=11",
                    "-ar", "44100", "-c:a", "libvorbis", "-q:a", "5", ogg], check=True)
    secs = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration",
                                          "-of", "csv=p=0", ogg]).decode().strip())
    json.dump({
        "name": name + " (plain track)", "bpm": 60, "beats_per_bar": 4, "loop_beats": round(secs, 3),
        "first_beat": 0.0, "fade_beats": 2,
        "stems": {"main": "main.ogg"},
        "moods": [{"name": "explore", "mix": {"main": 1.0}}],
        "stingers": {},
    }, open(os.path.join(d, "track.json"), "w"), indent=1)
    print(name, round(secs, 1), "s")
