. /workspace/env.sh; unset HF_XET_HIGH_PERFORMANCE; cd /workspace; rm -f log/dl_*
d(){ for i in 1 2 3; do hf download $2 --local-dir m/$1 "${@:3}" > log/dl_$1.log 2>&1 && { echo EXIT 0 >> log/dl_$1.log; return; }; sleep 2; done; echo FAIL >> log/dl_$1.log; }
( d drama3 fishaudio/drama-3; d omni Qwen/Qwen2.5-Omni-7B; ) &
( d gemma4 unsloth/gemma-3-12b-it-bnb-4bit; d gemma unsloth/gemma-3-12b-it; ) &
( d dramabox ResembleAI/Dramabox --exclude "*.mp3"; d scenema scenemaai/scenema-audio --exclude "*int8*"; d whisper Systran/faster-whisper-large-v3 ) &
( d laion laion/LAION-Box-Emotional-v0.7 --include "*best1*"; d higgs bosonai/higgs-tts-3-4b; d voxcpm openbmb/VoxCPM2; d qwenvd Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign ) &
( curl -sfL https://github.com/BtbN/FFmpeg-Builds/releases/download/latest/ffmpeg-n7.1-latest-linux64-gpl-7.1.tar.xz -o /tmp/ff.txz; mkdir -p /tmp/ff; tar -xJf /tmp/ff.txz -C /tmp/ff; cp /tmp/ff/*/bin/ff{mpeg,probe} bin/; ls -la bin > log/ff.log ) &
wait; echo done > log/DLDONE
