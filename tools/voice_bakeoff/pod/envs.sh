. /workspace/env.sh; export UV_LOCK_TIMEOUT=1500 UV_CONCURRENT_DOWNLOADS=6; cd /opt
fish(){ (test -d src/fish-speech || git clone -q --depth 1 https://github.com/fishaudio/fish-speech.git src/fish-speech); cd src/fish-speech; UV_PROJECT_ENVIRONMENT=/opt/v/fish uv sync --python 3.12 --extra cu128; }
box(){ (test -d src/DramaBox || git clone -q --depth 1 https://github.com/resemble-ai/DramaBox.git src/DramaBox); uv venv --python 3.11 v/box; uv pip install --python v/box/bin/python -r <(grep -v -E "^(gradio|spaces)" src/DramaBox/requirements.txt) librosa scipy setuptools; }
higgs(){ (test -d src/sglang-omni || git clone -q --depth 1 https://github.com/sgl-project/sglang-omni.git src/sglang-omni); uv venv --python 3.12 v/higgs; cd src/sglang-omni; uv pip install --prerelease=allow --python /opt/v/higgs/bin/python -e .; }
vox(){ uv venv --python 3.11 v/vox; uv pip install --python v/vox/bin/python voxcpm soundfile; }
qwen(){ uv venv --python 3.12 v/qwen; uv pip install --python v/qwen/bin/python qwen-tts soundfile; }
judge(){ uv venv --python 3.11 v/judge; uv pip install --python v/judge/bin/python faster-whisper praat-parselmouth soundfile librosa "transformers==4.52.4" accelerate torch==2.8.0 torchvision==0.23.0 qwen-omni-utils pyloudnorm nvidia-cudnn-cu12; }
pk(){ $1 && cd /opt && tar cf - v/$1 | zstd -T4 -1 -q > /workspace/tar/$1.tzst; ls -la /workspace/tar/$1.tzst; }
one(){ cd /opt; rm -rf v/$1; for i in 1 2; do ( pk $1 ) > /workspace/log/env_$1.log 2>&1 && break; done; echo "EXIT" >> /workspace/log/env_$1.log; }
( one fish; one qwen ) &
( one box; one judge; one vox ) &
( one higgs ) &
wait; cd /opt; tar cf - py src | zstd -T8 -1 > /workspace/tar/base.tzst; echo ALLDONE > /workspace/log/ALL
