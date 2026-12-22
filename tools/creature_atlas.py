"""Generate three animation tracks for five hand-drawn native enemy silhouettes.
Walking / flying is articulated about the hips or wing roots; anticipation and release
are separate tracks so they can be sampled at the *combat model's* timings.
"""
from pathlib import Path
import math,re,xml.etree.ElementTree as ET
OUT = Path(__file__).resolve().parents[1] / 'assets'
def f(n): return f'{n:.2f}'.rstrip('0').rstrip('.')
def group(s,x,y): return f'<g transform="translate({x} {y})">{s}</g>'
def svg(s,cols,rows,w,h): return f'<svg xmlns="http://www.w3.org/2000/svg" width="{cols*w*3//2}" height="{rows*h*3//2}" viewBox="0 0 {cols*w} {rows*h}">{s}</svg>\n'
def clamp(v):return max(0,min(1,v))
def pose(kind,row,i):
    a=math.cos(i*math.tau/8);b=math.sin(i*math.tau/8)
    t=i/7
    wind=(t*t*(3-2*t)) if row==1 else 0
    hit=((1-t)**1.55 if row==2 else 0)
    moving=1 if row==0 else .0
    def deform(x,y):
        ox,oy=x,y
        head=clamp((x-26)/25);toe=clamp((y-46)/17);leg=clamp((y-43)/20)
        if kind=='ram':
            # Horn and muzzle dip during charge prep; opposing hoof pairs plant in sequence.
            knee=math.cos((0 if x<32 else math.pi)+i*math.tau/8)
            x+=moving*(leg*6.8*knee)+head*(hit*8-wind*3.0)-wind*1.6
            y+=moving*(-1.5*abs(b)*(1-leg)-6*max(0,knee)*leg)+ (3+head*6)*(1-toe)*wind+(-4+4*head)*(1-toe)*hit
        elif kind=='moth':
            wing=clamp((39-x)/28)*clamp((53-y)/20)
            x+=wing*(-1.2-4*a)*moving+wing*wind*4+head*(4.5*hit-2.5*wind)
            y+=(wing*(-2+11*a)+1.2*b)*moving-7.5*wind*wing+hit*6*wing
        elif kind=='bird':
            wing=clamp((39-x)/29)*clamp((48-y)/22)
            x+=-2.8*a*wing*moving + (head*8-2)*hit-head*2*wind
            y+=(wing*(-2+10*a)-1.4*b)*moving-6*wind*wing+hit*6*wing-(1-head)*2*hit
        elif kind=='mole':
            foot=math.cos((0 if x<31 else math.pi)+i*math.tau/8)
            x+=leg*foot*4.5*moving - head*3*wind+(head*11+clamp((y-40)/16)*2)*hit
            y+=((-1+abs(b))*(2-toe)-4*max(0,foot)*leg)*moving+(3+head*4)*(1-toe)*wind-(1+head*4)*(1-toe)*hit
        else:
            thigh=clamp((33-x)/20); flex=.5+.5*a
            x+=moving*(-2.3*thigh*flex+2.7*head*(1-flex))+(thigh*3+head*2)*wind + (head*6-2)*hit
            y+=moving*(3.3*flex*(1-toe)-6*max(0,-a))+(2+head*5)*(1-toe)*wind+(4*head-5)*(1-toe)*hit
        return x+16,y+12
    return deform
def build(sprite):
    root=ET.parse(OUT/(sprite+'.svg')).getroot(); kind=sprite.split('_')[1]
    shapes=[]
    for node in root:
        tok=re.findall(r'[MLQCZ]|-?(?:\d*\.\d+|\d+)',node.attrib['d'])
        idx=0;points=[]
        while idx<len(tok):
            if tok[idx] in ('M','L','Q','C','Z'):points.append(tok[idx]);idx+=1
            else:points.append((float(tok[idx]),float(tok[idx+1])));idx+=2
        style=' '.join(k+'="'+v+'"' for k,v in node.attrib.items() if k != 'd')
        shapes.append((points,style))
    frames=[]
    for j in range(3):
        for i in range(8):
            morph=pose(kind,j,i);parts=[]
            for points,style in shapes:
                d=' '.join(p if isinstance(p,str) else ' '.join(map(f,morph(*p))) for p in points)
                parts.append(f'<path {style} d="{d}"/>')
            frames.append(group(''.join(parts),i*96,j*88))
    (OUT/(sprite+'_motion.svg')).write_text(svg(''.join(frames),8,3,96,88))
if __name__=='__main__':
    for s in ('moth','bird','ram','mole','toad'):build('creature_'+s)
