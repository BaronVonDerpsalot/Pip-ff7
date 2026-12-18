# shader_probe

Throwaway test world for trying one shader at a time (THE-180 shortlist; findings in `docs/research/godotshaders-shortlist.md`). Not loaded by the game.

Run on a copy of the repo that has been imported once (`godot --headless --path . --import`):

    tools/shader_probe/run.sh <repo-copy> <cat> <name> <cand-file> [--p_<uniform>=<value> ...]
    # cat: base | wind | water | sky | fog | paper | cloudshadow   -> /tmp/shots/<cat>_<name>.png
    # --envfog=0.012 turns on the built-in fog. Values after --p_ go through str_to_var, e.g. --p_baseCol="Color(0.4,0.7,0.8,1)".
    python3 tools/shader_probe/sheet.py out.jpg 3 label=a.png label=b.png   # contact sheet

Settings used for the tuned shots:
- water_toonlike: `--p_baseCol="Color(0.36,0.74,0.78,1)" --p_deepCol="Color(0.10,0.34,0.50,1)" --p_fresnelColor="Color(0.85,0.97,1,1)" --p_edgeColor="Color(1,1,1,1)" --p_edgeThreshold=0.35 --p_distScaler=0.6 --p_noiseScaler=0.08 --p_waveSpeedScaler=0.15 --p_alpha=0.8 --p_windRippleDegScaler=0.1`
- water_caustics: `--p_depth_size=1.2 --p_displacement_amount=0.02 --p_foam_color="Color(0.9,0.97,1,1)" --p_wave_scale="Vector2(0.6,0.6)" --p_edge_foam_depth_size=0.3 --p_wave_foam_amount=0.1 --p_caustics_scale="Vector2(1.5,1.5)"`
- fog_distance_gradient: `--p_gradient="grad:#ffffff00|#f0d9b8" --p_fog_amount=0.6 --p_fog_far=160.0 --p_fog_near=8.0`
- wind_tree_sway_v05: `--p_wind_strenth=12.0 --p_bendieness_multiplier=1.0`
- cloudshadow_analytic: `--p_albedo="Color(0.36,0.56,0.2,1)" --p_uv_scale="Vector2(0.08,0.08)"`
- paper_overlay_own: `--p_grain=0.14 --p_fibre=0.1 (the picture-sheet shot; the user found it a bit strong, so the file defaults are now 0.05, 0.03 and vignette 0.18)`

`test_depth_gl` and `test_screen` are the two Compatibility checks (does `hint_depth_texture` / `hint_screen_texture` read right behind a transparent water plane).
