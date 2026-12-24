pkill -f "[-]-port 800[34]"; pkill -f "[g]_d3.py"; sleep 1; pkill -9 -f "[m]ultiprocessing.spawn"; sleep 3
F="--tts_engine.engine.disable_cuda_graph true --tts_engine.engine.enable_torch_compile false --tts_engine.factory.max_new_tokens 1400"
bash /workspace/hs.sh drama3int4 8003 "--tts_engine.gpu_memory_fraction 0.28 --vocoder.gpu_memory_fraction 0.12 $F" >/dev/null
bash /workspace/hs.sh drama3 8004 "--tts_engine.gpu_memory_fraction 0.44 --vocoder.gpu_memory_fraction 0.12 $F" >/dev/null
cd /workspace/pod
setsid nohup /opt/v/higgs/bin/python g_d3.py 8003 drama3int4 2 > /workspace/glog/int4_lines.log 2>&1 &
setsid nohup /opt/v/higgs/bin/python g_d3.py 8004 drama3acc 2 > /workspace/glog/acc3_lines.log 2>&1 &
sleep 1
