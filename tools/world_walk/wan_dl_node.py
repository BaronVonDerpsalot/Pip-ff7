"""Fetches Wan 2.2 Fun VACE onto the pod's own disk (gone with the pod) and tells ComfyUI to look there."""
import os, subprocess, folder_paths
NODE_CLASS_MAPPINGS = {}
R = "/opt/wan"; B = "https://huggingface.co/Comfy-Org/Wan_2.2_ComfyUI_Repackaged/resolve/main/split_files/"
F = ["diffusion_models/wan2.2_fun_vace_high_noise_14B_fp8_scaled.safetensors", "diffusion_models/wan2.2_fun_vace_low_noise_14B_fp8_scaled.safetensors",
     "loras/wan2.2_t2v_lightx2v_4steps_lora_v1.1_high_noise.safetensors", "loras/wan2.2_t2v_lightx2v_4steps_lora_v1.1_low_noise.safetensors",
     "text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors", "vae/wan_2.1_vae.safetensors"]
for d in ("diffusion_models", "loras", "text_encoders", "vae"):
    os.makedirs(f"{R}/{d}", exist_ok=True); folder_paths.add_model_folder_path(d, f"{R}/{d}")
if not os.path.exists(R + "/started"):
    open(R + "/started", "w").close()
    for f in F:
        subprocess.Popen(["sh", "-c", f"curl -sfL --retry 8 --retry-all-errors -C - -o '{R}/{f}.part' '{B}{f}' && mv '{R}/{f}.part' '{R}/{f}'"], start_new_session=True)
