cd /workspace
nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv
(apt-get update -qq; apt-get install -y -qq ffmpeg libsox-dev portaudio19-dev >/dev/null) 2>&1 | tail -2
pip install -q uv 2>/dev/null
git clone -q --depth 1 https://github.com/fishaudio/fish-speech.git
(cd fish-speech && uv sync -q --python 3.12 --extra cu128 2>&1 | tail -5) &
(uv venv -q --python 3.11 an && uv pip install -q --python an/bin/python faster-whisper praat-parselmouth soundfile librosa huggingface_hub hf_transfer msgpack ormsgpack requests "numpy<2.3" nvidia-cudnn-cu12 nvidia-cublas-cu12
an/bin/python - <<'P'
from huggingface_hub import snapshot_download as s
s('fishaudio/drama-3',local_dir='/workspace/fish-speech/checkpoints/drama-3')
P
echo MODEL DONE) &
wait
an/bin/python - <<'P'
# the voice folders with a free licence only: never expresso or ears (non-commercial)
from huggingface_hub import snapshot_download as s
s('kyutai/tts-voices',local_dir='/workspace/voices',allow_patterns=['README.md','voice-donations/*.wav','vctk/*.wav','voice-zero/*.wav','alba-mackenna/*.wav'],max_workers=16)
P
for d in voices/*/; do echo $d $(ls $d | wc -l); done
ls -la fish-speech/checkpoints/drama-3 | head -40; head -60 fish-speech/checkpoints/drama-3/LICENSE*; df -h /workspace | tail -1
