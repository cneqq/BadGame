"""Generate original articulated vector poses. No third-party art or runtime tools required.
Rows: ready/breath, run, hit/recovery, airborne & climbing. Independent upper/lower layers.
Coordinates authored around the sole line y=89; each cell has a clear transparent margin.
"""
from pathlib import Path
from math import sin,cos,pi,hypot,sqrt
import sys
OUT = Path(__file__).resolve().parents[1] / "assets"
def f(n): return f"{n:.2f}"
def pt(p):return " ".join(map(f,p))
def add(p,q):return p[0]+q[0],p[1]+q[1]
def mix(a,b,t):return a+(b-a)*t
def joint(a,b,l1,l2,bend):
    dx,dy=b[0]-a[0],b[1]-a[1]; d=max(.01,hypot(dx,dy)); ux,uy=dx/d,dy/d
    x=min(l1,max(-l1,(d*d+l1*l1-l2*l2)/(2*d))); h=sqrt(max(0,l1*l1-x*x))*bend
    return (a[0]+x*ux-h*uy,a[1]+x*uy+h*ux)
def group(s,x=0,y=0,rot=0,c=(0,0)):return f'<g transform="translate({f(x)} {f(y)}) rotate({f(rot)} {pt(c)})">{s}</g>'
def path(d,c,stroke=None,w=1):
    return f'<path d="{d}" fill="{c}"'+(f' stroke="{stroke}" stroke-width="{f(w)}" stroke-linejoin="round" stroke-linecap="round"' if stroke else '')+'/>'
def polygon(points,c,ol=None,w=1):return path('M'+' '.join(pt(p) for p in points)+'Z',c,ol,w)
def line(a,b,c,w):return path(f'M{pt(a)} L{pt(b)}',"none",c,w)
def circ(x,y,r,c):return f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{c}"/>'
def section(a,b,wa,wb,fill,outline,hl):
    dx,dy=b[0]-a[0],b[1]-a[1]; d=max(hypot(dx,dy),.1); ux,uy=dx/d,dy/d
    def p(t,w):return (a[0]+t*dx-w*uy,a[1]+t*dy+w*ux)
    return polygon([p(-.06,.1),p(.06,-wa),p(.43,-wa*1.04),p(.92,-wb),p(1.05,0),p(.94,wb),p(.30,wa),p(.04,wa)],fill,outline,1.35)+polygon([p(.12,-wa*.86),p(.37,-wa*.98),p(.78,-wb*.88),p(.54,-wb*.38),p(.24,-wa*.32)],hl)
def greave(a,b,near,is_a):
    out='#1c2936' if is_a else '#2c1e30'; steel=('#637e98' if near else '#425667') if is_a else ('#766477' if near else '#443c50')
    lite=('#9db0ba' if near else '#657583') if is_a else ('#b49693' if near else '#78636c')
    s=section(a,b,4.0,2.7,steel,out,lite)
    for t in [.36,.61]:
        x=mix(a[0],b[0],t);y=mix(a[1],b[1],t); dx,dy=b[0]-a[0],b[1]-a[1]; d=max(1,hypot(dx,dy)); nx,ny=-dy/d,dx/d
        s+=line((x+nx*2.7,y+ny*2.7),(x-nx*2.7,y-ny*2.7), '#6f615e' if near else '#49464b',1.45)
    if near:
        # Riveted greave and raised seam: leg-local, so each follows its posed shin.
        cap=mix(a[0],b[0],.22),mix(a[1],b[1],.22)
        low=mix(a[0],b[0],.81),mix(a[1],b[1],.81)
        s+=line((cap[0]-nx*1.9,cap[1]-ny*1.9),(low[0]-nx*1.1,low[1]-ny*1.1),'#c4c6c1' if is_a else '#d6a790',.87)
        s+=circ(cap[0]+nx*.9,cap[1]+ny*.9,.83,'#d4cda9' if is_a else '#e0b176')
    return s
