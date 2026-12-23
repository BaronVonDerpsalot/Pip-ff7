Q() { curl -s -X POST https://api.runpod.io/graphql -H "Content-Type: application/json" -H "Authorization: Bearer $RUNPOD_API_KEY" -d "$1"; }
[ -n "$RUNPOD_API_KEY" ] && echo haskey
Q "{\"query\":\"query { pod(input: {podId: \\\"$RUNPOD_POD_ID\\\"}) { id } }\"}"; echo
nohup sh -c 'sleep '${1:-3000}'; while true; do curl -s -X POST https://api.runpod.io/graphql -H "Content-Type: application/json" -H "Authorization: Bearer $RUNPOD_API_KEY" -d "{\"query\":\"mutation { podTerminate(input: {podId: \\\"$RUNPOD_POD_ID\\\"}) }\"}"; sleep 30; done' > /workspace/out/kill.log 2>&1 &
echo armed
