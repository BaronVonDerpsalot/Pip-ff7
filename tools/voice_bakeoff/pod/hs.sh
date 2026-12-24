N=/opt/v/higgs/lib/python3.12/site-packages/nvidia/cu13/bin/nvcc; export DG_JIT_NVCC_COMPILER=$N CUDA_HOME=$(dirname $(dirname $N)) PATH=$(dirname $N):/opt/v/higgs/bin:$PATH; echo $N; test -x /opt/v/higgs/bin/ninja || python3 -m uv pip install -q --python /opt/v/higgs/bin/python ninja; which ninja
mkdir -p /opt/cl; for r in $(find /opt/v/higgs/lib/python3.12/site-packages/nvidia -name 'libcudart.so.13*' | head -1); do ln -sf $r /opt/cl/libcudart.so; done; export LIBRARY_PATH=/opt/cl:$LIBRARY_PATH; ls -la /opt/cl
echo 'int main(){return 0;}' > /tmp/t.cu; $N -c /tmp/t.cu -o /tmp/t.o && echo COMPILES
which g++
cat > /workspace/nvenv.sh <<X
export DG_JIT_NVCC_COMPILER=$N CUDA_HOME=$CUDA_HOME PATH=$(dirname $N):/opt/v/higgs/bin:\$PATH
X
cd /opt/src/sglang-omni; setsid nohup /opt/v/higgs/bin/sgl-omni serve --model-path /workspace/m/$1 --allowed-local-media-path /workspace/refs $3 --port $2 > /workspace/glog/srv_$2.log 2>&1 &
sleep 1
