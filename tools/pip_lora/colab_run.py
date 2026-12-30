# Runs ON the Colab machine: the notebook train_colab.ipynb as a plain script. How: docs/recipes/pip-lora.md.
import os, glob, subprocess, zipfile
# Everything is logged to a file, so it can be read with `colab download` while this cell is still running.
LOG = open('/content/train.log', 'a')
def note(t): LOG.write(t + '\n'); LOG.flush()
def sh(c):
    note('$ ' + c[:120])
    r = subprocess.run(c, shell=True, stdout=LOG, stderr=subprocess.STDOUT)
    if r.returncode: note('FAILED %d' % r.returncode); raise SystemExit(1)
gpu = subprocess.run('nvidia-smi --query-gpu=name,memory.total --format=csv,noheader', shell=True, capture_output=True, text=True).stdout
note(gpu)
# A T4 is no use for FLUX training (2026-12-30): fp16 gave nan loss from the first step and bf16 ran at 63 s a step.
T4 = 'T4' in gpu
if T4: note('T4 does not work for this: ask for an L4 or A100'); raise SystemExit(1)
OUT = '/content/output'; os.makedirs(OUT, exist_ok=True)
zipfile.ZipFile('/content/pip-lora-set.zip').extractall('/content/data')
sh('test -d /content/sd-scripts || git clone -q --depth 1 --branch v0.13.1 https://github.com/kohya-ss/sd-scripts /content/sd-scripts || git clone -q --depth 1 https://github.com/kohya-ss/sd-scripts /content/sd-scripts')
os.chdir('/content/sd-scripts')
sh('pip install -q -r requirements.txt bitsandbytes')
HF = 'https://huggingface.co/'
MODELS = {
    'flux1-dev-fp8.safetensors': HF + 'Kijai/flux-fp8/resolve/main/flux1-dev-fp8.safetensors',
    'clip_l.safetensors': HF + 'comfyanonymous/flux_text_encoders/resolve/main/clip_l.safetensors',
    't5xxl_fp16.safetensors': HF + 'comfyanonymous/flux_text_encoders/resolve/main/t5xxl_fp16.safetensors',
    'ae.safetensors': HF + 'Comfy-Org/Lumina_Image_2.0_Repackaged/resolve/main/split_files/vae/ae.safetensors',
}
os.makedirs('/content/models', exist_ok=True)
for name, url in MODELS.items():
    sh('wget -q -c -O /content/models/%s %s' % (name, url))
STEPS = 2000
RES = 1024
open('/content/dataset.toml', 'w').write('''
[general]
caption_extension = ".txt"
enable_bucket = false
[[datasets]]
resolution = %d
batch_size = 1
[[datasets.subsets]]
image_dir = "/content/data"
num_repeats = 1
''' % RES)
PROMPTS = [
    'p1pchar, full body, standing, seen from the front, eye level, calm face, a plain white background, plain 3D render',
    'p1pchar, full body, walking along a village street, side view facing left, watercolour storybook illustration',
    'p1pchar, close-up of head and shoulders, happy smile, warm evening light, painted anime film still',
]
open('/content/prompts.txt', 'w').write(''.join(p + ' --w %d --h %d --s 20 --d 42\n' % (RES, RES) for p in PROMPTS))
cmd = ('accelerate launch --num_processes 1 --num_machines 1 --dynamo_backend no --mixed_precision %(mp)s --num_cpu_threads_per_process 1 flux_train_network.py   --pretrained_model_name_or_path /content/models/flux1-dev-fp8.safetensors --clip_l /content/models/clip_l.safetensors --t5xxl /content/models/t5xxl_fp16.safetensors --ae /content/models/ae.safetensors   --dataset_config /content/dataset.toml --output_dir /content/output --output_name pip_flux --save_model_as safetensors   --network_module networks.lora_flux --network_dim 32 --network_alpha 16 --network_train_unet_only   --learning_rate 1e-4 --optimizer_type AdamW8bit --lr_scheduler constant --max_train_steps %(steps)d   --mixed_precision %(mp)s --save_precision %(mp)s --fp8_base --sdpa --gradient_checkpointing   --guidance_scale 1.0 --timestep_sampling flux_shift --model_prediction_type raw   --cache_latents_to_disk --cache_text_encoder_outputs --cache_text_encoder_outputs_to_disk   --save_every_n_steps 250 --save_state --save_last_n_steps_state 250   --sample_prompts /content/prompts.txt --sample_every_n_steps 250' % {'mp': 'bf16', 'steps': STEPS})
states = sorted(glob.glob(OUT + '/pip_flux*-state'))
if states: cmd += ' --resume "%s"' % states[-1]
sh(cmd)
note('TRAINING DONE')
