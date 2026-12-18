"""Paint the seven extended Wickwater blockouts with three seeds each (job 5 of the segmentation hand-over, 2026-12-17).
usage: POD_URL=https://<id>-8188.proxy.runpod.net python3 ext4_paint.py <renders_dir> <out_dir> [max_minutes]
renders_dir holds <scene>_r25/<scene>_r25/{depth,edges}.png (mk_ext4.py, render.gd, edges.py). Stack (Ghibli-Art 0.6 + Ghibsky 0.6),
depth-only ControlNet 0.7 ending at 0.6, no edge guide, seeds 101, 202, 303 (seed 101 first across all scenes). Skips finished PNGs
(a 0-byte PNG is redone); stops starting new paintings after max_minutes (default 22) so the spend stays under its cap."""
import os, sys, time
RD, OUT = sys.argv[1:3]; MAXM = float(sys.argv[3]) if len(sys.argv) > 3 else 22.0
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sweep_paint as sp
HI = "High-angle wide shot looking down from above, three-quarter overhead view: "
LOW = "Low wide shot at eye level looking across the scene: "
CLOSE = "Close shot at slightly raised eye level, looking straight ahead: "
SCENE = {
 "organ_courtyard": LOW + "a big paved courtyard with a huge stone pipe organ at the back, a row of six tall stone organ pipes standing together, timber houses with curved red tiled roofs at the sides, paved roads leading away from the courtyard in every direction like spokes of a wheel, lamp posts, wooden benches, a low wooden fence, round green bushes, the roads run out of the picture. ",
 "hall_square": LOW + "a paved square in front of a grand timber committee hall with a big curved red tiled roof, smaller timber houses with red tiled roofs on both sides, paved roads leading off the square like spokes of a wheel, a pair of stone pillars, lamp posts, wooden benches, the roads run out of the picture. ",
 "lantern_avenue": HI + "a long paved avenue lined with timber houses with curved red tiled roofs, two leafy trees with thick curved trunks, lamp posts along both sides of the road, a low wooden fence, a doorway, the road runs out of the picture. ",
 "stair_alley": HI + "a narrow paved alley squeezed between tall timber houses with curved red tiled roofs, doorways, lamp posts, a low wooden fence, one big wooden crate in the alley, the alley runs out of the picture. ",
 "reed_row_crossing": HI + "a crossing where several paved paths meet in open grassland, two small timber houses with curved red tiled roofs, lamp posts, round green bushes, open meadow all around, the paths run out of the picture. ",
 "dumpling_stand": CLOSE + "a paved lane between tall timber houses with curved red tiled roofs, a small red-canopied dumpling stall on wooden wheels beside the lane, a tall pale wooden shed in the middle of the lane, lamp posts, wooden benches, a low wooden fence, the lane runs out of the picture. ",
 "treaty_stone": CLOSE + "a small paved courtyard enclosed by timber houses with curved red tiled roofs and low wooden fences, a tall carved stone monument standing in the middle, two grey rocks, lamp posts, the path runs out of the picture. ",
}
os.makedirs(OUT, exist_ok=True); t_start = time.time(); up = {}
for seed in (101, 202, 303):
    for sc, prompt in SCENE.items():
        name = f"{sc}_s60_s{seed}"; dst = f"{OUT}/{name}.png"
        if os.path.exists(dst) and os.path.getsize(dst) > 0: continue
        if (time.time() - t_start) / 60 > MAXM: print("time cap reached, stopping", flush=True); sys.exit(0)
        tag = f"{sc}_r25"; d = f"{RD}/{tag}/{tag}"
        if tag not in up: up[tag] = (sp.upload(f"{d}/depth.png", f"e4_{tag}_depth.png"), sp.upload(f"{d}/edges.png", f"e4_{tag}_edges.png"))
        trig, loras = sp.lora("s60"); t0 = time.time()
        open(dst, "wb").write(sp.run(sp.wf(trig + prompt + sp.TAIL, up[tag][0], up[tag][1], 0.0, loras, f"pip/ext4/{name}", seed)))
        print(name, "%.0fs" % (time.time() - t0), flush=True)
