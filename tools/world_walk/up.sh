U=https://$(cat pod_id)-8188.proxy.runpod.net
for n in "$@"; do (ffmpeg -v error -y -i clips/still_${n}_5.png -vf scale=1024:576:flags=lanczos walk_still_$n.png; curl -s -A pip/1 -F image=@walk_still_$n.png -F overwrite=true $U/upload/image >/dev/null) & done; wait
