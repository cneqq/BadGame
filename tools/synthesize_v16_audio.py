#!/usr/bin/env python3
"""Regenerate the original v16 movement, loot and Night Plain sounds (no samples)."""
from pathlib import Path
import math, random, subprocess, tempfile
from synthesize_audio import RATE, TAU, OUT, slide, strike, write_wav

SFX={"step":(.119,.095), "rung":(.205,.15), "drop":(.252,.17), "drink":(.48,.22),
     "coin":(.275,.17), "level_up":(.67,.26), "fury":(.54,.25),
     "night_chain":(.66,.27), "night_mist":(.79,.25), "night_slam":(.62,.29)}

def shaped(t, at, length):
    u=(t-at)/length
    return math.sin(math.pi*u)**2 if 0<u<1 else 0.

def make(name):
    length,peak=SFX[name]; rng=random.Random(38491+list(SFX).index(name))
    low=mid=high=0.; out=[]
    for i in range(round(RATE*length)):
        t=i/RATE; n=rng.uniform(-1,1)
        low+=.032*(n-low); mid+=.20*(n-mid); high+=.55*(n-high)
        b=mid-low; h=high-mid
        if name=="step":
            y=(low+1.4*b)*math.exp(-t/.019)+.52*slide(t,150,78,32)*math.exp(-t/.024)+.23*b*shaped(t,.030,.059)
        elif name=="rung":
            y=.65*strike(t,251,.031)+.40*strike(t+.0003,632,.018)+1.2*b*math.exp(-t/.022)+.18*strike(t-.044,518,.022)
        elif name=="drop":
            y=b*shaped(t,0,.20)+.21*slide(t,340,122,16)*shaped(t,0,.18)+.49*strike(t,289,.020)
        elif name=="drink":
            # A cork followed by two soft glugs, not another purchase bell.
            y=.45*strike(t,725,.018)+sum(shaped(t,a,d)*(.82*slide(max(0,t-a),110,590,19)+.53*b) for a,d in [(.051,.102),(.204,.143)])+.24*strike(t-.31,900,.036,True)
        elif name=="coin":
            y=.80*strike(t,1354,.046,True)+.57*strike(t-.027,1790,.058,True)+.16*h*math.exp(-t/.018)
        elif name=="level_up":
            y=sum(w*strike(t-a,f,.122,True) for a,f,w in [(0,392,.74),(.10,523,.72),(.19,659,.69),(.29,784,.76)])
        elif name=="fury":
            y=(1.03*b+.55*slide(t,77,184,5)+.19*math.sin(TAU*154*t))*shaped(t,0,.41)+.29*strike(t-.102,96,.115)
        elif name=="night_chain":
            y=sum((.48*strike(t-a,f,.036,True)+.29*strike(t-a,f*1.41,.03,True)) for a,f in [(0,713),(.058,939),(.106,819),(.143,1050),(.204,681),(.289,508)])+1.15*(b+.3*h)*shaped(t,.145,.22)
        elif name=="night_mist":
            y=(3.1*low+.98*b+.20*h+.21*math.sin(TAU*182*t))*(shaped(t,0,.61)+.25*shaped(t,.42,.34))
        else:
            y=1.05*slide(t,227,54,30)*math.exp(-t/.115)+2.4*(low+b*.55)*math.exp(-t/.17)+.27*strike(t-.10,93,.13)+.6*low*shaped(t,.23,.27)
        out.append(y*max(0.,min(1.,t/.003,(length-t)/.03)))
    out[0]=out[-1]=0.; scale=peak/max(map(abs,out)); return [x*scale for x in out]

def night():
    rng=random.Random(120036); low=mid=0.; out=[]; count=RATE*8; over=RATE//2
    for i in range(count+over):
        t=i/RATE; n=rng.uniform(-1,1); low+=.016*(n-low); mid+=.145*(n-mid)
        air=low*(1+.16*math.cos(TAU*t/4))+.09*mid+.012*math.sin(TAU*118*t)+.010*math.sin(TAU*177*t)
        cricket=0.
        for at, pitch in [(1.26,1775),(3.68,1630),(6.1,1830)]:
            k=t-at
            if 0<k<.42: cricket+=shaped(t,at,.42)*(.45+.55*math.cos(TAU*16*k))**3*.038*math.sin(TAU*(pitch*k+47*k*k))
        whistle=.027*(shaped(t,4.6,.48)+.72*shaped(t,5.15,.275))*math.sin(TAU*338*t+.81*math.sin(4*t))
        out.append(air+cricket+whistle)
    for i in range(over):
        w=.5-.5*math.cos(math.pi*i/over);out[i]=(1-w)*out[count+i]+w*out[i]
    out=out[:count]; scale=.20/max(map(abs,out));return [x*scale for x in out]

def main():
    for name in SFX: write_wav(OUT/(name+'.wav'),make(name))
    with tempfile.TemporaryDirectory() as work:
        wav=Path(work)/'night.wav';write_wav(wav,night())
        subprocess.run(['ffmpeg','-v','error','-y','-nostdin','-fflags','+bitexact','-i',str(wav),'-map_metadata','-1','-c:a','libvorbis','-flags:a','+bitexact','-q:a','2','-serial_offset','139','-fflags','+bitexact',str(OUT/'bed_night.ogg')],check=True)
if __name__=='__main__': main()
