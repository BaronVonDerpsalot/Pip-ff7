"""Run by build_apk.sh on its throwaway copy: adds an "Android" preset holding what "Windows Desktop" holds."""
import re
from pathlib import Path

path = Path("export_presets.cfg")
text = path.read_text(encoding="utf-8")
blocks = re.split(r"(?=^\[preset\.\d+\]$)", text, flags=re.M)
windows = next(b for b in blocks if '\nname="Windows Desktop"' in b)


def line(key):
    return re.search(rf"^{key}=.*$", windows, re.M).group(0)


number = sum(1 for b in blocks if b.startswith("[preset."))
path.write_text(text.rstrip() + f"""

[preset.{number}]

name="Android"
platform="Android"
runnable=true
dedicated_server=false
{line("custom_features")}
export_filter="all_resources"
{line("include_filter")}
{line("exclude_filter")}
export_path=""

[preset.{number}.options]

gradle_build/use_gradle_build=false
architectures/armeabi-v7a=true
architectures/arm64-v8a=true
package/unique_name="com.pipster.pipff7test"
package/name="Pip FF7 test"
screen/immersive_mode=true
""", encoding="utf-8")
