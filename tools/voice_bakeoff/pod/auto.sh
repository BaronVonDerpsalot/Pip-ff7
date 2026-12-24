# runs the rest of the night by itself: judge designs, pick references, every cloning model, judge, best takes
. /workspace/env.sh; cd /workspace/pod; G=/workspace/glog; J=/opt/v/judge/bin/python
n(){ ls /workspace/out/$1 2>/dev/null | wc -l; }
until [ $(n design/drama3) -ge 17 ] && [ $(n design/voxcpm2) -ge 24 ] && [ $(n design/scenema) -ge 8 ]; do sleep 1; done; pkill -f '[g]_fish.py'; pkill -f '[g]_vox.py'; pkill -f '[a]pi_server.py'; while [ $(nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits) -gt 60000 ]; do sleep 1; done; echo DESIGNED $(date)
$J judge.py design > $G/judge_design.log 2>&1; $J pick.py > $G/pick.log 2>&1; [ -s /workspace/refs/picked.json ] || exit 1; echo PICKED $(date)
(cd /opt/src/fish-speech; nohup /opt/v/fish/bin/python tools/api_server.py --listen 0.0.0.0:8080 --llama-checkpoint-path /workspace/m/drama3 --device cuda:0 > $G/fish_srv.log 2>&1 &)
( /opt/v/vox/bin/python g_vox.py lines:2 > $G/vox_lines.log 2>&1; echo VOX $(date)
  /opt/v/box/bin/python g_box.py dramabox lines:2 > $G/dramabox.log 2>&1; echo BOX $(date)
  /opt/v/box/bin/python g_box.py laion lines:2 > $G/laion.log 2>&1; echo LAION $(date) ) &
B=$!
( until [ $(n lines/qwen3) -ge 39 ]; do sleep 2; done; pkill -f "[g]_qwen.py"; echo QWEN $(date) ) &
/opt/v/fish/bin/python g_fish.py lines 2 > $G/fish_lines.log 2>&1; pkill -f '[a]pi_server.py'; sleep 4; echo FISH $(date)
(cd /opt/src/sglang-omni; nohup /opt/v/higgs/bin/sgl-omni serve --model-path /workspace/m/higgs --allowed-local-media-path /workspace/refs --mem-fraction-static 0.25 --port 8002 > $G/higgs_srv.log 2>&1 &)
/opt/v/higgs/bin/python g_higgs.py 2 > $G/higgs_lines.log 2>&1; pkill -f '[h]iggs/bin/sgl-omni'; sleep 5; echo HIGGS $(date)
wait $B; until [ $(n lines/scenema) -ge 39 ]; do sleep 2; done; pkill -f '[g]_scen.py'; pkill -f '[-]m server'; sleep 3; echo SCEN $(date)
(cd /opt/src/sglang-omni; nohup /opt/v/higgs/bin/sgl-omni serve --model-path /workspace/m/drama3int4 --allowed-local-media-path /workspace/refs --port 8003 --tts_engine.gpu_memory_fraction 0.45 --vocoder.gpu_memory_fraction 0.08 > $G/int4_srv.log 2>&1 &)
$J judge.py lines > $G/judge_lines.log 2>&1 &
/opt/v/higgs/bin/python g_int4.py 2 > $G/int4_lines.log 2>&1; pkill -f '[h]iggs/bin/sgl-omni'; echo INT4 $(date)
wait; $J judge.py lines > $G/judge_lines2.log 2>&1; $J best.py > /workspace/best.txt 2>&1; echo ALLDONE $(date)