def leg(hip,foot,near,a):
    # Explicit alternating knee bend, ankle and pointing toe, no scaling of a rigid sprite.
    ankle=(foot[0],foot[1]-3.2); k=joint(hip,ankle,15,16,-1); out='#242238'; mid=('#516682' if a else '#5e3d53') if near else ('#384658' if a else '#443447')
    s=section(hip,k,5.1,3.8,mid,out,'#768697' if (near and a) else ('#986166' if near else '#555266'))
    s+=greave(k,ankle,near,a)
    x,y=foot; toe=7.6 if near else 6.7
    s+=polygon([(x-2.6,y-6.1),(x+2.2,y-5.8),(x+3.1,y-2.9),(x+toe-.7,y-2),(x+toe,y-.55),(x+toe-.5,y),(x-3.1,y),(x-3.5,y-2.3)],'#4c4853' if near else '#373642',out,1.15)
    s+=line((x-.3,y-3.5),(x+2.4,y-4.1),'#c3a78a' if near else '#7e7580',1.0)
    if near:
        # Toe seam and sole glint survive the normal in-game 80 px actor scale.
        s+=line((x+1.6,y-2.7),(x+toe-1.0,y-1.7),'#aeafb0' if a else '#ad887a',.9)
        s+=line((x-2.0,y-.78),(x+toe-1.4,y-.62),'#605e63' if a else '#735353',.72)
    return s
def arm(shoulder,hand,near,a,bend):
    e=joint(shoulder,hand,10.0,11.0,bend); out='#272638'
    s=section(shoulder,e,3.8,2.9,'#667890' if a else '#955a53',out,'#a8b7c1' if a else '#d79b7c')
    s+=section(e,hand,3.6,2.0,('#53697f' if a else '#773e4e') if near else '#4c4a59',out,'#93b7c3' if a else '#cf795f')
    x,y=hand
    if near:
        dx,dy=hand[0]-e[0],hand[1]-e[1]; d=max(1.,hypot(dx,dy)); nx,ny=-dy/d,dx/d
        for t in (.47,.68):
            cx,cy=e[0]+dx*t,e[1]+dy*t
            s+=line((cx-nx*2.15,cy-ny*2.15),(cx+nx*1.55,cy+ny*1.55),'#c9bd9e' if a else '#e3b182',1.0)
    s+=circ(x,y,2.55,out)+circ(x+.2,y-.3,1.9,'#c7d4ce' if a else '#e3b58f')
    return s
def sword(hand,angle,near=True):
    """Crescent made to read as one broad silver shape, not a narrow highlight."""
    out='#2b202c' if near else '#23212d'
    steel='url(#cleaver)' if near else 'url(#cleaver_back)'
    blade=path('M-7 0 Q-7-2 -4-3 L3-3 5-6 10-7 Q17-8 22-13 L24-17 27-19 29-19 28-14 30-12 27-10 27-7 23-6 24-3 20-3 20 1 16 0 15 3 12 2 Q7 5 1 4 L-4 3Z',steel,out,1.35)
    blade+=path('M5-5 Q14-6 21-12 L26-17 Q25-11 20-6 Q17-2 14-1 L10-1 7 1 4 1Z','#f0dac3' if near else '#b28e84')
    blade+=path('M6-4 Q14-6 21-12 L25-16 Q21-9 13-5 L8-2 6-2Z','#fff2c9' if near else '#d3ac97')
    blade+=path('M10 0 Q16-2 23-8 L27-11 L25-8 23-7 22-4 19-4 19-1 16-1 15 1 12 1 9 2Z','#71464e' if near else '#634655')
    blade+=path('M1-4 L5-6 7-5 5-1 7 2 5 5 2 5 3 1 -2 0 -2-2Z','#bc8353','#3d2935',.8)
    blade+=line((-.9,0),(-6.3,1.1),'#5f3d37',2.2)
    blade+=line((-5.1,-.2),(-4.5,1.0),'#e1aa78',.9)+line((-2.9,-.6),(-2.2,.7),'#bd895a',.9)
    blade+=circ(4.3,-1.2,.72,'#eec18c')
    scale=.86 if near and angle < -48 else (1.0 if near else .8)
    return group(f'<g transform="scale({scale})">{blade}</g>',hand[0],hand[1],angle)

