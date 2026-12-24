#!/usr/bin/env python3
"""Draws the flat concepts for the zorbing hill's models (THE-288) as SVG, for Meshy to build from. No pod needed.

  python3 tools/new_models/zorb_concepts.py <out dir>     # then turn each .svg into a 1024 px .png on white

Flat colour, one light side and one shade side, dark ink outline, one object, white background: what meshy-n1 copies best."""
import math, os, sys

INK = "#3b2420"


def blob(cx, cy, rx, ry, bumps, depth, fill, sw=9, turn=0.0):
    """A woolly or leafy outline: a ring of round bumps."""
    pts = [(cx + rx * math.cos(turn + math.tau * i / bumps), cy + ry * math.sin(turn + math.tau * i / bumps)) for i in range(bumps)]
    d = "M%.1f %.1f" % pts[0]
    for i in range(bumps):
        x0, y0 = pts[i]
        x1, y1 = pts[(i + 1) % bumps]
        r = math.hypot(x1 - x0, y1 - y0) * depth
        d += " A%.1f %.1f 0 0 1 %.1f %.1f" % (r, r, x1, y1)
    return f'<path d="{d}Z" fill="{fill}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'


def curls(points, colour, r=26):
    return "".join(f'<path d="M{x-r} {y} A{r} {r} 0 0 0 {x+r} {y}" fill="none" stroke="{colour}" stroke-width="9" stroke-linecap="round"/>' for x, y in points)


def el(cx, cy, rx, ry, fill, sw=9, extra=""):
    return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{fill}" stroke="{INK}" stroke-width="{sw}" {extra}/>'


def path(d, fill, sw=9):
    return f'<path d="{d}" fill="{fill}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round"/>'


def sheep_face(x, y, k, lids):
    s = f'<g transform="translate({x} {y}) scale({k})">'
    s += path("M-95 -70 C-190 -120 -250 -70 -235 -35 C-190 -10 -130 -20 -90 -35Z", "#4a3b40") + path("M95 -70 C190 -120 250 -70 235 -35 C190 -10 130 -20 90 -35Z", "#4a3b40")
    s += path("M0 -130 C95 -130 125 -60 112 20 C104 100 60 150 0 150 C-60 150 -104 100 -112 20 C-125 -60 -95 -130 0 -130Z", "#5a484e")
    s += el(0, 92, 68, 46, "#7b636a", 7) + el(-24, 80, 8, 11, INK, 0) + el(24, 80, 8, 11, INK, 0) + path("M-28 112 Q0 126 28 112", "none", 7)
    for side in (-1, 1):
        s += el(side * 52, -12, 37, 40, "#fffaf0", 7) + el(side * 46, 0, 15, 18, INK, 0)
        s += path(f"M{side*52-38} -14 A38 41 0 0 1 {side*52+38} -14Z", "#5a484e", 7) if lids else ""
    s += blob(0, -128, 92, 44, 8, 0.62, "#fdf6e6", 8)
    return s + "</g>"


def sheep_stand():
    s = ""
    for x, y in ((330, 740), (500, 700), (640, 700)):
        s += path(f"M{x-34} {y-90} L{x-30} {y+120} L{x+34} {y+120} L{x+34} {y-90}Z", "#5a484e") + path(f"M{x-34} {y+96} L{x-38} {y+132} L{x+42} {y+132} L{x+36} {y+96}Z", "#3a2c31")
    s += path("M436 700 L440 900 L510 900 L512 700Z", "#5a484e") + path("M438 872 L432 912 L518 912 L512 872Z", "#3a2c31")
    s += blob(530, 520, 300, 215, 15, 0.6, "#fdf6e6") + blob(800, 480, 48, 44, 7, 0.62, "#fdf6e6", 8)
    s += curls([(560, 400), (680, 450), (610, 520), (730, 560), (520, 620), (640, 650)], "#dccfb8")
    return s + sheep_face(330, 440, 0.98, True)


