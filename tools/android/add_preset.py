"""Run by build_apk.sh on its throwaway copy: adds an "Android" preset holding what "Windows Desktop" holds.
With "gift" as the argument it is Christine's copy: debug tools off and her own app name.
With "kart" it is the kart test drive, an app of its own.
With "only <id> <name>" it is one scene as an app of its own, with the debug tools off, since what they open isn't in it."""
import os
import re
import sys
import time
from pathlib import Path

now = time.gmtime()
path = Path("export_presets.cfg")
text = path.read_text(encoding="utf-8")
blocks = re.split(r"(?=^\[preset\.\d+\]$)", text, flags=re.M)
windows = next(b for b in blocks if '\nname="Windows Desktop"' in b)


def line(key):
    return re.search(rf"^{key}=.*$", windows, re.M).group(0)


gift = sys.argv[1:] == ["gift"]
kart = sys.argv[1:] == ["kart"]
app, title = ("pipff7", "Pip FF7") if gift else ("pipff7kart", "Pip kart test") if kart else ("pipff7test", "Pip FF7 test")
# A test copy signed with another key can't go over the one on the phone: PIP_APP and PIP_TITLE make it an app of its own
app, title = os.environ.get("PIP_APP", app), os.environ.get("PIP_TITLE", title)
only = sys.argv[1:2] == ["only"]
if only:
    app, title = sys.argv[2:4]
features = 'custom_features="christmas,gift"' if gift or only else line("custom_features")
include = line("include_filter")[:-1] + ', seed_save/*"'
# slim.py has already picked the files, and Christine's list would leave out some of them (the fights, 2026-12-28)
exclude = 'exclude_filter="tools/*"' if only else line("exclude_filter")
if not gift and not only:   # Tidesend's road fights use a backdrop her list leaves out
    exclude = exclude.replace("assets/combat/backdrops/*, ", "")
number = sum(1 for b in blocks if b.startswith("[preset."))
path.write_text(text.rstrip() + f"""

[preset.{number}]

name="Android"
platform="Android"
runnable=true
dedicated_server=false
{features}
export_filter="all_resources"
{include}
{exclude}
export_path=""

[preset.{number}.options]

gradle_build/use_gradle_build=false
architectures/armeabi-v7a={"false" if os.environ.get("PIP_ARM64_ONLY") else "true"}
architectures/arm64-v8a=true
package/unique_name="com.pipster.{app}"
package/name="{title}"
version/code={int(time.time() // 60)}
version/name="{time.strftime("%Y-%m-%d %H:%M", now)}"
permissions/internet=true
screen/immersive_mode=true
""", encoding="utf-8")
if only:   # the scene can say on screen which build it is
    project = Path("project.godot")
    settings = project.read_text(encoding="utf-8")
    label = f'config/version="{title}, built {now.tm_mday} {time.strftime("%B %H:%M", now)}"'
    settings = re.sub(r"^config/version=.*\n", "", settings, flags=re.M)
    project.write_text(re.sub(r"^(config/name=.*)$", lambda m: m.group(1) + "\n" + label, settings, count=1, flags=re.M), encoding="utf-8")