def bow(grip,pull,tilt,arrow):
    """Ivory recurved bow with forked tips, pivot remains the grip hand."""
    tension=abs(pull)*.15
    top=(-9-tension,-24+tension*.16)
    bottom=(-8-tension,22-tension*.18)
    tx,ty=top; bx,by=bottom
    curve=f'M{pt(top)} Q-14 -23 -12 -18 Q-8 -15 -3 -12 Q2 -10 3 -6 L4 1 Q4 7 0 11 Q-7 14 -11 18 Q-13 22 {pt(bottom)}'
    s=path(curve,'none','#1b2b44',5.0)
    s+=path(curve,'none','#9fc3cb',2.9)
    s+=path(f'M{pt(top)} Q-13 -21 -9 -17 Q-4 -15 -1 -11 Q2 -10 3 -6 M3 6 Q1 10 -2 12 Q-9 15 -11 19 Q-11 22 {pt(bottom)}','none','#e3e7d4',1.25)
    s+=polygon([(tx+.5,ty-.9),(tx-3.1,ty-1.6),(tx-5,ty+1.1),(tx-3.9,ty+3.1),(tx-2.7,ty+1.5),(tx-.5,ty+.7)],'#c0deda','#25384a',.64)
    s+=polygon([(bx+.8,by+.1),(bx-3.5,by+2),(bx-5,by),(bx-3.9,by-2.1),(bx-2.7,by+.1)],'#afcbd0','#274255',.64)
    s+=path('M2-6 5-6 6-2 6 3 4 6 2 5 2 1 1-3Z','url(#bow_grip)','#303244',.8)
    for y in (-3.6,-1.2,1.2,3.8):
        s+=line((2.3,y),(5.0,y-.75),'#d8b28e',.76)
    s+=path(f'M{pt(top)} L{pt((pull,0))} L{pt(bottom)}','none','#c0f1ec',.69)
    if arrow:
        s+=line((pull-1,0),(pull+31,0),'#e9d8b4',1.14)+polygon([(pull+30,-2.8),(pull+37,0),(pull+30,2.7)],'#cfedf0','#487080',.55)
        s+=polygon([(pull+3,0),(pull-1,-1.7),(pull-5,-2.2),(pull-2,0),(pull-5,2.2),(pull-1,1.7)],'#9dcacb')
    return group(s,grip[0],grip[1],tilt)

