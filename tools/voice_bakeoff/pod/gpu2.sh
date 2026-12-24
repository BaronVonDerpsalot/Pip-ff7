# phase 2 (after refs are chosen): the cloning models perform every line
cd /workspace/pod; pkill -f '[p]ort=8001|[-]m server'; sleep 2
/opt/v/fish/bin/python g_fish.py lines 3 > ../glog/fish_lines.log 2>&1 &
F=$!
/opt/v/vox/bin/python g_vox.py lines:3 > ../glog/vox_lines.log 2>&1 &
wait $F; pkill -f '[a]pi_server.py'; sleep 4; echo FISHDONE $SECONDS
(cd /opt/src/sglang-omni; nohup /opt/v/higgs/bin/sgl-omni serve --model-path /workspace/m/higgs --allowed-local-media-path /workspace/refs --mem-fraction-static 0.25 --port 8002 > /workspace/glog/higgs_srv.log 2>&1 &)
/opt/v/higgs/bin/python g_higgs.py 3 > ../glog/higgs_lines.log 2>&1 &
/opt/v/box/bin/python g_box.py dramabox lines:3 > ../glog/dramabox.log 2>&1
/opt/v/box/bin/python g_box.py laion lines:3 > ../glog/laion.log 2>&1
wait; pkill -f '[h]iggs/bin/sgl-omni'; sleep 4; echo HIGGSDONE $SECONDS
(cd /opt/src/sglang-omni; nohup /opt/v/higgs/bin/sgl-omni serve --model-path /workspace/m/drama3int4 --allowed-local-media-path /workspace/refs --port 8003 > /workspace/glog/int4_srv.log 2>&1 &)
/opt/v/higgs/bin/python g_int4.py 3 > ../glog/int4_lines.log 2>&1
echo PHASE2 $SECONDS
