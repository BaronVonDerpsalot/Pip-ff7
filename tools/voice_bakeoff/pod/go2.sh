F="--tts_engine.engine.disable_cuda_graph true --tts_engine.engine.enable_torch_compile false"
bash /workspace/hs.sh higgs 8002 "--mem-fraction-static 0.25 $F" >/dev/null; cd /workspace/pod
setsid nohup /opt/v/higgs/bin/python g_higgs.py 2 > /workspace/glog/higgs_lines.log 2>&1 &
setsid nohup /opt/v/higgs/bin/python g_d3.py 8003 drama3int4 2 > /workspace/glog/int4_lines.log 2>&1 &
sleep 1