def head(a):
    if a:
        # Tall ice-gray cowl hiding half the face and a ribbon of pale hair.
        s=path('M-18 4 Q-20-4 -17-12 Q-20-17 -22-20 Q-13-20 -9-18 Q-2-22 5-20 Q12-19 15-12 L17-5 14-1 14 6 10 11 8 15 3 14 1 10 -4 13 -10 17 -16 16 -14 11 -19 13Z','url(#cowl)','#202e43',1.45)
        s+=path('M-17-10 Q-20-17 -20-19 Q-14-18 -9-17 Q-3-21 4-19 Q10-18 13-13 L15-7 Q9-12 4-13 -7-14 -13-7 -16-3Z','url(#cowl_edge)')
        s+=path('M-14-12 Q-15-16 -18-18 Q-12-16 -8-17 Q-2-21 5-18 Q10-17 12-14 Q5-16 -3-15 -9-14 -14-10Z','#c5c6cf')
        s+=path('M-13 4 Q-14-5 -7-10 Q-1-14 7-11 Q13-8 14-4 L12 0 13 3 11 4 10 8 7 11 3 11 1 8 -4 8 -8 6Z','#252b47','#526885',.92)
        s+=path('M-9 1 Q-6-7 1-9 Q6-10 11-7 L13-4 11-1 12 2 13 3 11 4 10 7 7 10 4 10 1 7 -4 7 -7 5Z','url(#blue_skin)')
        s+=path('M-8 0 Q-4-7 1-8 L7-9 11-7 12-5 8-5 5-3 2-3 -1-1 -4 1Z','#b9becf')
        s+=path('M1 0 Q5-4 11-3 L13-2 Q10 1 6 2 L3 2Z','#292745')
        s+=line((6.3,0.2),(10.1,-1.25),'#e8ffff',1.28)
        s+=path('M8 3 11 2 12 3 10 4 9 6 7 6 8 5Z','#c9ccd7')+line((6,7),(9,6.6),'#5c526e',.75)
        s+=path('M-10-4 Q-5-8 0-8 Q-9 0 -6 6 Q-9 9 -9 14 Q-11 18 -15 20 L-13 15 -17 17 -16 12 -19 14 Q-18 10 -15 8 L-15 2Z','url(#silver_hair)','#4e637d',.9)
        s+=path('M-13 1 -10-3 -8-4 Q-12 2 -11 6 L-13 10 -17 13 -14 7Z','#f5e9d8')
        s+=path('M-10 7 Q-11 12 -14 17 Q-12 9 -14 10 L-11 6Z','#839ebc')
        s+=polygon([(-4,7),(-1,8),(-1,12),(-3,15),(-4,12)],'#dac39e','#515471',.6)
        return s
    # Skull jaw and off-center stag horns over a leather cowl.
    s=path('M-15 5 -17-4 -15-11 -7-16 0-16 8-16 15-11 18-3 14 5 12 9 8 15 2 15 -1 10 -8 11 -13 7Z','url(#leather)','#261d30',1.5)
    s+=path('M-11-7 Q-19-9 -21-15 L-25-20 -24-22 -19-19 -16-15 -13-14 -15-20 -13-21 -10-17 -8-14 -4-12 -7-7Z','url(#bone)','#302637',.96)
    s+=path('M-18-16 -23-20 -24-21 -23-17 -17-13 -15-12 -17-15Z','#dcc5ac')
    s+=path('M5-11 Q11-15 12-18 L11-22 13-23 16-20 17-17 21-20 22-20 21-16 17-12 13-8 9-7Z','url(#bone)','#2d2333',.96)
    s+=path('M12-19 12-21 13-22 15-20 16-17 15-15 14-16Z','#e7d2b0')
    s+=path('M-15 0 Q-16-8 -8-12 L-3-13 5-11 9-13 15-9 18-4 16 1 13 5 10 6 7 12 2 11 1 8 -2 7 -5 5 -12 7Z','url(#bone)','#452e3a',1)
    s+=path('M-12-3 Q-12-9 -6-11 L-2-11 4-9 10-11 14-8 15-5 9-6 4-5 -1-6 -4-5 -6-2 -8 1 -10 0Z','#f7e4c2')
    # The ivory crown reads as a skull rather than a blank helmet: one deep
    # asymmetric cheek aperture and a split brow visible even in the arena crop.
    s+=path('M-13-3 Q-12-7 -8-8 L-5-7 -8-4 -9-1 -12 1Z','#bb947d')
    s+=path('M-11-3 Q-10-6 -7-6 L-8-3 -8 0 -11 1Z','#5d3b44')
    s+=path('M-5-8 L-2-9 0-7 5-7 9-9 12-8 9-7 6-5 1-5 -2-7Z','#c7a284')
    s+=path('M-11 1 -8-2 -5-2 -6 1 -5 4 -8 5 -11 5Z','#7d544d')
    s+=path('M-3-2 Q1-3 4-5 10-6 L16-5 15-2 Q13 1 11 1 L7 2 3 4 0 3Z','#33202d')
    s+=line((5.5,.7),(12.2,-2.7),'#ff8760',1.5)
    s+=path('M10 2 L15 0 14 4 12 5 11 9 10 9 9 6 8 9 7 11 5 11 4 8 2 8 1 6 5 5Z','#ceaf91')
    s+=path('M7 6 8 5 9 7 8 9 7 10 7 7ZM11 5 13 3 12 6 11 8Z','#fff0cb')
    s+=path('M-15 3 -11 5 -8 5 -8 8 -11 10 -15 7Z','#a35654','#47313e',.7)
    s+=path('M-12 8 -8 9 -5 10 -7 13 -12 11Z','#b78968')
    return s

