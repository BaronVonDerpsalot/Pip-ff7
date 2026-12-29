"""Writes the menu look mock-ups (three looks, three screens) as canvas artboards. Pictures come from capture.gd, places.gd and wood.gd.
  python3 scratch/ui_looks/mock.py <out folder> <urls.json: picture name -> address>"""
import json, sys
from pathlib import Path

out, urls = Path(sys.argv[1]), json.loads(Path(sys.argv[2]).read_text())
CMDS = ["Items", "Farts", "Status", "Quests", "Glossary", "Map", "Camera", "Album", "Stats", "Save", "Options", "Title screen"]
FIGHT = ["Bonk", "Fart", "Feed Firefly", "Item", "Defend", "Run"]
NUDGE = "Go up through the Organ Courtyard to the Lantern Market. Somebody there will know the way on."
SAYS = "Care for a drivin' lesson? There's only one rule, and I'll say it 'til you're sick of it."


def at(x, y, w=None, h=None, css="", inner="", tag="div"):
    size = (f"width:{w}px;" if w else "") + (f"height:{h}px;" if h else "")
    return f'<{tag} style="position:absolute;left:{x}px;top:{y}px;{size}box-sizing:border-box;{css}">{inner}</{tag}>'


def img(name, x, y, w, h=None, css="", alt=""):
    tall = f"height:{h}px;" if h else ""
    return f'<img src="{urls[name]}" alt="{alt}" style="position:absolute;left:{x}px;top:{y}px;width:{w}px;{tall}{css}">'


def text(x, y, size, colour, words, css="", w=None):
    wrap = "" if w else "white-space:nowrap;"
    return at(x, y, w, None, f"font-size:{size}px;line-height:1.2;color:{colour};{wrap}{css}", words)


def bar(x, y, w, h, colour, track, full=1.0, css="", radius=None):
    r = h / 2 if radius is None else radius
    return at(x, y, w, h, f"background:{track};border-radius:{r}px;overflow:hidden;{css}", f'<div style="width:{full * 100:g}%;height:100%;background:{colour};border-radius:{r}px"></div>')


def hand(x, y, s, glove, ink, cuff, turn=0):
    """A gloved hand pointing right."""
    return at(x, y, None, None, f"transform:rotate({turn}deg)", f'''<svg aria-hidden="true" width="{92 * s:g}" height="{60 * s:g}" viewBox="0 0 92 60" style="display:block"><g stroke="{ink}" stroke-width="3.5" stroke-linejoin="round" stroke-linecap="round"><path d="M4 13 Q14 8 22 12 L24 50 Q13 54 4 49 Q0 31 4 13Z" fill="{cuff}"/><path d="M22 14 Q32 4 46 7 Q52 9 54 13 L82 13 Q90 14 90 20 Q90 26 82 27 L58 28 Q63 32 58 37 Q61 42 55 45 Q55 52 46 52 L30 52 Q24 51 22 47Z" fill="{glove}"/><path d="M58 28 L44 28 M58 37 L45 37 M55 45 L45 45 M34 20 Q42 14 48 18" fill="none"/></g></svg>''')


