import json,os,sys,time,urllib.request,urllib.parse
P=open("pod_id").read(); U=f"https://{P}-8188.proxy.runpod.net"; H={"User-Agent":"pip-pod"}
get=lambda p:urllib.request.urlopen(urllib.request.Request(U+p,headers=H),timeout=60).read()
J=json.load(open("jobs.json")); end=time.time()+float(sys.argv[1]); os.makedirs("clips",exist_ok=True); seen=set()
while time.time()<end:
    left=0
    for i,nm in J.items():
        if i in seen: continue
        X="png" if nm.startswith("still") else "mp4"
        if os.path.exists(f"clips/{nm}.{X}"): seen.add(i); continue
        h=json.loads(get("/history/"+i)).get(i)
        if not h: left+=1; continue
        st=h["status"]; seen.add(i); m={a:b.get("timestamp") for a,b in st["messages"]}
        if st["status_str"]!="success": print(nm,"FAILED",[b.get("exception_message") for a,b in st["messages"] if a=="execution_error"]); continue
        for o in h["outputs"].values():
            for f in o.get("images",[])+o.get("video",[])+o.get("videos",[]):
                open(f"clips/{nm}.{X}","wb").write(get("/view?"+urllib.parse.urlencode({k:f[k] for k in("filename","subfolder","type")})))
        print(nm,round((m["execution_success"]-m["execution_start"])/1000),"s",flush=True)
    if not left: break
    time.sleep(3)
print("left",left)