def sheep_loaf():
    s = blob(512, 640, 330, 250, 16, 0.6, "#fdf6e6")
    s += curls([(260, 600), (330, 700), (700, 700), (770, 600), (420, 790), (610, 790)], "#dccfb8")
    for x in (400, 624):
        s += el(x, 868, 70, 40, "#5a484e") + path(f"M{x} 846 L{x} 900", "none", 7)
    s += sheep_face(512, 430, 1.15, True)
    s += path("M392 610 Q512 690 632 610 L640 650 Q512 734 384 650Z", "#d8402f") + el(512, 706, 40, 42, "#f0b93a") + path("M490 712 L534 712", "none", 8)
    return s


def mushroom():
    s = path("M380 560 C400 700 350 800 330 880 C420 930 604 930 694 880 C674 800 624 700 644 560Z", "#f6e8c8")
    s += path("M560 580 C566 720 590 820 600 902 C640 898 670 892 694 880 C674 800 624 700 644 560Z", "#e2cda3", 0)
    s += path("M340 690 C400 750 624 750 684 690 C690 730 660 740 640 760 C600 740 570 790 512 770 C450 790 420 740 384 760 C360 740 334 730 340 690Z", "#fff5dd")
    s += path("M120 520 C190 640 834 640 904 520 C860 470 160 470 120 520Z", "#efd9ac")
    s += "".join(path(f"M{512+x*0.45:.0f} 520 L{512+x} {606-abs(x)*0.12:.0f}", "none", 6) for x in (-300, -200, -100, 0, 100, 200, 300))
    s += path("M100 520 C90 250 300 110 512 110 C724 110 934 250 924 520 C800 580 224 580 100 520Z", "#e2412f")
    s += path("M800 230 C880 310 930 410 924 520 C880 542 800 556 720 564 C820 480 840 350 800 230Z", "#c02f28", 0)
    for x, y, rx, ry in ((512, 210, 74, 48), (300, 300, 60, 52), (720, 300, 56, 50), (470, 400, 80, 62), (210, 455, 42, 46), (690, 460, 60, 46), (850, 440, 30, 42)):
        s += el(x, y, rx, ry, "#fff5dd", 8)
    return s + path("M100 520 C224 580 800 580 924 520", "none", 9)


def bale():
    s = path("M330 250 L720 170 C880 170 930 330 930 470 C930 640 860 760 740 780 L350 860Z", "#edbf4d")
    s += path("M360 850 L740 772 C860 750 930 640 930 480 C900 620 800 690 640 720 L420 770Z", "#cf9a34", 0)
    for x in (520, 700):
        s += path(f"M{x} {210-(x-520)*0.2:.0f} C{x+140} {230-(x-520)*0.2:.0f} {x+170} {700-(x-520)*0.2:.0f} {x+20} {826-(x-520)*0.2:.0f}", "none", 18)
    s += "".join(path(f"M{x} {y} l60 -12", "none", 6).replace(INK, "#b9822a") for x, y in ((580, 300), (640, 420), (600, 560), (800, 330), (790, 520), (640, 660), (780, 640), (480, 260)))
    s += el(335, 555, 215, 305, "#f7d672")
    s += "".join(f'<ellipse cx="335" cy="555" rx="{r}" ry="{r*1.42:.0f}" fill="none" stroke="#c8912f" stroke-width="12"/>' for r in (160, 108, 56))
    return s + el(335, 555, 14, 20, "#c8912f", 0)


def trunk(top, w, base):
    return path(f"M{512-w} {top} C{512-w+8} {base-120} {512-w-10} {base-50} {512-w-70} {base} L{512+w+70} {base} C{512+w+10} {base-50} {512+w-8} {base-120} {512+w} {top}Z", "#8a5a3c") + path(f"M{512-10} {top+60} L{512-16} {base-60}", "none", 7)


