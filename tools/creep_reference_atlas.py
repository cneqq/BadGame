"""Generate installed creep atlas PNGs from the approved illustrated bestiary sheet.

No projectile, shadow, or move timing is baked in. Source art is registered onto
the unchanged 144x132 game cell, then warped about species-specific joint areas.
Atlassing: locomotion, wind-up, release, with eight poses in each row.
Usage: python tools/creep_reference_atlas.py guide.png assets/creep_motion
"""
from pathlib import Path
import math
import argparse
import hashlib
import numpy as np
from PIL import Image,ImageDraw,ImageFont
from scipy import ndimage as nd

W,H=144,132
NAMES=('moth','ram','mole','bird','toad')
# Source rectangle, artwork paint allowance relative to it, unit plate target.
# Polygon rests are close-traced near the legs, where the source's flat drop shadow
# touches outlines. Elsewhere the background-color matte defines outer inking.
SPEC={
  'moth': ((65,61,370,325), [(16,25),(29,19),(117,45),(169,90),(187,53),(232,4),(246,7),(237,70),(269,51),(289,52),(281,64),(262,83),(260,105),(265,132),(262,149),(244,157),(223,139),(209,171),(187,210),(165,178),(154,202),(112,229),(49,248),(55,230),(72,207),(41,214),(34,200),(73,163),(25,166),(8,153),(12,146),(54,131),(28,97),(14,54)], (20,22,116,112)),
  'ram': ((805,76,1124,321), [(20,153),(10,143),(19,125),(37,128),(65,106),(105,82),(149,63),(104,54),(95,40),(134,31),(162,37),(160,23),(150,12),(165,6),(188,12),(204,5),(237,6),(269,8),(290,35),(299,76),(315,117),(307,136),(285,145),(270,143),(252,163),(246,191),(249,201),(257,212),(252,219),(229,220),(222,231),(207,238),(188,237),(182,229),(167,214),(146,215),(134,222),(115,220),(102,222),(105,209),(120,195),(117,181),(103,185),(92,185),(77,168),(63,186),(61,199),(51,204),(54,215),(56,230),(29,232),(17,223),(18,215),(24,203),(28,184),(23,166)], (24,27,118,112)),
  'mole': ((44,408,380,654), [(8,176),(24,148),(33,127),(44,106),(64,78),(104,62),(112,45),(115,21),(141,34),(169,45),(168,7),(192,16),(220,8),(234,31),(242,54),(261,58),(276,89),(302,89),(318,87),(334,86),(335,108),(319,128),(281,133),(271,151),(275,175),(265,197),(241,196),(240,221),(222,215),(207,210),(205,242),(183,237),(160,219),(148,212),(120,220),(100,227),(74,234),(59,232),(51,226),(32,226),(31,213),(37,203),(51,190),(26,194),(7,188)], (25,35,119,112)),
  'bird': ((793,414,1099,655), [(4,61),(27,66),(85,75),(82,64),(62,53),(54,23),(114,28),(166,52),(173,48),(134,18),(132,7),(180,8),(213,34),(200,11),(229,12),(247,39),(244,12),(255,15),(274,39),(286,70),(296,96),(299,112),(292,123),(278,111),(275,103),(267,102),(267,118),(242,125),(221,164),(197,175),(176,182),(183,190),(199,195),(218,198),(237,205),(245,219),(243,233),(226,239),(211,233),(200,228),(178,227),(158,225),(147,228),(131,229),(122,222),(110,229),(96,235),(81,228),(85,213),(92,204),(101,193),(99,182),(84,164),(53,181),(23,183),(12,178),(44,147),(28,150),(4,137),(18,124),(53,110),(24,90),(5,76)], (21,22,119,111)),
  'toad': ((59,756,361,979), [(11,173),(16,147),(39,127),(53,103),(58,81),(53,68),(81,75),(104,84),(93,61),(79,45),(127,65),(120,48),(119,22),(150,37),(167,44),(167,27),(158,12),(168,8),(185,14),(196,31),(206,44),(211,36),(222,48),(240,24),(233,14),(251,19),(274,44),(280,63),(294,78),(295,109),(287,128),(269,153),(258,176),(258,192),(259,199),(267,201),(268,216),(242,222),(214,212),(209,201),(195,195),(179,193),(153,196),(135,206),(108,217),(92,220),(68,218),(53,218),(39,220),(23,219),(14,213),(9,199),(9,189),(16,176)], (24,34,120,112)),
}

