#!/bin/bash
# shot.sh name scene args...   (R=renderer, RES)
n=$1; s=$2; shift 2
rm -rf /tmp/shots/$n; cd ${COPY:-/tmp/copy}
VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json HOME=/tmp/home_$n timeout ${T:-110} xvfb-run -a -s "-screen 0 1920x1080x24" /tmp/g/Godot_v4.7.2-stable_linux.x86_64 --path . --rendering-method ${R:-gl_compatibility} --audio-driver Dummy --resolution ${RES:-1280x720} --fixed-fps ${FPS:-15} $s -- out=/tmp/shots/$n "$@" > /tmp/shots/$n.log 2>&1
echo "$n exit $? $(ls /tmp/shots/$n | wc -l) shots"; grep -E "SCENE|ERROR" /tmp/shots/$n.log | sort | uniq -c | head -12
python3 - <<P
from PIL import Image,ImageDraw
import glob
f=sorted(glob.glob('/tmp/shots/$n/*.jpg'))
if f:
    c=4;r=-(-len(f)//c);S=Image.new('RGB',(c*400,r*225))
    for i,p in enumerate(f):
        im=Image.open(p).resize((400,225));ImageDraw.Draw(im).text((4,4),p[-10:-4],fill='red');S.paste(im,(i%c*400,i//c*225))
    S.save('/tmp/shots/$n.jpg',quality=85)
P
