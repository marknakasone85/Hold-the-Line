"""cover.py wide|tall <take> <second>: the cover picture"""
import sys; KIND=sys.argv[1]; name,sec=sys.argv[2],float(sys.argv[3]); sys.argv=["cut.py",KIND]
import os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import cut, cv2, numpy as np
tk=cut.TAKES[name]; rd=cut.Reader(tk[0]); f=cut.frame(rd, round(tk[1]+sec*tk[3]), 1.0, .5, .5)
img=cv2.multiply(cv2.transform(f.astype(np.float32),cut.MAT),cut.VIG); np.clip(img,0,255,out=img)
W,H=cut.W,cut.H
if KIND=="wide":
    for t,y,px in (("A FIRE TEAM OF *FOUR.*",0.105,190),("AND A *DONKEY.*",0.885,210)): cut.paste(img,cut.words(cut.parse(t),cut.fit(t,px,.92)),W/2,y*H)
else:
    for t,y,px in (("A FIRE TEAM|OF *FOUR.*",0.17,190),("AND A|*DONKEY.*",0.80,210)): cut.paste(img,cut.words(cut.parse(t),cut.fit(t,px,.88)),W/2,y*H)
out=f"{cut.T}/cover_{KIND}.jpg"; cv2.imwrite(out,np.clip(img,0,255).astype(np.uint8),[cv2.IMWRITE_JPEG_QUALITY,90]); import os; print(out,os.path.getsize(out)//1000,"kB")
