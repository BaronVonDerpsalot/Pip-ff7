# Recipe: splitting a track into stems (Demucs)

Turns a flat track (e.g. one made with Gemini) into separate stems for the layered music engine (`docs/recipes/music.md`). First run: 2026-12-12, on a 172 s stereo mp3. Not wired into the engine yet.

## Install (cloud or PC, CPU is fine)
1. `python3 -m venv venv && venv/bin/pip install demucs soundfile`. About 1 min. It pulled torch from PyPI (a CUDA build, large but it runs on CPU); `download.pytorch.org` is not needed.
2. The model weights download on first run from `dl.fbaipublicfiles.com`. In a cloud thread that host must be allowed in the environment's network settings, or the run can't start. Nothing else is needed (`huggingface.co` is tried and refused; ignore it).
3. `ffmpeg` must be on the PATH to read mp3.

## Run
- 4 stems (drums, bass, vocals, other): `demucs -n htdemucs -d cpu -o out track.mp3`
- 6 stems (adds guitar, piano): `demucs -n htdemucs_6s -d cpu -o out track.mp3`
- Output is 44.1 kHz stereo 16-bit wav in `out/<model>/<track>/<stem>.wav`, about 30 MB each for 3 minutes.
- Time on 4 CPUs: about 60 s (4-stem) and 45 s (6-stem) for a 172 s track, plus a one-off 80 MB weight download.
- Compress for sharing: `ffmpeg -i x.wav -c:a libvorbis -q:a 6 x.ogg` (4 stems about 13 MB, 6 stems about 19 MB).

## Checking without ears
Decode the original with ffmpeg and compare with numpy: per-stem RMS and peak, share of half-second windows below -50 dB (a stem that is silent most of the time means the split found little of it), and the sum of stems against the original. First run: 4-stem sum matched the original at 25 dB SNR, 6-stem at 19 dB (stems are not an exact decomposition). Numbers can't say whether a stem sounds clean: someone has to listen for bleed (e.g. hi-hat in "other", melody leaking into "vocals").

## Gotchas
- The 6-stem `guitar` and `piano` stems are the weaker ones in Demucs's own docs; expect bleed.
- Not verified by ear: on a track with little singing, the "vocals" stem may just hold lead synth or choir-like sounds.
- Stems are separated from one mix, so they won't be cut to a loop: the engine needs them cut to whole bars with `make_loops.py` and a `track.json` (music recipe, "Adding a Filmstro track"). For instrument stems, `tools/music/cut_stems.py` cuts them and writes `track.json` (`music.md`).

## Better quality and tone (2026-12-12)
- Best split: `demucs -n htdemucs_ft -d cpu --shifts 2 --overlap 0.5 -o out track.mp3`. It runs four models, so about 10 min on 4 CPUs for a 172 s track (the plain `htdemucs` takes about 1 min). Run it in the background.
- Tone fix per stem with ffmpeg: `equalizer` (cut about 250-300 Hz), `highshelf` (about +3 to +4 dB at 4-5 kHz) and `aexciter`. `aexciter` only accepts `freq` between 2000 and 12000, so the bass gets a low shelf only. Add `alimiter`, then `volume=-5dB` per stem: boosted stems sum to a peak above 1.7 and clip otherwise.
- Compare two versions at the same loudness (match RMS), or the louder one always sounds better.
- A source with almost nothing above 6 kHz can't be fixed by EQ; only AI bandwidth extension adds highs.

## Idea, not tried: making a track run longer
Reminder for next time we do audio (2026-12-12). None of this has been tested here.
- Loop in the music engine (best fit): stems already loop sample-locked; cut them on a bar line, and vary the layers (drums in and out, stems of different loop lengths) so the repeat is hard to notice.
- Cut and repeat sections: repeat the main groove bars of the stems in an editor or script.
- Ask Gemini for a longer or extended track: new music, not a stretch of this one.
- Time-stretching changes the feel; not a way to add length.
