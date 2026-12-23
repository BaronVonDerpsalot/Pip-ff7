cd /workspace; for i in $(seq 100); do curl -sf http://127.0.0.1:8080/v1/health && break; sleep 5; done; echo
export LD_LIBRARY_PATH=$(an/bin/python -c "import nvidia.cudnn.lib as a,nvidia.cublas.lib as b;print(list(a.__path__)[0]+':'+list(b.__path__)[0])")
an/bin/python theatre.py
