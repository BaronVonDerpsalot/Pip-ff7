"""The rough picture of the cousins' new clothes, drawn over their real bodies. python3 sketch.py bare.png out.html"""
import base64, io, math, sys
from PIL import Image
im = Image.open(sys.argv[1]).convert("RGBA")
bg = im.getpixel((2, 2))
im.putdata([(0, 0, 0, 0) if sum(abs(a - b) for a, b in zip(p[:3], bg[:3])) < 14 else p for p in im.getdata()])
def b64(box):
    f = io.BytesIO(); im.crop(box).save(f, "PNG"); return base64.b64encode(f.getvalue()).decode()
DUKE, LADY = b64((100, 340, 440, 880)), b64((680, 490, 1040, 880))
INK = "#3a2418"

def p(d, fill, w=4, extra=""):
    return f'<path d="{d}" fill="{fill}" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round" {extra}/>'
def line(d, col=INK, w=3, extra=""):
    return f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w}" stroke-linecap="round" {extra}/>'
def crown(x, y, w, h):
    n = 6; d = f"M{x-w} {y}"
    for i in range(n):
        d += f" L{x-w*1.12+2.24*w*i/n+w*.18} {y-h} L{x-w+2*w*(i+1)/n} {y-h*.35 if i<n-1 else y}"
    return p(d + " Z", "#a9b65c", 3)
def leaf(x, y, s, col, turn=0):   # a mango shape, for printed cloth
    return f'<path transform="translate({x} {y}) rotate({turn}) scale({s})" d="M0 9 C-9 6 -8 -6 1 -10 C4 -12 8 -9 5 -7 C10 0 8 9 0 9 Z" fill="{col}"/>'

def duke(c, d, lining, grand=True):
    hat_top = 60 if grand else 180
    o = ""
    # the back of the collar and the coat's tails, behind him
    o += p("M196 548 C168 500 160 452 172 418 C215 440 330 440 372 418 C386 456 376 505 350 548 Z", d)
    o += p("M214 690 C196 760 182 800 176 826 C220 812 330 812 372 826 C366 780 350 740 334 690 Z", d)
    o += f'<image href="data:image/png;base64,{DUKE}" x="100" y="340"/>'
    # waistcoat
    o += p("M216 545 C210 620 214 680 232 742 L272 764 L314 742 C334 690 338 610 334 545 Z", lining)
    o += "".join(f'<circle cx="{274+i%2}" cy="{622+i*27}" r="6.5" fill="#e0b64a" stroke="{INK}" stroke-width="2.5"/>' for i in range(5))
    o += line("M238 704 C248 710 258 711 264 708 M288 708 C298 711 308 709 316 702", INK, 2.5)
    # coat fronts, cut away
    o += p("M204 530 C186 560 180 640 190 700 C190 750 178 790 168 824 C196 834 226 830 236 822 C240 760 232 700 224 650 C218 610 222 570 234 548 Z", c)
    o += p("M344 530 C366 560 372 640 360 700 C360 750 370 790 382 824 C354 834 322 830 312 822 C308 760 318 700 326 650 C332 610 328 570 316 548 Z", c)
    o += line("M196 815 C208 820 220 819 229 813 M320 813 C332 819 346 820 368 814", "#e0b64a", 5)
    o += line("M227 652 C236 700 242 760 236 815 M323 652 C314 700 308 760 313 815", "#e0b64a", 5)
    # sleeves with great turned-back cuffs and lace
    o += p("M206 528 C182 548 172 610 172 668 L214 672 C216 620 222 580 226 552 Z", c)
    o += p("M346 528 C376 548 392 610 394 662 L350 668 C346 620 340 580 334 552 Z", c)
    for x, t in ((192, -2), (372, 4)):
        o += f'<g transform="translate({x} 676) rotate({t})">' + p("M-25 14 L-27 34 L-18 27 L-11 37 L-3 28 L5 37 L12 27 L21 35 L25 14 Z", "#fbf4e0", 2.5) + p("M-29 -22 L29 -22 L25 18 L-25 18 Z", d) + f'<circle cx="-13" cy="-3" r="5" fill="#e0b64a" stroke="{INK}" stroke-width="2"/><circle cx="6" cy="-3" r="5" fill="#e0b64a" stroke="{INK}" stroke-width="2"/></g>'
    # stiff collar wings and the lace at his throat
    o += p("M204 532 C178 502 168 458 174 420 C192 452 200 500 246 546 Z", c) + p("M346 532 C374 502 380 458 372 420 C356 452 346 500 302 546 Z", c)
    o += p("M246 532 C236 556 240 572 234 584 L248 578 L254 594 L264 582 L274 600 L284 582 L295 594 L300 578 L314 584 C308 570 312 552 302 532 Z", "#fbf4e0", 3)
    o += p("M252 530 C250 546 256 556 252 566 L264 560 L274 572 L285 560 L297 566 C292 554 298 546 296 530 Z", "#fbf4e0", 3)
    # hat
    if grand:
        o += line("M322 340 C372 300 392 220 372 150", INK, 3)
        o += p("M322 342 C336 290 340 200 366 138 C396 150 404 220 386 268 C372 306 346 332 322 342 Z", "#fbf4e0", 3) + line("M324 340 C348 290 362 220 368 160 M352 268 L384 262 M358 236 L392 226 M350 292 L376 290 M349 252 L340 236", "#c9b98e", 2.5)
        o += crown(266, hat_top + 6, 54, 40)
    o += p(f"M214 376 C226 {hat_top+200} 218 {hat_top+80} 210 {hat_top+4} C246 {hat_top-8} 296 {hat_top-6} 326 {hat_top+8} C316 {hat_top+90} 316 {hat_top+200} 330 372 Z", c)
    o += p("M215 338 C250 350 296 350 328 336 L331 374 C296 386 250 386 213 376 Z", d)
    o += p("M176 380 C220 358 326 356 368 376 C350 398 196 400 176 380 Z", c)
    if grand:
        o += f'<circle cx="316" cy="346" r="19" fill="#fbf4e0" stroke="{INK}" stroke-width="3"/><circle cx="316" cy="346" r="12" fill="{d}"/><circle cx="316" cy="346" r="5" fill="#e0b64a"/>'
    return o

