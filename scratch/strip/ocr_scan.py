import sys,glob,json,os
from rapidocr_onnxruntime import RapidOCR
eng=RapidOCR()
out={}
for f in sorted(glob.glob(sys.argv[1]+'/*.png')):
    r,_=eng(f)
    out[os.path.basename(f)]=[(b,t,float(s)) for b,t,s in (r or [])]
    print(os.path.basename(f),[(t,round(float(s),2),[int(b[0][0]),int(b[0][1])]) for b,t,s in (r or [])],flush=True)
json.dump(out,open(sys.argv[2],'w'))
