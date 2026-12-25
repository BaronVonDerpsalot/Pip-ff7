"""Cuts the worlds together on Pip's footsteps. 32 fps, a step every 16 frames (120 beats a minute)."""
import cv2,os,subprocess,sys,wave,numpy as np
F=32; W,H=1920,1080
# (world, frames at 32 fps); every cut lands on a footstep until the quick run, which cuts twice a step
S=[("clay",32),("neon",32),("gogh",32),("mars",32)]+[(n,16) for n in "rubber reef aurora blocks sketch carnival mushroom wool ghibli blast paper cyber".split()]
S+=[(n,8) for n in "neon clay reef rubber mars gogh aurora carnival sketch mushroom blocks blast wool cyber ghibli paper".split()]+[("carnival",64)]
total=sum(s[1] for s in S)
# a plain beat: kick on each step, clap on every other, hats between, a walking bass
sr=44100; N=int(total/F*sr); a=np.zeros(N+sr,np.float32); rng=np.random.default_rng(1)
def put(t,x): i=int(t*sr); a[i:i+len(x)]+=x[:max(0,len(a)-i)]
T=lambda d:np.arange(int(d*sr))/sr
k=T(.22); kick=.8*np.sin(2*np.pi*(48*k+ (110-48)*.03*(1-np.exp(-k/.03))))*np.exp(-k/.07)
c=T(.16); clap=.28*np.diff(rng.normal(size=len(c)+1))*np.exp(-c/.035); h=T(.05); hat=.09*np.diff(rng.normal(size=len(h)+1),n=1)*np.exp(-h/.012)
notes=[45,45,48,50,41,41,43,43]
for b in range(int(total/16)):
    t=b*.5; put(t,kick); put(t+.25,hat); put(t+.375,hat*.6)
    if b%2: put(t,clap)
    f=440*2**((notes[(b//2)%8]-69)/12); u=T(.4)
    for off,g in ((0,.2),(.25,.13)): put(t+off,g*np.tanh(2.5*np.sin(2*np.pi*f*u))*np.exp(-u/.16))
a=np.tanh(a[:N]*1.1); fade=int(.5*sr); a[-fade:]*=np.linspace(1,0,fade)
with wave.open("beat.wav","wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((a*30000).astype(np.int16).tobytes())
p=subprocess.Popen(["ffmpeg","-v","error","-y","-f","rawvideo","-pix_fmt","bgr24","-s","1920x1080","-r",str(F),"-i","-","-i","beat.wav","-c:v","libx264","-preset","veryfast","-crf","17","-pix_fmt","yuv420p","-c:a","aac","-b:a","192k","-movflags","+faststart","-shortest",sys.argv[1]],stdin=subprocess.PIPE)
t=0
for n,d in S:
    off=t%32
    if d>32: off=0
    v=cv2.VideoCapture(f"{os.environ.get('WALK_DIR','.')}/real/{n}.mp4")
    for i in range(off+d):
        ok,g=v.read(); assert ok,(n,i)
        if i>=off: p.stdin.write(g.tobytes())
    t+=d
p.stdin.close(); p.wait(); print(total/F,"s")
