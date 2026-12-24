cd /workspace/fish-speech; nohup .venv/bin/python tools/api_server.py --listen 0.0.0.0:8080 --llama-checkpoint-path checkpoints/drama-3 --device cuda:0 > /workspace/out/server.log 2>&1 &
sleep 1; echo ok
