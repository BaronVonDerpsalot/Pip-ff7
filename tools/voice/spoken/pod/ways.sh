cd /workspace; rm -rf out/full.json; ls voices | head; export LD_LIBRARY_PATH=$(an/bin/python -c "import nvidia.cudnn.lib as a,nvidia.cublas.lib as b;print(list(a.__path__)[0]+':'+list(b.__path__)[0])")
an/bin/python ways.py