def largest(mask):
    lab,num=nd.label(mask,structure=np.ones((3,3),np.uint8))
    if not num: raise ValueError('no art component')
    size=np.bincount(lab.ravel());size[0]=0
    return lab==size.argmax()

def cutout(image,n):
    crop, keep,_=SPEC[n]
    part=image.crop(crop).convert('RGB')
    pix=np.asarray(part,dtype=np.float32)
    # Nearly-uniform painted backing, with just enough tolerance to reject texture grain.
    bg=np.array([20.0,29.0,47.0],dtype=np.float32)
    dist=np.linalg.norm(pix-bg[None,None,:],axis=2)
    region=Image.new('L',part.size);ImageDraw.Draw(region).polygon(keep,fill=255)
    allow=np.asarray(region)>0
    rgb_shadow=(pix[:,:,0]<27)&(pix[:,:,1]-pix[:,:,0]>=3)&(pix[:,:,1]-pix[:,:,0]<=9)&(pix[:,:,2]-pix[:,:,0]>=15)&(pix[:,:,2]-pix[:,:,0]<=24)
    floor=np.indices(pix.shape[:2])[0]>dict(moth=228,ram=215,mole=220,bird=213,toad=199)[n]
    darkflat=rgb_shadow & floor
    strong=((dist>6.8)&~darkflat)&allow
    mask=nd.binary_fill_holes(nd.binary_closing(largest(strong),iterations=2))
    mask|=largest(strong)
    mask&=allow
    alpha=nd.gaussian_filter(mask.astype(np.float32),.58)
    alpha[alpha<.045]=0
    rgb=(pix-bg*(1-alpha[:,:,None]))/np.maximum(alpha[:,:,None],.045)
    rgb=np.clip(rgb,0,255)
    return Image.fromarray(np.uint8(np.dstack((rgb,alpha*255))))

def smooth(v):
    u=np.clip(v,0,1)
    return u*u*(3-2*u)

def morph(n,x,y,i,row):
    dx=np.zeros_like(x);dy=np.zeros_like(y)
    t=i/7
    wind=t*t*(3-2*t) if row==1 else 0
    hit=(1-t)**1.5 if row==2 else 0
    a=i*math.tau/8
    phase=math.sin(a); profile=math.sin(a*.5)**2
    toe=smooth((y-86)/22)
    upper=smooth((108-y)/43)
    front=smooth((x-79)/28)
    if n=='moth':
        # Sweep left membranes independently of thorax; swing the upper sail
        # and fan the lower tail opposite the downstroke.
        wing=smooth((77-x)/40)*smooth((80-y)/32)
        tail=smooth((77-x)/37)*smooth((y-74)/27)
        sail=smooth((83-y)/42)*smooth((x-59)/28)
        a0=math.sin(a) if row==0 else .7*wind-.85*hit
        b0=profile if row==0 else .55*wind-.33*hit
        dy+=9*a0*wing-8*a0*sail+5*a0*tail+2*b0
        dx+=4.5*b0*wing-3*a0*tail+(-3.2*wind+5.7*hit)*front
        dy+=-4*wind*sail+4*hit*front
    elif n=='bird':
        quills=smooth((72-x)/47)*smooth((84-y)/28)
        tip=smooth((80-x)/55)*(1-smooth((y-85)/28))
        brow=smooth((x-79)/24)*smooth((94-y)/36)
        a0=phase if row==0 else .72*wind-.75*hit
        b0=profile if row==0 else .55*wind-.4*hit
        dy+=9*a0*quills+2*b0*upper-7*wind*quills+5*hit*quills+7*hit*brow
        dx+=4.8*b0*tip+(-4.4*wind+8.8*hit)*front
        if row==0:
            dt=math.sin(a+math.pi*.2)-math.sin(math.pi*.2)
            dx+=2.8*dt*toe
            dy-=1.4*profile*toe
    elif n=='ram':
        # Four hooves for the charge and two alternating near-leg weight zones.
        far=smooth((65-x)/24);near=smooth((x-55)/29)
        if row==0:
            dx+=toe*(far*5.8*phase-near*4.8*phase)
            dy-=toe*(far*5.2*max(0,phase)+near*5*max(0,-phase))
            dy+=2.1*profile*(1-toe)
        horn=smooth((x-64)/38)*(1-smooth((y-82)/18))
        dx+=(-4.2*wind+7.5*hit)*front+(-2.2*wind+2*hit)*upper
        dy+=(6.5*wind-5.3*hit)*horn+1.5*wind*upper
    elif n=='mole':
        claw=smooth((x-66)/37)*smooth((y-68)/29)
        rear=smooth((71-x)/37)
        if row==0:
            dx+=5.2*phase*claw-5.2*phase*toe*rear
            dy-=5.9*max(0,phase)*claw+4.2*max(0,-phase)*toe*rear-1.6*profile*(1-toe)
        dx+=(-2.6*wind+7.1*hit)*front+4.5*hit*claw
        dy+=2*wind*upper+3.8*wind*claw-4.1*hit*claw+4.5*hit*front*upper
    elif n=='toad':
        thigh=smooth((74-x)/36)*smooth((y-67)/28)
        if row==0:
            dx+=3.8*profile*front-3.1*phase*thigh
            dy+=2.8*profile*(1-toe)-5.8*max(0,-phase)*toe
        dx+=(3.3*wind-4.2*hit)*thigh+(-2.4*wind+7.4*hit)*front
        dy+=(6.5*wind-4.8*hit)*upper
    return dx,dy

