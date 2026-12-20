#!/usr/bin/env python3
"""neutral_from_ref.py <pod> <out> <ref.png>: Kontext cleans a small reference into ~1MP neutral portraits on white, 3 seeds."""
import sys
sys.argv = [sys.argv[0], sys.argv[1], sys.argv[2], sys.argv[3]]
src = open(__file__.replace("neutral_from_ref.py", "run_set.py")).read().split("EXPR = {")[0]
exec(src)
nm = upload(sys.argv[3], "expr_ref.png")
for s in (11, 22, 33):
    run(kontext(s, "Redraw this exact character as a clean, crisp, high-resolution illustration. Keep the exact same design, colours, proportions, pose and calm neutral face. Smooth clean outlines, plain pure white background.", nm), f"neutral_{s}")
print("done")
