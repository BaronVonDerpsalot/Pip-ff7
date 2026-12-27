"""Run by build_apk.sh on its throwaway copy: adds an "Android" preset holding what "Windows Desktop" holds.
With "gift" as the argument it is Christine's copy: debug tools off and her own app name.
With "kart" it is the kart test drive, an app of its own.
With "only <id> <name>" it is one scene as an app of its own, with the debug tools off, since what they open isn't in it."""
import re
import sys
import time
from pathlib import Path

path = Path("export_presets.cfg")
text = path.read_text(encoding="utf-8")
blocks = re.split(r"(?=^\[preset\.\d+\]$)", text, flags=re.M)
windows = next(b for b in blocks if '\nname="Windows Desktop"' in b)


def line(key):
    return re.search(rf"^{key}=.*$", windows, re.M).group(0)


gift = sys.argv[1:] == ["gift"]
kart = sys.argv[1:] == ["kart"]
app, title = ("pipff7", "Pip FF7") if gift else ("pipff7kart", "Pip kart test") if kart else ("pipff7test", "Pip FF7 test")
only = sys.argv[1:2] == ["only"]
if only:
    app, title = sys.argv[2:4]
features = 'custom_features="christmas,gift"' if gift or only else line("custom_features")
include = line("include_filter")[:-1] + ', seed_save/*"'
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
{line("exclude_filter")}
export_path=""

[preset.{number}.options]

gradle_build/use_gradle_build=false
architectures/armeabi-v7a=true
architectures/arm64-v8a=true
package/unique_name="com.pipster.{app}"
package/name="{title}"
version/code={time.strftime("%y%m%d%H", time.gmtime())}
version/name="{time.strftime("%Y-%m-%d", time.gmtime())}"
permissions/internet=true
screen/immersive_mode=true
""", encoding="utf-8")