def torso(a):
    if a:
        # Broad frost-lined mantle, scalloped fur collar, two overlaid coat tails.
        s=path('M-11-17 Q-6-21 2-20 Q9-18 12-13 L9-5 8 1 11 9 7 18 2 23 0 17 -5 19 -9 23 -12 15 -11 9 -14 2 -13-4Z','url(#wool)','#253648',1.48)
        s+=path('M-13-13 -10-19 -7-21 -4-21 -1-23 3-21 7-20 9-17 13-18 15-15 14-11 16-9 12-7 9-9 7-6 3-8 0-7 -4-10 -7-8 -9-11 -12-10 -14-12Z','url(#plume)','#35485d',1.0)
        s+=path('M-12-15 -10-19 -6-20 -3-20 0-21 2-20 6-19 7-17 10-16 12-17 13-15 12-13 9-13 7-14 4-13 2-15 0-13 -3-16 -5-14 -7-16 -9-14Z','#ecdfd1')
        s+=path('M-10-10 -5-9 0-7 4-8 8-7 8-3 4 1 -3 2 -9-1Z','#4a7793')
        s+=path('M-9-10 -6-11 7-1 6 3 2 0Z','#8a6e69','#3e4158',.8)
        s+=path('M-6-8 -3-6 4-1 4 0 1-1 -5-6Z','#cdaa89')
        s+=polygon([(2,-3),(5,-4),(8,-2),(7,1),(4,2),(2,0)],'#d6c6ab','#4a5067',.61)
        s+=path('M-12 1 -6 0 -3 2 5 1 8 0 10 4 7 6 -4 7 -12 5Z','#374461','#222e44',.84)
        s+=path('M-12 2 -6 1 -4 3 5 2 8 2 8 3 5 4 -4 5 -7 3 -12 4Z','#7296a5')
        s+=path('M-9 6 -4 7 0 7 0 13 -4 16 -8 18 -10 15 -10 11Z','#7394ab')
        s+=path('M2 7 7 5 8 7 8 10 5 15 3 18 2 15Z','#95b3bf')
        s+=path('M-9 9 -8 8 -7 14 -9 16ZM5 9 7 7 7 9 5 13 3 16Z','#c4d2ce')
        s+=path('M-8-8 -5-8 -3-5 -3-4 -6-5Z','#8dadbe')
        return s
    # Armored crimson pelt, large bronze shoulder plating and torn dark coat.
    s=path('M-14-17 Q-9-22 -3-23 L4-22 11-19 14-12 10-3 9 3 10 7 6 15 1 22 -2 15 -6 19 -10 18 -13 22 -15 13 -13 7 -16 3 -16-4Z','url(#red_coat)','#392339',1.6)
    s+=path('M-17-15 -14-20 -11-20 -9-23 -6-22 -4-25 0-23 4-23 6-20 9-20 11-17 10-13 8-12 5-13 2-10 -2-11 -3-9 -7-11 -9-9 -12-11 -15-11Z','url(#pelt)','#442e3b',1.04)
    s+=path('M-14-16 -11-19 -8-20 -7-22 -4-22 -1-23 1-22 5-21 7-19 8-16 6-16 4-18 2-17 0-19 -3-17 -5-18 -7-16 -10-17 -12-14Z','#cfad8d')
    s+=path('M-13-14 -9-14 -7-15 -5-13 -3-13 -1-14 2-13 5-15 8-15 7-13 3-11 -5-10 -8-12 -12-11Z','#9a775e')
    s+=path('M3-17 Q9-23 17-21 L23-17 23-12 20-8 16-9 13-6 9-7 7-10 3-11Z','url(#copper)','#452b39',1.15)
    s+=path('M5-17 Q10-21 17-20 L21-17 20-15 16-16 13-15 10-15 9-13Z','#dfa074')
    s+=path('M7-17 Q11-19 16-19 L19-17 15-18 12-16 8-16Z','#f5c99d')
    s+=path('M9-12 14-15 18-14 21-15 20-11 17-10 14-11 12-8 10-9Z','#8a554b')
    s+=circ(19,-17,.95,'#f3c68c')+circ(10,-12,.89,'#e1a779')
    s+=path('M-12-10 -7-11 -3-9 1-7 4-6 3-2 -4 2 -12-2Z','#78384e')
    s+=path('M-11-8 -6-9 -4-9 -2-7 2-6 1-3 -3-1 -11-3Z','#b65b5b')
    s+=path('M-12-9 -8-11 8-2 6 2 1-1Z','url(#strap)','#603c46',.81)
    s+=path('M-10-8 -9-9 6-1 5 0Z','#e8b289')
    s+=path('M-15 2 -8 0 -1 2 7 0 9 3 6 6 0 7 -7 6 -14 7Z','#6e414f','#36243a',1.1)
    s+=polygon([(-4,2),(.5,2),(3,4),(1,7),(-3,7),(-5,5)],'#edbb78','#8c5a51',.7)
    s+=path('M-12 8 -7 7 -4 9 -7 14 -11 17 -13 14Z','#c85856')
    s+=path('M-4 9 4 7 7 8 5 12 1 18 0 15 -3 12Z','#dd685a')
    s+=path('M-10 9 -7 8 -9 13 -12 15ZM1 9 5 8 3 12 1 14Z','#ef9f76')
    return s

