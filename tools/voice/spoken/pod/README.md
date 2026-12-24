# Making spoken lines on a rented card

Scripts used from the cloud for THE-326. Model: Fish Audio Drama 3 (needs a 48 GB card, such as an L40S).

1. `pod.py "<gpu id>"` creates the pod, which deletes itself after 4 hours. Delete it by hand sooner.
2. `j.py put|get|run|log` talks to it. `run setup2.sh`, then `server.sh`: about 7 minutes, all downloads.
3. `refs.sh` measures and transcribes the reference voices (result kept here: `refs.json`).
4. `aud.py` writes the audition jobs (character, reference voice, directed line, seed). `aud.sh` records them with
   `gen.py` and checks each clip against its script with `chk.py`.

`../lines.py` writes every spoken line in the game, with the file name the game looks for (`scripts/spoken.gd`).
Voices: only `vctk` and `alba-mackenna` (CC BY 4.0, credit them), `voice-donations` and `voice-zero` (CC0). Never
`expresso` or `ears`, which are non-commercial. Credits must say "Built with Fish Audio".

Round two (`all2.sh`, after `kill.sh`): `cast2.py` describes each voice and `theatre.py` invents it, performs each line
between a run-up and a tail, cuts both off and scores the takes. `page2.py` builds the page to listen to. Wait until
`/workspace/jobs` exists on a new pod before `j.py run`, or the first job is lost.
Whisper on the GPU needs about 5 GB beside the voice model, which a 48 GB card doesn't have to spare: run it on the processor.

The full set (`record.sh <minutes> <share> <of>`): put `../jobs.py`'s `jobs.json` in `/workspace`, and the chosen voices with
`picked.json` in `/workspace/refs`. `record.py` performs the script in runs, a run of everyone first, checks each line and
retries the bad ones. Several cards can share it: `90 0 2` on one, `90 1 2` on the other. Clips land in
`/workspace/out/full/`, so copy them off as they arrive: a card that hits its kill switch takes the rest with it.