def lady(c, d, gold, grand=True):
    o = f'<image href="data:image/png;base64,{LADY}" x="680" y="490"/>'
    # skirt
    o += p("M778 690 C738 740 704 790 690 832 C740 856 990 858 1036 830 C1020 786 984 736 946 690 Z", c)
    for x0, x1 in ((812, 768), (828, 800), (846, 832), (866, 866), (886, 900), (904, 934), (918, 968)):
        o += line(f"M{x0} 706 C{x0} 750 {x1} 790 {x1} 838", d, 4)
    o += line("M694 822 C744 846 986 848 1031 820", gold, 15) + line("M694 822 C744 846 986 848 1031 820", d, 3, 'stroke-dasharray="1 11"') + line("M702 802 C750 824 980 826 1022 800", gold, 3)
    # blouse
    o += p("M782 640 C764 668 768 712 780 728 C830 746 900 746 944 726 C958 700 954 664 936 638 Z", d)
    # short sleeves and bangles
    o += p("M780 634 C756 648 742 680 740 706 C754 714 770 714 782 710 C784 684 790 664 794 650 Z", d) + line("M742 700 C754 707 770 707 781 703", gold, 6)
    o += p("M938 634 C964 648 984 676 988 704 C974 714 956 714 944 710 C942 684 934 664 928 650 Z", d) + line("M987 698 C974 707 958 707 945 703", gold, 6)
    for y in (738, 746, 754):
        o += line(f"M{744+ (y-738)*.6} {y} C754 {y+5} 766 {y+5} 774 {y+1}", gold, 4.5) + line(f"M950 {y} C962 {y+5} 976 {y+5} 990 {y-2}", gold, 4.5)
    # the long end, over her shoulder and down her back
    o += p("M778 724 C820 700 880 664 924 626 C946 628 962 640 968 654 C930 706 870 752 800 776 C782 762 776 742 778 724 Z", c)
    o += line("M783 727 C828 704 888 666 928 630", gold, 7) + line("M803 768 C868 744 926 700 963 654", gold, 7)
    o += line("M792 742 C842 722 900 682 942 638 M798 755 C852 734 910 692 954 646", d, 3)
    o += "".join(leaf(x, y, .8, gold, 50) for x, y in ((822, 733), (856, 715), (889, 692), (920, 665)))
    # frill
    n = 15; d1 = "M770 628"
    for i in range(n + 1):
        a = math.pi * i / n; x = 858 - 104 * math.cos(a); y = 622 + 44 * math.sin(a)
        d1 += f" Q{x-7} {y+14} {x+4} {y+5}"
    o += p(d1 + " C930 640 790 640 770 628 Z", "#fbf4e0", 3)
    for i in range(1, n, 1):
        a = math.pi * i / n; o += line(f"M{858-84*math.cos(a)} {628+20*math.sin(a)} L{858-98*math.cos(a)} {624+40*math.sin(a)}", "#c9b98e", 2)
    # the lampshade
    if grand: o += crown(856, 404, 42, 34)
    o += p("M806 404 C836 396 880 396 908 404 L968 514 C900 536 806 536 748 516 Z", c)
    for x0, x1 in ((830, 800), (856, 858), (884, 914)): o += line(f"M{x0} 402 L{x1} 524", d, 3)
    o += "".join(leaf(x, y, 1.25, gold, t) for x, y, t in ((800, 470, 12), (834, 468, 5), (882, 468, -5), (916, 468, -12)))
    o += line("M806 406 C836 399 880 399 909 406", gold, 8) + line("M752 508 C806 526 904 526 964 506", gold, 9)
    for i in range(17):
        x = 752 + i * 13.2; y = 515 + 15 * math.sin(math.pi * i / 16)
        o += line(f"M{x} {y} L{x} {y+11}", gold, 2.5) + f'<circle cx="{x}" cy="{y+14}" r="4.2" fill="{gold}" stroke="{INK}" stroke-width="1.5"/>'
    return o

