F="--tts_engine.engine.disable_cuda_graph true --tts_engine.engine.enable_torch_compile false"
bash /workspace/hs.sh drama3int4 8003 "--tts_engine.gpu_memory_fraction 0.40 --vocoder.gpu_memory_fraction 0.06 $F" >/dev/null
