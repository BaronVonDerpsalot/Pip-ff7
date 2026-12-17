#!/usr/bin/env bash
# Runs on the pod (image pytorch/pytorch 2.8 cu128). Args: <raw-base-url> (where bench.py, gt.json and img/ live)
BASE="$1"
cd /root && mkdir -p b/img out && cd b
# failsafe: stop this pod after 50 minutes whatever happens
( sleep 3000; curl -s -X POST -H "Authorization: Bearer $RUNPOD_API_KEY" -H "Content-Type: application/json" \
   "https://api.runpod.io/v2/pods/$RUNPOD_POD_ID/action" -d '{"action":"stop"}' >> /root/out/failsafe.log 2>&1 ) &
( cd /root/out && python3 -m http.server 8000 >/dev/null 2>&1 ) &
for f in bench.py gt.json img/market_square.webp img/old_willow.webp img/toads_gate.webp; do curl -sfL "$BASE/$f" -o "$f" || echo "FETCH FAIL $f" >> /root/out/log.txt; done
pip install -q "transformers>=5.5" accelerate pillow numpy scipy opencv-python-headless >> /root/out/log.txt 2>&1
nvidia-smi --query-gpu=name,memory.total --format=csv >> /root/out/log.txt 2>&1
python3 -c "import torch;print(torch.__version__, torch.cuda.is_available())" >> /root/out/log.txt 2>&1
python3 bench.py img gt.json /root/out sam3,sam3_tiled,gdino_sam2,owl_sam2,sam2_amg >> /root/out/log.txt 2>&1
echo "BENCH EXIT $?" >> /root/out/log.txt
touch /root/out/FINISHED
sleep 900   # leave the outputs up for fetching
curl -s -X POST -H "Authorization: Bearer $RUNPOD_API_KEY" -H "Content-Type: application/json" "https://api.runpod.io/v2/pods/$RUNPOD_POD_ID/action" -d '{"action":"stop"}' >> /root/out/failsafe.log 2>&1