def art_plate(img,n):
    _,_,(x,y,x2,y2)=SPEC[n]
    unit=img.crop(img.getchannel('A').getbbox())
    scale=min((x2-x)*3/unit.width,(y2-y)*3/unit.height)
    w,h=round(unit.width*scale),round(unit.height*scale)
    fill=unit.resize((w,h),Image.Resampling.LANCZOS)
    place=Image.new('RGBA',(3*W,3*H));place.alpha_composite(fill,(round(1.5*(x+x2)-w/2),3*y2-h))
    return place

def sheet(art,n):
    rgb=np.asarray(art,dtype=np.float32)
    rgb[:,:,:3]*=rgb[:,:,3:4]/255.0
    Y,X=np.mgrid[0:3*H,0:3*W].astype(np.float32)/3.0
    atlas=Image.new('RGBA',(W*8,H*3))
    for row in range(3):
        frames=set()
        for i in range(8):
            x,y=X.copy(),Y.copy()
            for it in range(5):
                dx,dy=morph(n,x,y,i,row)
                x,y=X-dx,Y-dy
            coords=[3*y,3*x]
            p=np.stack([nd.map_coordinates(rgb[:,:,j],coords,order=1,mode='constant',cval=0,prefilter=False) for j in range(4)],axis=2)
            a=p[:,:,3:4]
            p[:,:,:3]=np.divide(p[:,:,:3]*255,a,out=np.zeros_like(p[:,:,:3]),where=a>.6)
            frame=Image.fromarray(np.uint8(np.clip(p,0,255))).resize((W,H),Image.Resampling.LANCZOS)
            edge=frame.getchannel('A').getbbox()
            assert edge and min(edge[0],edge[1],W-edge[2],H-edge[3])>1,(n,row,i,edge)
            frames.add(hashlib.sha256(frame.tobytes()).hexdigest())
            atlas.alpha_composite(frame,(i*W,row*H))
        assert len(frames)==8,(n,row)
    return atlas

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source',type=Path);parser.add_argument('atlases',type=Path)
    parser.add_argument('--proof',type=Path)
    args=parser.parse_args()
    args.atlases.mkdir(parents=True,exist_ok=True)
    if args.proof:args.proof.mkdir(parents=True,exist_ok=True)
    im=Image.open(args.source)
    for n in NAMES:
        mask=cutout(im,n)
        if args.proof:mask.save(args.proof/(n+'-isolated.png'))
        result=sheet(art_plate(mask,n),n)
        result.save(args.atlases/f'creature_{n}_motion.png',optimize=True)
        print(n,'24 unique per-row poses',flush=True)
if __name__=='__main__':main()
