from PIL import Image
import glob,sys
fr=[Image.open(f) for f in sorted(glob.glob('frames/jet_*.png'))]
bg=Image.open('/mnt/project-files/map-board/pond-test/pond_square_s101.png').convert('RGBA')
scale=0.55; mouth=(672,352)
def comp(f,bgim=bg):
    c=f.resize((int(640*scale),int(640*scale)),Image.LANCZOS)
    b=bgim.copy(); b.alpha_composite(c,(int(mouth[0]-320*scale),int(mouth[1]-320*scale))); return b
if __name__=='__main__':
    sheet=Image.new('RGB',(1200,760))
    for i,k in enumerate((0,4,8,12)):
        sheet.paste(comp(fr[k]).crop((400,160,1000,540)).convert('RGB'),((i%2)*600,(i//2)*380))
    sheet.save('comp.jpg',quality=88)
