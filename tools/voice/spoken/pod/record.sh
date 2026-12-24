# bash record.sh <minutes> <share> <cards>: the whole job, from a bare pod to /workspace/out/full.tar
cd /workspace; bash setup2.sh | tail -5
mkdir -p /opt/src; git clone -q --depth 1 https://github.com/tiantiaf0627/voxlect /opt/src/voxlect
uv pip install -q --python fish-speech/.venv/bin/python loralib librosa 2>&1 | tail -2
[ -f try16.tar ] && mkdir -p try16 && tar xf try16.tar -C try16 && fish-speech/.venv/bin/python accent.py 2>&1 | tail -3  # scores for accent.py's voices, before the voice model takes the card
bash server.sh
for i in $(seq 120); do curl -sf http://127.0.0.1:8080/v1/health && break; sleep 5; done; echo
export LD_LIBRARY_PATH=$(an/bin/python -c "import nvidia.cudnn.lib as a,nvidia.cublas.lib as b;print(list(a.__path__)[0]+':'+list(b.__path__)[0])")
for i in $(seq 200); do [ -f refs/picked.json ] && break; sleep 5; done  # the voices, put there by hand; without them everyone is cast again
an/bin/python record.py ${1:-125} ${2:-0} ${3:-1}
