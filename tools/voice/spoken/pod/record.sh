# bash record.sh: the whole job, from a bare pod to /workspace/out/full.tar
cd /workspace; bash setup2.sh | tail -5
mkdir -p /opt/src; git clone -q --depth 1 https://github.com/tiantiaf0627/voxlect /opt/src/voxlect
uv pip install -q --python fish-speech/.venv/bin/python loralib librosa 2>&1 | tail -2
bash server.sh
for i in $(seq 120); do curl -sf http://127.0.0.1:8080/v1/health && break; sleep 5; done; echo
export LD_LIBRARY_PATH=$(an/bin/python -c "import nvidia.cudnn.lib as a,nvidia.cublas.lib as b;print(list(a.__path__)[0]+':'+list(b.__path__)[0])")
an/bin/python record.py ${1:-125}
