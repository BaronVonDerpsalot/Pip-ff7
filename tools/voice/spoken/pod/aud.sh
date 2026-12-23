cd /workspace
for i in $(seq 90); do curl -sf http://127.0.0.1:8080/v1/health && break; sleep 5; done; echo
nvidia-smi --query-gpu=memory.used,memory.total --format=csv
fish-speech/.venv/bin/python -c "import requests,ormsgpack"
N=1 timeout 3000 fish-speech/.venv/bin/python gen.py aud.json out/aud
export LD_LIBRARY_PATH=$(an/bin/python -c "import nvidia.cudnn.lib as a,nvidia.cublas.lib as b;print(list(a.__path__)[0]+':'+list(b.__path__)[0])")
an/bin/python chk.py aud.json out/aud
