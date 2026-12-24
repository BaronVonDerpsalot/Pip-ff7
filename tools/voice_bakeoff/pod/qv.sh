. /workspace/env.sh; export UV_LOCK_TIMEOUT=1500; cd /opt; 
pkill -f '[e]nvs.sh'; pkill -x uv; sleep 1; rm -rf v/qwen v/vox
go(){ uv venv --python 3.11 v/$1; uv pip install --python v/$1/bin/python torch==2.8.0 torchaudio==2.8.0 soundfile $2 $3 && tar cf - v/$1 | zstd -T4 -1 -q > /workspace/tar/$1.tzst; echo EXIT $1; }
go vox voxcpm > /workspace/log/env_vox.log 2>&1
go qwen qwen-tts > /workspace/log/env_qwen.log 2>&1
tar cf - py src | zstd -T8 -1 -q > /workspace/tar/base.tzst; echo ALLDONE > /workspace/log/ALL
