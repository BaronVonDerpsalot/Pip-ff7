# phase 1: unpack, start Drama 3 and Scenema, design voices with four models, run the no-reference line sets
. /workspace/env.sh; cd /workspace; mkdir -p glog refs out; nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv
(apt-get update -qq; apt-get install -y -qq ffmpeg zstd portaudio19-dev libsox-dev libsndfile1) >/dev/null 2>&1; mkdir -p /opt
for t in base fish vox qwen scen; do (zstd -dcq tar/$t.tzst | tar xf - -C /opt) & done; wait; echo unpacked $SECONDS
(for t in judge box higgs; do zstd -dcq tar/$t.tzst | tar xf - -C /opt; done; echo done > /tmp/rest) &
(cd /opt/src/fish-speech; mkdir -p checkpoints; nohup /opt/v/fish/bin/python tools/api_server.py --listen 0.0.0.0:8080 --llama-checkpoint-path /workspace/m/drama3 --device cuda:0 > /workspace/glog/fish_srv.log 2>&1 &)
(cd /opt/src/scenema; PYTHONPATH=/opt/src/scenema/src AUDIO_CKPT=/workspace/m/scenema/scenema-audio-transformer.safetensors VAE_ENCODER_CKPT=/workspace/m/scenema/scenema-audio-vae-encoder.safetensors PIPELINE_CKPT=/workspace/m/scenema/scenema-audio-pipeline.safetensors GEMMA_ROOT=/workspace/m/gemma MELBAND_MODEL_PATH=/workspace/m/MelBandRoformer_fp16.safetensors MELBAND_NODE_PATH=/opt/src/melband SEEDVC_PATH=/opt/src/seed-vc MODEL_DIR=/workspace/m GEMMA_QUANTIZE=nf4 PORT=8001 nohup /opt/v/scen/bin/python -m server > /workspace/glog/scen_srv.log 2>&1 &)
cd pod
/opt/v/fish/bin/python g_fish.py design 4 > ../glog/fish_design.log 2>&1 &
/opt/v/vox/bin/python g_vox.py design:4 > ../glog/vox_design.log 2>&1 &
/opt/v/qwen/bin/python g_qwen.py design:4 lines:3 > ../glog/qwen.log 2>&1 &
/opt/v/scen/bin/python g_scen.py design:3 lines:3 > ../glog/scen.log 2>&1 &
wait; echo PHASE1 $SECONDS