def tree_round():
    s = trunk(600, 48, 950)
    s += blob(330, 500, 190, 160, 10, 0.6, "#3f8a42") + blob(700, 510, 190, 160, 10, 0.6, "#3f8a42") + blob(512, 330, 270, 230, 12, 0.6, "#5cab4a")
    s += blob(500, 560, 190, 120, 10, 0.6, "#4f9c46")
    return s + curls([(420, 240), (560, 200), (630, 320), (460, 360), (320, 500), (700, 510), (510, 560)], "#a5d86a", 34)


def tree_tall():
    s = trunk(740, 38, 960)
    for cy, rx, ry, c in ((680, 220, 130, "#c9742c"), (510, 195, 135, "#dd8a33"), (340, 160, 130, "#ecA03c"), (190, 105, 100, "#f5b84c")):
        s += blob(512, cy, rx, ry, 11, 0.6, c)
    return s + curls([(440, 180), (560, 320), (430, 350), (580, 500), (400, 520), (520, 660), (640, 680)], "#ffdc86", 30)


def flag():
    s = path("M286 120 L340 120 L346 940 L280 940Z", "#9a6440") + el(313, 100, 44, 44, "#f0b93a")
    s += path("M340 170 L860 340 L340 520Z", "#e2412f") + path("M340 290 L706 290 L860 340 L700 396 L340 396Z", "#fff5dd", 0) + path("M340 170 L860 340 L340 520Z", "none")
    return s + path("M240 940 L386 940 L370 890 L256 890Z", "#7a4c30")


def bean():
    s = path("M330 200 C480 90 640 170 640 330 C640 450 560 480 570 570 C580 670 720 690 690 810 C660 930 440 950 330 800 C210 640 180 320 330 200Z", "#f9c531")
    s += path("M640 330 C640 450 560 480 570 570 C580 670 720 690 690 810 C660 900 520 935 420 880 C600 880 600 780 540 690 C450 560 560 440 640 330Z", "#dd981f", 0)
    s += path("M330 270 C400 210 470 220 490 260 C420 270 350 340 330 440 C300 380 300 310 330 270Z", "#fff0a8", 0)
    return s + path("M330 200 C480 90 640 170 640 330 C640 450 560 480 570 570 C580 670 720 690 690 810 C660 930 440 950 330 800 C210 640 180 320 330 200Z", "none")


def arch():
    s = ""
    for x in (110, 914):
        s += path(f"M{x-26} 330 L{x+26} 330 L{x+26} 740 L{x-26} 740Z", "#c23a2b") + "".join(path(f"M{x-26} {y} L{x+26} {y-26} L{x+26} {y+14} L{x-26} {y+40}Z", "#fff5dd", 7) for y in (440, 540, 640))
        s += path(f"M{x-54} 700 L{x+54} 700 L{x+64} 752 L{x-64} 752Z", "#8a5a3c") + el(x, 300, 40, 40, "#f0b93a")
    s += path("M90 330 L934 330 L934 366 L90 366Z", "#8a5a3c")
    s += path("M150 340 L874 340 L874 480 C700 500 324 500 150 480Z", "#fff5dd") + path("M172 360 L852 360 L852 462 C700 478 324 478 172 462Z", "none", 8).replace(INK, "#e2412f")
    return s


ALL = {"zorb_sheep": sheep_stand, "zorb_sheep_loaf": sheep_loaf, "zorb_mushroom": mushroom, "zorb_bale": bale, "zorb_tree": tree_round,
       "zorb_tree_tall": tree_tall, "zorb_flag": flag, "zorb_bean": bean, "zorb_arch": arch}

if __name__ == "__main__":
    os.makedirs(sys.argv[1], exist_ok=True)
    for name, draw in ALL.items():
        with open(os.path.join(sys.argv[1], name + ".svg"), "w") as f:
            f.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><rect width="1024" height="1024" fill="#fff"/>{draw()}</svg>')