def mantle(a,stream,wave):
    # A single authored fabric fall drives the overall contrast and asymmetry.
    if a:
        s=path(f'M-9-17 Q{-24-stream*.45} -15 {-20-stream*.85} {-4+wave} Q{-24-stream*.8} {8+wave*.6} {-29-stream} {23+wave} L{-22-stream*.8} {22+wave} {-24-stream*.82} {29+wave} {-15-stream*.46} {23+wave*.6} {-16-stream*.42} {31+wave} Q{-7-stream*.32} {24+wave*.6} -5 17 L3 5 Q6-6 3-18Z','url(#cloak_ice)','#233349',1.32)
        s+=path(f'M-12-14 Q{-20-stream*.52} -10 {-17-stream*.6} {-3+wave} Q{-19-stream*.68} {13+wave} {-26-stream*.94} {23+wave} L{-20-stream*.63} {20+wave} Q{-12-stream*.28} {16+wave*.6} -10 7 Q-12 1 -9-8Z','url(#cloak_rim)')
        s+=path(f'M{-20-stream*.65} {17+wave} Q{-17-stream*.55} {17+wave} {-12-stream*.38} {10+wave*.6} L{-10-stream*.18} {9+wave*.4} Q{-14-stream*.32} {22+wave*.5} {-21-stream*.69} {25+wave}Z','#516f8d')
        s+=path(f'M{-28-stream} {23+wave} L{-22-stream*.8} {21+wave} {-23-stream*.82} {28+wave} {-15-stream*.46} {23+wave*.6} {-15-stream*.42} {29+wave} Q{-9-stream*.32} {24+wave*.6} -7 20','none','#a0bdc5',.92)
        s+=path('M-11-12 -20-28 -16-31 -5-17 -3-13Z','url(#bow_grip)','#26384b',1.06)
        s+=path('M-20-27 -23-31 -22-35 -19-33 -17-30 -17-33 -15-31 -16-28Z','#b7d1d2','#4d6170',.7)
        s+=line((-18,-25),(-14,-27),'#d1a888',1.08)
        return s
    s=path(f'M-12-18 Q{-27-stream*.4} -15 {-24-stream*.65} {-3+wave} Q{-28-stream*.72} {10+wave*.62} {-35-stream} {20+wave} L{-29-stream*.84} {21+wave} {-31-stream*.8} {28+wave} {-22-stream*.76} {27+wave} {-24-stream*.68} {32+wave} {-16-stream*.5} {27+wave*.7} {-15-stream*.39} {30+wave} Q{-5-stream*.29} {22+wave*.65} -4 12 L3-4 2-17Z','url(#cloak_red)','#3d263c',1.3)
    s+=path(f'M-13-14 Q{-23-stream*.5} -11 {-21-stream*.55} {-3+wave} Q{-24-stream*.7} {9+wave} {-31-stream*.86} {21+wave} L{-26-stream*.7} {20+wave} {-26-stream*.7} {24+wave} Q{-16-stream*.5} {17+wave*.6} {-12-stream*.38} {6+wave*.4} L-12-4Z','url(#red_coat)')
    s+=path(f'M{-22-stream*.65} {10+wave*.7} Q{-20-stream*.55} {6+wave*.7} {-18-stream*.45} {2+wave*.5} L{-19-stream*.47} {10+wave*.4} Q{-23-stream*.62} {19+wave*.7} {-29-stream*.77} {23+wave}Z','#bd5960')
    s+=path(f'M{-34-stream} {20+wave} L{-29-stream*.84} {20+wave} {-30-stream*.8} {27+wave} {-22-stream*.76} {26+wave} {-23-stream*.68} {31+wave} {-16-stream*.5} {26+wave*.7} {-15-stream*.39} {29+wave} Q{-7-stream*.29} {23+wave*.65} -5 18','none','#c1846f',.92)
    return s