def put(s, x, y, k): return f'<g transform="translate({x} {y}) scale({k})">{s}</g>'
def t(x, y, s, size=25, w=600, col=INK, a="middle"): return f'<text x="{x}" y="{y}" font-size="{size}" font-weight="{w}" fill="{col}" text-anchor="{a}">{s}</text>'
def note(x, y, s, x2, y2, a): return t(x, y, s, 20, 500, "#5b4636", a) + line(f"M{x+(-8 if a=='start' else 8)} {y-7} L{x2} {y2}", "#8a7460", 2)
Y = ("#d9a02b", "#8a5a1c", "#f3e6c4"); B = ("#2f4fa8", "#1d2f6b", "#e8b93f")
s = put(duke(*Y), 120, 60, 1) + put(lady(*B), 20, 60, 1)
s += t(390, 72, "The Archduke") + t(880, 72 + 300, "The Duchess")
s += note(540, 160, "reed crown stays on", 458, 126, "start") + note(560, 262, "feather and rosette", 515, 262, "start")
s += note(540, 610, "lace at his throat", 418, 622, "start") + note(210, 600, "stiff collar", 292, 530, "end") + note(210, 690, "waistcoat,", 345, 700, "end") + t(210, 714, "brass buttons", 20, 500, "#5b4636", "end")
s += note(210, 800, "big cuffs", 285, 740, "end") + note(560, 880, "long coat tails", 505, 860, "start")
s += note(1080, 520, "still a lampshade, now", 985, 535, "start") + t(1080, 544, "printed, with a bead fringe", 20, 500, "#5b4636", "start")
s += note(1080, 672, "her frill stays", 965, 690, "start") + note(1080, 740, "a sari over one shoulder", 950, 728, "start") + note(1080, 810, "bangles", 1012, 808, "start") + note(1080, 890, "gold border", 1050, 886, "start")
s += line("M60 965 L1340 965", "#b9c4b2", 3) + t(700, 1008, "Their servants wear a plainer one. Any outfit changes colour with one setting:", 23, 500)
row = [(duke(*Y, False), 0, 1), (duke("#b04a3c", "#6b2a25", "#f3e6c4", False), 1, 1), (duke("#4f8a6a", "#2b5242", "#f0dfae", False), 2, 1)]
for g, i, _ in row: s += put(g, 70 + i * 190, 985, .5)
for i, c in enumerate((B, ("#c8553d", "#7f2c27", "#f0c75a"), ("#2f8f86", "#1b5754", "#f0c75a"))): s += put(lady(*c, False), 330 + i * 215, 985, .5)
open(sys.argv[2], "w").write(f'<body style="margin:0"><svg xmlns="http://www.w3.org/2000/svg" width="1400" height="1440" font-family="Georgia,serif" style="background:#dfe7da">{s}</svg>')