def page(name, title, fonts, root, body):
    link = f'<link rel="stylesheet" href="https://fonts.googleapis.com/css2?{fonts}&amp;display=swap">' if fonts else ""
    (out / f"{name}.dc.html").write_text(f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
{link}
<style>
body{{margin:0}}
</style>
</helmet>
<div style="position:relative;width:1920px;height:1080px;overflow:hidden;{root}">
{body}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":1920,"height":1080}}}}'>
class Component extends DCLogic {{
renderVals() {{ return {{}}; }}
}}
</script>
</body>
</html>
''')


# --- Look 1, Lantern glass: FF7's windows, layout and glove, redrawn --------------------------------------------

A_FONTS = "family=Alegreya:wght@500;700&amp;family=Alegreya+Sans:wght@500;700"
A_ROOT = "background:#0b1230;font-family:'Alegreya Sans',sans-serif;font-weight:500;"
A_INK, A_GOLD, A_DIM, A_SKY = "#f6f3e6", "#ffd489", "#a9b4d6", "#9fd0f2"
SH = "text-shadow:0 2px 3px rgba(4,8,30,.7);"


def a_window(x, y, w, h, inner=""):
    curl = '<path d="M3 46 L3 20 Q3 3 20 3 L46 3 M3 20 Q18 20 20 3 M11 11 Q24 13 27 27 Q13 24 11 11Z" fill="none" stroke="#f0cd8a" stroke-width="2.5" stroke-linejoin="round"/>'
    corners = "".join(f'<svg aria-hidden="true" width="48" height="48" viewBox="0 0 48 48" style="position:absolute;{side};transform:scale({sx},{sy})">{curl}</svg>' for side, sx, sy in
        [("left:5px;top:5px", 1, 1), ("right:5px;top:5px", -1, 1), ("left:5px;bottom:5px", 1, -1), ("right:5px;bottom:5px", -1, -1)]) if h > 130 else ""
    return at(x, y, w, h, "border-radius:22px;border:3px solid #c99f5c;background:linear-gradient(168deg,rgba(52,92,166,.84),rgba(22,38,98,.9) 45%,rgba(11,17,56,.94));"
              "box-shadow:0 14px 34px rgba(4,8,30,.5),inset 0 0 0 5px rgba(8,14,46,.55),inset 0 0 0 6px rgba(240,205,138,.4),inset 0 40px 60px -30px rgba(160,205,255,.3);backdrop-filter:blur(14px)", corners + inner)


def a_pick(x, y, w, h):
    return at(x, y, w, h, "border-radius:14px;background:linear-gradient(90deg,rgba(255,176,66,.75),rgba(255,176,66,.28) 60%,rgba(255,176,66,0))") + hand(x - 16, y + h / 2 - 25, .84, "#fffaf0", "#1a1c3c", "#e9b45c")


def a_pause():
    b = img("bg_pause", 0, 0, 1920, 1080, "filter:brightness(.62) saturate(.8)")
    b += a_window(60, 60, 1390, 790)
    b += at(690, 640, 640, 150, "border-radius:50%;background:radial-gradient(closest-side,rgba(255,196,96,.42),rgba(255,196,96,0))")
    b += at(650, 210, 440, 440, "border-radius:50%;background:radial-gradient(closest-side,rgba(255,150,40,.55),rgba(255,150,40,0))")
    b += img("pip", 905, 180, 415, None, "filter:drop-shadow(0 14px 14px rgba(4,8,30,.5))", "Pip") + img("firefly", 755, 330, 200, None, "", "Firefly")
    b += img("p_pip", 106, 108, 196, 196, "border-radius:18px;border:3px solid #c99f5c;background:#22397f")
    b += text(336, 100, 72, A_GOLD, "Pip", f"font-family:Alegreya,serif;font-weight:700;{SH}") + text(338, 182, 38, A_DIM, "Small, round, windy", SH)
    b += text(338, 238, 38, A_SKY, "Wind", SH) + text(660, 238, 38, A_INK, "30 / 30", f"font-weight:700;{SH}")
    b += bar(338, 290, 430, 16, "linear-gradient(#dcf58c,#86bd3c)", "rgba(5,10,36,.75)", 1, "border:2px solid #c99f5c")
    b += text(110, 598, 44, A_GOLD, "What now?", f"font-family:Alegreya,serif;font-weight:700;{SH}") + text(110, 656, 38, A_INK, NUDGE, SH, 600)
    b += a_window(1490, 60, 370, 660)
    b += a_pick(1524, 88, 310, 50)
    for i, c in enumerate(CMDS):
        y = 88 + i * 49 + (i > 5) * 10 + (i > 8) * 10
        b += text(1590, y + 1, 40, "#fff" if i == 0 else A_DIM if c == "Save" else A_INK, c, SH + ("font-weight:700;" if i == 0 else "opacity:.75;" if c == "Save" else ""))
    for y in (391, 548):
        b += at(1540, y, 270, 2, "background:linear-gradient(90deg,rgba(240,205,138,0),rgba(240,205,138,.7),rgba(240,205,138,0))")
    b += a_window(1490, 740, 370, 126)
    b += text(1524, 754, 38, A_SKY, "Time", SH) + at(1600, 754, 226, None, f"text-align:right;font-size:38px;line-height:1.2;color:{A_INK};font-weight:700;{SH}", "0:18")
    b += text(1524, 804, 38, A_SKY, "Pebbles", SH) + at(1640, 804, 186, None, f"text-align:right;font-size:38px;line-height:1.2;color:{A_INK};font-weight:700;{SH}", "42")
    b += a_window(1000, 886, 860, 84) + at(1040, 897, 780, None, f"text-align:right;font-family:Alegreya,serif;font-weight:700;font-size:46px;line-height:1.2;color:{A_GOLD};{SH}", "The Divide")
    return b + keys(A_INK, "#fff6df", "#25305f", 1470, 992, SH)


def keys(ink, key, on, x, y, css, second="Close"):
    k = lambda t: f'<span style="background:{key};color:{on};border-radius:10px;padding:2px 14px;font-weight:700;font-size:28px;text-shadow:none">{t}</span>'
    return at(x, y, 400, 46, f"display:flex;gap:14px;align-items:center;justify-content:flex-end;font-size:34px;color:{ink};{css}", f"{k('Enter')}<span>Choose</span>{k('Esc')}<span>{second}</span>")


def a_talk():
    b = img("bg_talk", 0, 0, 1920, 1080)
    b += a_window(192, 716, 1536, 324)
    b += img("p_tad", 232, 756, 244, 244, "border-radius:18px;border:3px solid #c99f5c;object-fit:cover", "Tad")
    b += text(514, 742, 48, A_GOLD, "Tad", f"font-family:Alegreya,serif;font-weight:700;{SH}")
    b += text(514, 800, 44, A_INK, SAYS, f"font-family:Alegreya,serif;{SH}", 1150)
    b += a_pick(556, 916, 480, 52)
    b += text(626, 914, 44, "#fff", "Yes please!", f"font-family:Alegreya,serif;font-weight:700;{SH}") + text(626, 968, 44, A_DIM, "Not today", f"font-family:Alegreya,serif;{SH}")
    return b


def a_fight():
    b = img("bg_fight", 0, 0, 1920, 1080)
    b += a_window(460, 28, 1000, 84) + at(460, 44, 1000, None, f"text-align:center;font-size:40px;line-height:1.2;color:{A_INK};{SH}", "Headbutt. Reliable.")
    b += a_window(30, 690, 370, 360) + a_pick(70, 716, 296, 50)
    for i, c in enumerate(FIGHT):
        off = c == "Feed Firefly"
        b += text(134, 716 + i * 51, 42, "#fff" if i == 0 else A_DIM if off else A_INK, c, SH + ("font-weight:700;" if i == 0 else "opacity:.75;" if off else ""))
    b += a_window(790, 790, 1100, 260)
    def cell(x, y, label, value, w, colour, full=1.0):
        head = text(x, y, 32, A_SKY, label, SH) + (at(x, y - 5, w, None, f"text-align:right;font-size:40px;line-height:1.2;color:{A_INK};font-weight:700;{SH}", value) if value else "")
        return head + bar(x, y + 50, w, 16, colour, "rgba(5,10,36,.75)", full, "border:2px solid #c99f5c")
    tim = "linear-gradient(#ffe9a6,#f0b040)"
    b += text(830, 812, 50, A_GOLD, "Pip", f"font-family:Alegreya,serif;font-weight:700;{SH}")
    b += cell(1010, 818, "HP", "72/72", 210, "linear-gradient(#a5e4ff,#3f8ae0)") + cell(1250, 818, "FP", "30/30", 200, "linear-gradient(#dcf58c,#86bd3c)")
    b += cell(1480, 818, "Limit", "", 160, "linear-gradient(#ffb3b3,#dc4a62)", 0) + cell(1670, 818, "Time", "", 180, tim)
    b += at(830, 916, 1020, 2, "background:linear-gradient(90deg,rgba(240,205,138,0),rgba(240,205,138,.7),rgba(240,205,138,0))")
    b += text(830, 930, 50, A_INK, "Firefly", f"font-family:Alegreya,serif;font-weight:700;{SH}")
    b += cell(1010, 938, "Light", "40/40", 440, "linear-gradient(#fff0a6,#ff9f36)") + cell(1670, 938, "Time", "", 180, tim, .7)
    return b


# --- Look 2, Wood and paper: the map's planks, rope and torn paper, everywhere ----------------------------------

B_FONTS = "family=Alegreya:wght@500;700&amp;family=Macondo&amp;family=Uncial+Antiqua"
B_ROOT = "background:#3a2a1a;font-family:Alegreya,serif;font-weight:500;"
INK, FADED, RUST, CREAM = "#33200f", "#76593a", "#97341c", "#fff3d2"
SIGN = "font-family:Macondo,cursive;"
CARVED = "text-shadow:0 2px 2px rgba(30,14,4,.85);"


def nail(x, y):
    return at(x - 9, y - 9, 18, 18, "border-radius:50%;background:radial-gradient(circle at 35% 30%,#cfccd0,#6d6a70 45%,#33200f);box-shadow:1px 3px 3px rgba(20,12,8,.6)")


def rope(x, y, h):
    return at(x, y, 13, h, "border:2px solid #33200f;border-top:0;border-bottom:0;background:repeating-linear-gradient(155deg,#e0bb78 0 7px,#8a6433 7px 10px)")


def ink_bar(x, y, w, colour, full=1.0, h=20):
    return bar(x, y, w, h, colour, "rgba(80,50,22,.28)", full, f"border:3px solid {INK}", 7)


def b_pause():
    b = img("bg_pause", 0, 0, 1920, 1080, "filter:brightness(.62) saturate(.85)")
    b += rope(180, 0, 60) + rope(1310, 0, 60) + rope(1566, 0, 40) + rope(1786, 0, 40)
    b += img("w_board_main", 60, 44, 1390, 830) + img("w_sheet_main", 112, 92, 1286, 734)
    for x in (92, 1418):
        b += nail(x, 78) + nail(x, 840)
    b += at(770, 700, 540, 74, "border-radius:50%;background:rgba(90,58,24,.32)")
    b += img("pip", 885, 172, 420, None, "", "Pip")
    b += at(650, 250, 340, 340, "border-radius:50%;background:radial-gradient(closest-side,rgba(255,160,40,.6),rgba(255,160,40,0))") + img("firefly", 740, 320, 196, None, "", "Firefly")
    b += img("w_lid", 150, 124, 232, 232) + img("p_pip", 172, 146, 188, 188, "border-radius:50%;background:#e9d9b0")
    b += text(410, 124, 78, INK, "Pip", "font-family:'Uncial Antiqua',serif;") + text(412, 222, 40, FADED, "Small, round, windy", "font-style:italic;")
    b += text(412, 276, 40, INK, "Wind", "font-weight:700;") + at(600, 276, 210, None, f"text-align:right;font-size:40px;line-height:1.2;color:{INK};font-weight:700", "30 / 30") + ink_bar(412, 330, 398, "#7f9e45")
    b += text(172, 486, 52, RUST, "What now?", SIGN) + at(172, 552, 330, 3, f"background:{RUST};border-radius:2px;transform:rotate(-.6deg)") + text(172, 570, 40, INK, NUDGE, "", 540)
    b += img("w_board_cmd", 1486, 28, 380, 692, "filter:brightness(.7) saturate(1.1)")
    b += img("w_arm", 1440, 50, 420, 66, "filter:brightness(1.55) saturate(.95)") + hand(1382, 54, .92, "#f6e6bf", INK, "#7f9e45")
    for i, c in enumerate(CMDS):
        b += text(1540, 56 + i * 53, 42, INK if i == 0 else "#dcb88a" if c == "Save" else CREAM, c, SIGN + ("font-weight:700;" if i == 0 else CARVED + ("opacity:.8;" if c == "Save" else "")))
    b += rope(1566, 716, 26) + rope(1786, 716, 26) + img("w_board_small", 1486, 736, 380, 138, "filter:brightness(.7) saturate(1.1)")
    for y, k, v in ((750, "Time", "0:18"), (804, "Pebbles", "42")):
        b += text(1524, y, 42, "#f3d49a", k, SIGN + CARVED) + at(1650, y, 180, None, f"text-align:right;font-size:42px;line-height:1.2;color:{CREAM};{SIGN}{CARVED}", v)
    b += img("w_plate_help", 1190, 890, 676, 84, "filter:brightness(.7) saturate(1.1)") + at(1190, 902, 676, None, f"text-align:center;font-family:'Uncial Antiqua',serif;font-size:44px;line-height:1.2;color:{CREAM};{CARVED}", "The Divide") + nail(1222, 932) + nail(1834, 932)
    return b + keys(CREAM, "#f1e2bb", INK, 1470, 992, CARVED)


def b_talk():
    b = img("bg_talk", 0, 0, 1920, 1080)
    b += img("w_sheet_talk", 270, 730, 1470, 320)
    b += img("w_lid", 120, 700, 356, 356) + img("p_tad", 152, 732, 292, 292, "border-radius:50%;object-fit:cover", "Tad")
    b += img("w_plate_name", 440, 684, 270, 84, "transform:rotate(-2deg);filter:brightness(.7) saturate(1.1)") + at(440, 694, 270, None, f"text-align:center;font-size:52px;line-height:1.2;color:{CREAM};transform:rotate(-2deg);{SIGN}{CARVED}", "Tad") + nail(466, 730) + nail(684, 722)
    b += text(520, 786, 46, INK, SAYS, "", 1140)
    b += hand(520, 904, .95, "#f6e6bf", INK, "#7f9e45") + text(624, 902, 46, RUST, "Yes please!", "font-weight:700;") + at(624, 956, 222, 4, f"background:{RUST};border-radius:3px;transform:rotate(-.8deg)")
    b += text(624, 966, 46, FADED, "Not today")
    return b


def b_fight():
    b = img("bg_fight", 0, 0, 1920, 1080)
    b += rope(620, 0, 30) + rope(1290, 0, 30) + img("w_plate_help", 480, 20, 960, 88, "filter:brightness(.7) saturate(1.1)") + at(480, 36, 960, None, f"text-align:center;font-size:42px;line-height:1.2;color:{CREAM};{SIGN}{CARVED}", "Headbutt. Reliable.")
    b += img("w_board_fight", 40, 680, 370, 376, "filter:brightness(.7) saturate(1.1)")
    b += img("w_arm", 26, 696, 390, 66, "filter:brightness(1.55) saturate(.95);transform:scaleX(-1)") + hand(12, 700, .92, "#f6e6bf", INK, "#7f9e45")
    for i, c in enumerate(FIGHT):
        off = c == "Feed Firefly"
        b += text(112, 702 + i * 56, 44, INK if i == 0 else "#dcb88a" if off else CREAM, c, SIGN + ("font-weight:700;" if i == 0 else CARVED + ("opacity:.8;" if off else "")))
    b += img("w_board_party", 770, 772, 1130, 288) + img("w_sheet_party", 796, 792, 1078, 246)
    for x in (788, 1882):
        b += nail(x, 798) + nail(x, 1034)
    def cell(x, y, label, value, w, colour, full=1.0):
        head = text(x, y, 34, FADED, label, "font-weight:700;") + (at(x, y - 5, w, None, f"text-align:right;font-size:42px;line-height:1.2;color:{INK};font-weight:700", value) if value else "")
        return head + ink_bar(x, y + 48, w, colour, full)
    b += text(836, 812, 52, RUST, "Pip", SIGN)
    b += cell(1010, 816, "HP", "72/72", 210, "#4f8fb8") + cell(1246, 816, "FP", "30/30", 200, "#7f9e45") + cell(1472, 816, "Limit", "", 160, "#c0442c", 0) + cell(1658, 816, "Time", "", 176, "#dd9a2e")
    b += text(836, 926, 52, INK, "Firefly", SIGN)
    b += cell(1010, 930, "Light", "40/40", 436, "#e88a24") + cell(1658, 930, "Time", "", 176, "#dd9a2e", .7)
    return b


# --- Look 3, Puff: no windows at all; the picked thing sits in one of Pip's clouds -------------------------------

C_FONTS = "family=Fredoka:wght@500;600;700&amp;family=Nunito:wght@700;800"
C_ROOT = "background:#0e4a50;font-family:Fredoka,sans-serif;font-weight:500;"
POND, CR, LEAF, CORAL, SUN = "#0b3d44", "#fff8e4", "#b9e04f", "#ff8a63", "#ffd04a"


def puff(x, y, w, h, colour=LEAF, inner="", turn=0):
    """A fart cloud `w` by `h`, words in the middle."""
    n = max(3, round(w / 74))
    r = h * .36
    dots = "".join(f'<circle cx="{r + (w - 2 * r) * i / (n - 1):.0f}" cy="{h * (.36 if i % 2 else .42) if row == 0 else h * (.64 if i % 2 else .58):.0f}" r="{r * (1 if (i + row) % 2 else .86):.0f}"/>' for row in (0, 1) for i in range(n))
    shape = f'<g>{dots}<rect x="{r:.0f}" y="{h * .25:.0f}" width="{w - 2 * r:.0f}" height="{h * .5:.0f}"/></g>'
    svg = f'<svg aria-hidden="true" width="{w}" height="{h}" viewBox="0 0 {w} {h}" style="position:absolute;left:0;top:0;overflow:visible"><g fill="{POND}" stroke="{POND}" stroke-width="12" stroke-linejoin="round" transform="translate(0 5)">{shape}</g><g fill="{colour}">{shape}</g></svg>'
    return at(x, y, w, h, f"transform:rotate({turn}deg)", svg + f'<div style="position:absolute;left:0;top:0;width:{w}px;height:{h}px;display:flex;align-items:center;justify-content:center;color:{POND};font-weight:700">{inner}</div>')


def pill(x, y, w, h, words, size, colour=CR, ink=POND, css="", align="center"):
    return at(x, y, w, h, f"border-radius:{h / 2}px;background:{colour};color:{ink};font-size:{size}px;font-weight:600;display:flex;align-items:center;justify-content:{align};box-shadow:0 7px 0 rgba(11,61,68,.85);{css}", words)


def c_pause():
    b = img("bg_pause", 0, 0, 1920, 1080, "filter:saturate(1.1)")
    b += '<svg aria-hidden="true" width="1920" height="1080" viewBox="0 0 1920 1080" style="position:absolute;left:0;top:0"><path d="M0 0 H1920 V1080 H0Z" fill="#0e4a50" opacity=".55"/><path d="M0 0 L1250 0 Q1440 330 1290 640 Q1190 860 1330 1080 L0 1080Z" fill="#15747a"/><path d="M0 0 L1180 0 Q1370 330 1220 640 Q1120 860 1250 1080 L0 1080Z" fill="#1c8f8d"/><g transform="translate(820 850)"><ellipse rx="400" ry="112" cy="18" fill="#0b3d44" opacity=".5"/><path d="M0 0 L330 -62 A400 108 0 1 1 250 -84Z" fill="#7fbf45"/><path d="M0 0 L-330 -40 M0 0 L-250 62 M0 0 L20 100 M0 0 L270 66 M0 0 L-60 -96" stroke="#5f9f36" stroke-width="7" stroke-linecap="round"/></g><circle cx="120" cy="980" r="190" fill="#15747a"/><circle cx="60" cy="1040" r="150" fill="#7fbf45"/></svg>'
    b += img("pip", 545, 122, 560, None, "", "Pip")
    b += at(1010, 250, 330, 330, "border-radius:50%;background:radial-gradient(closest-side,rgba(255,200,80,.75),rgba(255,200,80,0))") + img("firefly", 1070, 310, 210, None, "transform:scaleX(-1)", "Firefly")
    b += text(76, 40, 168, CR, "Pip", "font-weight:700;line-height:1;text-shadow:0 9px 0 #0b3d44;")
    b += pill(80, 224, 420, 62, "Small, round, windy", 38, CORAL, POND, "transform:rotate(-2deg)")
    b += text(84, 326, 44, CR, "Wind", "font-weight:600;") + at(300, 326, 200, None, f"text-align:right;font-size:44px;line-height:1.2;font-weight:600;color:{CR}", "30/30")
    b += bar(80, 386, 420, 44, LEAF, POND, 1, f"border:7px solid {POND}")
    b += at(76, 520, 470, None, f"background:{CR};border-radius:44px;padding:26px 34px 30px;color:{POND};box-shadow:0 9px 0 #0b3d44", f'<div style="font-size:44px;font-weight:700;color:#b63d1c;line-height:1.2">What now?</div><div style="font-family:Nunito,sans-serif;font-weight:700;font-size:35px;line-height:1.28;margin-top:6px">{NUDGE}</div>')
    b += puff(1330, 24, 480, 130, LEAF, '<span style="font-size:68px">Items</span>', -3)
    lean = [0, 0, 14, 22, 24, 20, 10, -4, -20, -34, -44, -50]
    for i, c in enumerate(CMDS[1:], 1):
        off = c == "Save"
        b += text(1440 + lean[i], 160 + (i - 1) * 66, 50, "#bcd3cc" if off else CR, c, "font-weight:600;text-shadow:0 4px 0 #0b3d44,0 0 14px rgba(11,61,68,.8);")
    b += pill(1330, 920, 250, 68, "0:18 played", 36) + pill(1600, 920, 270, 68, "42 pebbles", 36, SUN)
    b += pill(690, 975, 330, 76, "The Divide", 44, CORAL)
    return b + keys(CR, CR, POND, 1470, 1006, "font-weight:600;text-shadow:0 3px 0 #0b3d44;")


def c_talk():
    b = img("bg_talk", 0, 0, 1920, 1080)
    b += '<svg aria-hidden="true" width="1920" height="1080" viewBox="0 0 1920 1080" style="position:absolute;left:0;top:0"><g stroke-linejoin="round"><path id="bub" d="M330 706 Q960 676 1610 704 Q1740 712 1742 850 Q1744 990 1610 998 Q960 1022 420 1000 Q290 992 286 860 Q284 772 300 740 Q262 640 214 520 Q300 620 372 704Z" fill="#0b3d44" stroke="#0b3d44" stroke-width="16" transform="translate(0 8)"/><path d="M330 706 Q960 676 1610 704 Q1740 712 1742 850 Q1744 990 1610 998 Q960 1022 420 1000 Q290 992 286 860 Q284 772 300 740 Q262 640 214 520 Q300 620 372 704Z" fill="#fff8e4"/></g></svg>'
    b += at(150, 724, 300, 300, f"border-radius:50%;background:{SUN};border:10px solid {POND};overflow:hidden", f'<img src="{urls["p_tad"]}" alt="Tad" style="width:100%;height:100%;object-fit:cover;display:block">')
    b += pill(440, 656, 200, 78, "Tad", 50, CORAL, POND, "transform:rotate(-3deg)")
    b += text(490, 762, 46, POND, SAYS, "font-family:Nunito,sans-serif;font-weight:700;line-height:1.3;", 1170)
    b += puff(1010, 906, 400, 126, LEAF, '<span style="font-size:52px">Yes please!</span>', -2) + pill(1440, 932, 290, 78, "Not today", 42, "#e3ecd9")
    return b


def c_fight():
    b = img("bg_fight", 0, 0, 1920, 1080)
    b += pill(590, 30, 740, 78, "Headbutt. Reliable.", 42)
    for x, y in ((340, 440), (606, 396), (850, 358)):
        b += bar(x, y, 180, 30, CORAL, POND, 1, f"border:6px solid {POND}")
    b += at(1606, 480, 260, 336, f"background:{POND};border-radius:56px")
    b += puff(1584, 420, 296, 120, LEAF, '<span style="font-size:58px">Bonk</span>', -3)
    for i, c in enumerate(FIGHT[1:], 1):
        off = c == "Feed Firefly"
        b += at(1606, 490 + i * 52, 260, None, f"text-align:center;font-size:40px;line-height:1.2;font-weight:600;color:{'#8fb3ad' if off else CR}", c)
    def card(x, w, who, colour, body):
        return at(x, 846, w, 196, f"background:{POND};border-radius:60px") + at(x - 34, 830, 212, 212, f"border-radius:50%;background:{colour};border:10px solid {POND};overflow:hidden", f'<img src="{urls["p_" + who]}" alt="{who.title()}" style="width:100%;height:100%;object-fit:cover;display:block">') + body
    def row(x, y, w, label, value, colour, full=1.0, h=26):
        return text(x, y, 34, "#bfe3da", label, "font-weight:600;") + at(x, y - 4, w, None, f"text-align:right;font-size:40px;line-height:1.2;font-weight:700;color:{CR}", value) + bar(x, y + 46, w, h, colour, "#062a30", full)
    b += card(94, 986, "pip", "#ffc7a3", row(274, 862, 350, "HP", "72/72", CORAL) + row(664, 862, 350, "FP", "30/30", LEAF) + text(274, 962, 34, "#bfe3da", "Time", "font-weight:600;") + bar(370, 972, 254, 24, SUN, "#062a30", 1) + text(664, 962, 34, "#bfe3da", "Limit", "font-weight:600;") + bar(764, 972, 250, 24, "#ff5d7e", "#062a30", 0))
    b += card(1170, 690, "firefly", "#ffb347", row(1374, 862, 430, "Light", "40/40", "#ff9f36") + text(1374, 962, 34, "#bfe3da", "Time", "font-weight:600;") + bar(1470, 972, 334, 24, SUN, "#062a30", .7))
    return b


# --- Round two, glass and wood married: 4 Lantern window (blue glass in wooden frames, notes on paper) -------------

D_FONTS = "family=Alegreya:wght@500;700&amp;family=Alegreya+Sans:wght@500;700&amp;family=Macondo&amp;family=Uncial+Antiqua"
D_ROOT = "background:#141a36;font-family:'Alegreya Sans',sans-serif;font-weight:500;"
READ = "font-family:Alegreya,serif;"


def pane(name, x, y, w, h, t=46):
    """A sheet of blue glass, lit from the top left, in a wooden frame."""
    glass = at(x + t * .6, y + t * .6, w - t * 1.2, h - t * 1.2, "background:linear-gradient(118deg,rgba(150,205,255,.2) 0 16%,rgba(150,205,255,.05) 16.2% 21%,rgba(150,205,255,.14) 21.2% 25%,rgba(0,0,0,0) 25.2%),linear-gradient(168deg,rgba(48,86,160,.86),rgba(22,38,98,.91) 48%,rgba(11,17,56,.95));backdrop-filter:blur(14px)")
    shade = at(x + t, y + t, w - 2 * t, h - 2 * t, "box-shadow:inset 0 10px 18px rgba(4,8,30,.65),inset 8px 0 14px rgba(4,8,30,.4)")
    return glass + shade + img("f_" + name, x, y, w, h)


def lit(x, y, w, h, turn=False):
    """The picked row: a signpost arm with the lamp on it, and the glove."""
    arm = img("w_arm", x, y, w, h, "filter:brightness(1.55) saturate(.95) drop-shadow(0 0 16px rgba(255,180,70,.75))" + (";transform:scaleX(-1)" if turn else ""))
    return arm


def d_cell(x, y, label, value, w, colour, full=1.0, h=20):
    head = text(x, y, 34, A_SKY, label, SH) + (at(x, y - 5, w, None, f"text-align:right;font-size:42px;line-height:1.2;color:{A_INK};font-weight:700;{SH}", value) if value else "")
    return head + bar(x, y + 48, w, h, colour, "rgba(5,10,36,.8)", full, f"border:3px solid {INK};box-shadow:0 0 0 2px #b07a45", 7)


HP, FP, LIMIT, TIME, LIGHT = "linear-gradient(#a5e4ff,#3f8ae0)", "linear-gradient(#dcf58c,#86bd3c)", "linear-gradient(#ffb3b3,#dc4a62)", "linear-gradient(#ffe9a6,#f0b040)", "linear-gradient(#fff0a6,#ff9f36)"


def pip_and_firefly():
    return (at(770, 676, 600, 110, "border-radius:50%;background:radial-gradient(closest-side,rgba(255,196,96,.5),rgba(255,196,96,0))") + at(640, 200, 440, 440, "border-radius:50%;background:radial-gradient(closest-side,rgba(255,150,40,.55),rgba(255,150,40,0))")
            + img("pip", 895, 150, 420, None, "filter:drop-shadow(0 12px 12px rgba(4,8,30,.5))", "Pip") + img("firefly", 750, 318, 200, None, "", "Firefly"))


def note():
    """What to do next, on a scrap of paper."""
    return (img("w_note", 118, 516, 640, 292, "transform:rotate(-1.4deg);filter:drop-shadow(0 8px 10px rgba(4,8,30,.5))") + nail(436, 536)
            + at(118, 516, 640, 292, "transform:rotate(-1.4deg)", text(46, 28, 48, RUST, "What now?", SIGN) + text(46, 86, 37, INK, NUDGE, READ + "line-height:1.16;", 572)))


def commands(rows, x, y, step, size, dim, glass=True):
    b = ""
    for i, c in enumerate(rows):
        off = c in ("Save", "Feed Firefly")
        style = f"{READ}font-weight:700;" if i == 0 else SH + ("opacity:.8;" if off else "")
        b += text(x, y + i * step, size, INK if i == 0 else dim if off else A_INK, c, style)
    return b


def d_pause():
    b = img("bg_pause", 0, 0, 1920, 1080, "filter:brightness(.66) saturate(.85)")
    b += rope(190, 0, 54) + rope(1300, 0, 54) + rope(1566, 0, 40) + rope(1786, 0, 40)
    b += pane("main", 60, 44, 1390, 806) + pip_and_firefly()
    b += img("w_lid", 128, 108, 232, 232) + img("p_pip", 150, 130, 188, 188, "border-radius:50%;background:#2c4a92")
    b += text(392, 106, 80, A_GOLD, "Pip", f"font-family:'Uncial Antiqua',serif;{SH}") + text(394, 206, 38, "#c3cce6", "Small, round, windy", SH)
    b += d_cell(394, 262, "Wind", "30 / 30", 380, FP) + note()
    b += pane("cmd", 1480, 28, 390, 700) + lit(1444, 56, 408, 62) + hand(1386, 58, .92, "#fffaf0", INK, "#e9b45c")
    b += commands(CMDS, 1548, 60, 51.5, 41, A_DIM)
    b += rope(1566, 722, 24) + rope(1786, 722, 24) + pane("small", 1480, 740, 390, 150, 34)
    for y, k, v in ((770, "Time", "0:18"), (816, "Pebbles", "42")):
        b += text(1536, y, 38, A_SKY, k, SH) + at(1650, y, 164, None, f"text-align:right;font-size:38px;line-height:1.2;font-weight:700;color:{A_INK};{SH}", v)
    b += img("w_plate_help", 1190, 904, 676, 78, "filter:brightness(.72) saturate(1.1)") + at(1190, 914, 676, None, f"text-align:center;font-family:'Uncial Antiqua',serif;font-size:42px;line-height:1.2;color:{CREAM};{CARVED}", "The Divide") + nail(1222, 943) + nail(1834, 943)
    return b + keys(A_INK, "#f1e2bb", INK, 1470, 996, SH)


def name_plate(x, y, words, tint="filter:brightness(.72) saturate(1.1)"):
    return img("w_plate_name", x, y, 270, 84, f"transform:rotate(-2deg);{tint}") + at(x, y + 10, 270, None, f"text-align:center;font-size:52px;line-height:1.2;color:{CREAM};transform:rotate(-2deg);{SIGN}{CARVED}", words) + nail(x + 26, y + 46) + nail(x + 244, y + 38)


def d_talk():
    b = img("bg_talk", 0, 0, 1920, 1080)
    b += pane("talk", 250, 718, 1500, 326) + img("w_lid", 104, 694, 356, 356, "filter:drop-shadow(0 8px 10px rgba(4,8,30,.5))") + img("p_tad", 136, 726, 292, 292, "border-radius:50%;object-fit:cover", "Tad")
    b += name_plate(430, 676, "Tad") + text(506, 764, 46, A_INK, SAYS, READ + SH, 1160)
    b += lit(520, 878, 400, 62, True) + hand(478, 880, .92, "#fffaf0", INK, "#e9b45c")
    b += text(584, 878, 46, INK, "Yes please!", READ + "font-weight:700;") + text(584, 938, 46, A_DIM, "Not today", READ + SH)
    return b


def d_fight():
    b = img("bg_fight", 0, 0, 1920, 1080)
    b += rope(620, 0, 30) + rope(1290, 0, 30) + img("w_plate_help", 480, 20, 960, 88, "filter:brightness(.72) saturate(1.1)") + at(480, 38, 960, None, f"text-align:center;font-size:40px;line-height:1.2;color:{CREAM};{READ}{CARVED}", "Headbutt. Reliable.")
    b += pane("fight", 40, 664, 390, 392) + lit(48, 694, 390, 62, True) + hand(14, 696, .92, "#fffaf0", INK, "#e9b45c") + commands(FIGHT, 122, 697, 53, 42, A_DIM)
    b += pane("party", 766, 768, 1130, 292)
    b += text(832, 816, 52, A_GOLD, "Pip", SIGN + SH) + text(832, 926, 52, A_INK, "Firefly", SIGN + SH)
    b += d_cell(1010, 820, "HP", "72/72", 206, HP) + d_cell(1242, 820, "FP", "30/30", 196, FP) + d_cell(1466, 820, "Limit", "", 156, LIMIT, 0) + d_cell(1650, 820, "Time", "", 170, TIME)
    b += d_cell(1010, 930, "Light", "40/40", 428, LIGHT) + d_cell(1650, 930, "Time", "", 170, TIME, .7)
    return b


# --- Round two: 5 Night planks (the map's boards stained blue, brass edges, talk on paper) ------------------------

def planks(name, x, y, w, h):
    return img("n_" + name, x, y, w, h, "filter:brightness(.74) saturate(.95) drop-shadow(0 10px 14px rgba(4,8,30,.45))") + at(x + 16, y + 16, w - 32, h - 32, "border:4px solid #d9ab62;border-radius:10px;box-shadow:0 0 0 2px rgba(10,14,40,.8),inset 0 0 0 2px rgba(10,14,40,.8)")


def e_pause():
    b = img("bg_pause", 0, 0, 1920, 1080, "filter:brightness(.66) saturate(.85)")
    b += rope(190, 0, 54) + rope(1300, 0, 54) + rope(1566, 0, 40) + rope(1786, 0, 40)
    b += planks("main", 60, 44, 1390, 806) + pip_and_firefly()
    b += img("w_lid", 116, 98, 232, 232) + img("p_pip", 138, 120, 188, 188, "border-radius:50%;background:#e9d9b0")
    b += text(382, 98, 80, A_GOLD, "Pip", f"font-family:'Uncial Antiqua',serif;{SH}") + text(384, 198, 38, "#d3daee", "Small, round, windy", SH)
    b += d_cell(384, 254, "Wind", "30 / 30", 390, FP) + note()
    b += planks("cmd", 1480, 28, 390, 700) + lit(1444, 56, 416, 62) + hand(1386, 58, .92, "#fffaf0", INK, "#e9b45c")
    b += commands(CMDS, 1548, 60, 51.5, 43, "#a9b4d6").replace("'Alegreya Sans'", "Alegreya")
    b += rope(1566, 722, 24) + rope(1786, 722, 24) + planks("small", 1480, 740, 390, 150)
    for y, k, v in ((768, "Time", "0:18"), (814, "Pebbles", "42")):
        b += text(1520, y, 38, A_GOLD, k, SH) + at(1650, y, 180, None, f"text-align:right;font-size:38px;line-height:1.2;font-weight:700;color:{A_INK};{SH}", v)
    b += img("w_plate_help", 1190, 904, 676, 78, "filter:brightness(.72) saturate(1.1)") + at(1190, 914, 676, None, f"text-align:center;font-family:'Uncial Antiqua',serif;font-size:42px;line-height:1.2;color:{CREAM};{CARVED}", "The Divide") + nail(1222, 943) + nail(1834, 943)
    return b + keys(A_INK, "#f1e2bb", INK, 1470, 996, SH)


def e_talk():
    b = img("bg_talk", 0, 0, 1920, 1080)
    b += img("n_talk", 250, 718, 1500, 326, "filter:brightness(.74) drop-shadow(0 10px 14px rgba(4,8,30,.45))") + img("w_sheet", 284, 748, 1432, 264)
    for x, y in ((1722, 744), (1722, 1018)):
        b += nail(x, y)
    b += img("w_lid", 104, 694, 356, 356) + img("p_tad", 136, 726, 292, 292, "border-radius:50%;object-fit:cover", "Tad")
    b += img("n_small", 430, 674, 270, 86, "transform:rotate(-2deg);filter:brightness(.8)") + at(430, 685, 270, None, f"text-align:center;font-size:52px;line-height:1.2;color:{A_GOLD};transform:rotate(-2deg);{SIGN}{SH}", "Tad") + nail(456, 722) + nail(674, 713)
    b += text(510, 766, 46, INK, SAYS, READ, 1160)
    b += hand(510, 882, .95, "#fffaf0", INK, "#3a5cae") + text(614, 878, 46, "#24408c", "Yes please!", READ + "font-weight:700;") + at(614, 930, 222, 4, "background:#24408c;border-radius:3px;transform:rotate(-.8deg)")
    return b + text(614, 932, 46, FADED, "Not today", READ)


def e_fight():
    b = img("bg_fight", 0, 0, 1920, 1080)
    b += rope(620, 0, 30) + rope(1290, 0, 30) + img("w_plate_help", 480, 20, 960, 88, "filter:brightness(.72) saturate(1.1)") + at(480, 38, 960, None, f"text-align:center;font-size:40px;line-height:1.2;color:{CREAM};{READ}{CARVED}", "Headbutt. Reliable.")
    b += planks("fight", 40, 664, 390, 392) + lit(30, 690, 408, 62, True) + hand(4, 692, .92, "#fffaf0", INK, "#e9b45c") + commands(FIGHT, 112, 693, 54, 43, A_DIM)
    b += planks("party", 766, 768, 1130, 292)
    b += text(812, 808, 52, A_GOLD, "Pip", SIGN + SH) + text(812, 926, 52, A_INK, "Firefly", SIGN + SH)
    b += d_cell(1000, 812, "HP", "72/72", 210, HP) + d_cell(1238, 812, "FP", "30/30", 200, FP) + d_cell(1466, 812, "Limit", "", 160, LIMIT, 0) + d_cell(1654, 812, "Time", "", 184, TIME)
    b += d_cell(1000, 930, "Light", "40/40", 438, LIGHT) + d_cell(1654, 930, "Time", "", 184, TIME, .7)
    return b


out.mkdir(parents=True, exist_ok=True)
full = lambda n: f'<img src="{urls[n]}" alt="The game today" style="display:block;width:1920px;height:1080px">'
COLS = [("Today", "Today", [full("today_pause"), full("today_talk"), full("today_fight")], "", ""),
        ("LanternGlass", "1 Lantern glass", [a_pause(), a_talk(), a_fight()], A_FONTS, A_ROOT),
        ("WoodAndPaper", "2 Wood and paper", [b_pause(), b_talk(), b_fight()], B_FONTS, B_ROOT),
        ("Puff", "3 Puff", [c_pause(), c_talk(), c_fight()], C_FONTS, C_ROOT),
        ("LanternWindow", "4 Lantern window", [d_pause(), d_talk(), d_fight()], D_FONTS, D_ROOT),
        ("NightPlanks", "5 Night planks", [e_pause(), e_talk(), e_fight()], D_FONTS, D_ROOT)]
boards, notes = {}, {}
for c, (stem, title, screens, fonts, root) in enumerate(COLS):
    notes[f"t{c}"] = {"x": c * 2000, "y": -260, "text": title, "kind": "title1", "maxW": 1920}
    for r, (screen, body) in enumerate(zip(["Pause", "Talk", "Fight"], screens)):
        name = "Main" if (c, r) == (1, 0) else stem + screen
        page(name, f"{title}, {screen.lower()}", fonts, root, body)
        boards[name + ".dc.html"] = {"x": c * 2000, "y": r * 1200, "w": 1920, "h": 1080, "title": f"{title}: {['pause menu', 'talking', 'fight'][r]}"}
(out / "canvas.json").write_text(json.dumps({"v": 3, "createdOnFiles": {"v": 1, "at": "2026-12-29T16:20:00Z"}, "title": "Pip FF7 menu looks", "launch": {"view": "canvas"}, "pages": [], "boards": boards, "order": list(boards), "notes": notes, "designSystems": []}))