MATERIALS = {
 'cleaver':('#fff0ce','#a66a60','#654250'), 'cleaver_back':('#bda08b','#8b5a56','#4e3b4e'),
 'bow_grip':('#c29b79','#8a6661','#554755'), 'cowl':('#8d9cb9','#53698d','#344467'),
 'cowl_edge':('#ddd9d3','#a0acc3','#6a819b'), 'blue_skin':('#c1c6d6','#8995b4','#5c6b92'),
 'silver_hair':('#fff0dc','#c7d4d7','#7f9bb5'), 'leather':('#bc5d60','#8c394e','#553148'), 'bone':('#fff0cf','#d8bc99','#a57567'),
 'wool':('#9dbbc5','#6386a1','#3d5a77'), 'plume':('#f5e9d5','#b4c7cc','#70839e'),
 'red_coat':('#e88c69','#b94d58','#802f48'), 'pelt':('#dec09c','#ad8869','#705555'),
 'copper':('#ebaf7c','#b0755b','#754747'), 'strap':('#e2bd91','#a77f68','#714957'),
 'cloak_ice':('#6e98b3','#416887','#304361'), 'cloak_rim':('#a6bfc6','#749bb1','#52788f'),
 'cloak_red':('#bd665e','#913d55','#592e47'),
}
ART_DEFS='<defs>'+''.join(
    f'<linearGradient id="{name}" x1="0%" y1="0%" x2="24%" y2="100%"><stop offset="0" stop-color="{colors[0]}"/><stop offset=".50" stop-color="{colors[1]}"/><stop offset="1" stop-color="{colors[2]}"/></linearGradient>'
    for name,colors in MATERIALS.items()
)+'</defs>'
def hero(sprite,row,i):
    a=sprite=='archer'; ph=i*2*pi/8; t=i/7
    # Stable y anchor and physical stride. Ankles lift only on their swing half.
    b=0; lean=0; shift=0; swing=0
    feet=[(57,89),(70,89)]
    if row==1:
        b=-3.0*abs(cos(ph));lean=6; swing=sin(ph)
        feet=[(63+15*sin(ph+pi*j),89-11*max(0,cos(ph+pi*j))) for j in [1,0]]
    elif row==2:
        if a:
            b=[0,0,-1,-1,0,1,1,0][i];shift=[0,-2,-3,-2,-1,0,0,0][i];lean=[1,-4,-7,-4,-1,1,2,1][i]
        else:
            b=[-1,0,2,2,1,0,0,-1][i];shift=[1,4,7,7,5,3,1,0][i];lean=[-5,5,14,16,10,5,0,-2][i]
            feet=[(54,89-(1 if i<5 else 0)),(73,89)]
    elif row==3:
        if i<4:
            b=-1;lean=[6,4,0,-3][i]; feet=[(52,80+i),(73,75+i*3)]
        else:
            j=i-4;feet=[(59,83+6*sin(pi*.5*j)),(68,83-6*sin(pi*.5*j))];lean=-2
    else:b=.75*sin(ph);lean=0
    cx,cy=65+shift,57+b
    l=leg((cx-4,cy+3),feet[0],False,a)+leg((cx+1,cy+4),feet[1],True,a)
    # The loose end changes curve a beat after the planted foot. Keeps the head silhouette readable.
    stream=7 if row==1 else 0; wave=(3 if row==1 else 1.2)*sin(ph-1)
    costume=mantle(a,stream,wave)
    hx=2+lean*.14;hy=-28
    if row==2 and not a:hx+=1
    # Arms use a separate two-segment IK chain. Hand drives each actual blade/bow.
    if not a:
        near=(13+3*swing,-8-4*swing);far=(-6-5*swing,-1+4*swing);na=-28+17*swing;fa=139+10*swing
        if row==2:
            near=[(5,-23),(16,-23),(25,-11),(23,1),(18,3),(15,-1),(12,-6),(11,-10)][i];na=[-117,-64,4,56,69,34,-10,-49][i]
            far=[(-7,-3),(-7,1),(-9,2),(-10,1),(-8,0),(-8,-2),(-6,-3),(-6,-3)][i];fa=[141,146,153,161,155,146,142,139][i]
        elif row==3:
            near=(13,-16+i%4);far=(-8,-8);na=-75
            if i>=4: near=(7,-27+8*(i%2));far=(-4,-16-8*(i%2));na=-90
        backarm=arm((-5,-13),far,False,a,1)+sword(far,fa,False)
        frontarm=arm((4,-14),near,True,a,-1)+sword(near,na)
    else:
        grip=(20+2*swing,-11+2*swing);pull=-19; tilt=11 if row==1 else 0; draw=True
        if row==1:pull=-10;tilt=28+10*swing
        if row==2:
            grip=[(21,-12),(22,-12),(20,-11),(19,-9),(18,-8),(19,-9),(20,-11),(21,-12)][i];pull=[-21,-4,-9,-5,-7,-11,-16,-21][i];tilt=[0,-2,-5,2,7,6,3,0][i];draw=i>=4 or i==0
        if row==3:
            grip=(16,-6);tilt=20;pull=-9
        rad=tilt*pi/180; hand=add(grip,(pull*cos(rad),pull*sin(rad)))
        if row==2 and i in (1,2,3):hand=[(-5,-16),(-7,-16),(-4,-13)][i-1]
        backarm=arm((3,-14),grip,False,True,-1)
        frontarm=bow(grip,pull,tilt,draw)+arm((-4,-13),hand,True,True,1)
    # Pose math is unchanged; hand sockets drive the original action tracks.
    upper=costume+backarm+torso(a)+group(head(a),hx,hy)+frontarm
    return l,group(upper,cx,cy,lean*.40)
def svg(contents,cols=8,rows=4,w=144,h=96,scale=1.5,materials=""):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{int(w*cols*scale)}" height="{int(h*rows*scale)}" viewBox="0 0 {w*cols} {h*rows}">'+materials+contents+'</svg>\n'
def generate():
    for sprite in ('hunter','archer'):
        sheets=[[],[]]
        for row in range(4):
            for i in range(8):
                for part,s in enumerate(hero(sprite,row,i)):
                    sheets[part].append(group(s,i*144,row*96))
        for part,name in enumerate(('legs','body')):
            (OUT/f'{sprite}_{name}.svg').write_text(svg(''.join(sheets[part]),materials=ART_DEFS))
        lower,upper=hero(sprite,0,0)
        data='<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="21 2 88 88">'+ART_DEFS+lower+upper+'</svg>\n'
        (OUT/f'{sprite}.svg').write_text(data)
        # The four legacy run cells share the same costume, foot anchor, and scale.
        clips=[]
        poses=[]
        for j in range(4):
            x=88*j
            clips.append(f'<clipPath id="frame{j}"><rect x="{x}" y="0" width="88" height="88"/></clipPath>')
            leg,body=hero(sprite,1,j*2)
            poses.append(f'<g clip-path="url(#frame{j})"><g transform="translate({x-21} -2)">{leg}{body}</g></g>')
        data='<svg xmlns="http://www.w3.org/2000/svg" width="256" height="64" viewBox="0 0 352 88">'+ART_DEFS+'<defs>'+''.join(clips)+'</defs>'+''.join(poses)+'</svg>\n'
        (OUT/f'{sprite}_run.svg').write_text(data)
if __name__=="__main__":generate()
