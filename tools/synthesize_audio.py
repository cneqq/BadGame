#!/usr/bin/env python3
"""Regenerate BadGame's original miniature acoustic palette. No sample library.
Usage: python3 tools/synthesize_audio.py  (FFmpeg/libvorbis encodes stage beds.)
"""
import math
import random
import struct
import subprocess
import tempfile
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
RATE = 24000
TAU = 2 * math.pi
SFX = {
    "tap": (.095, .18), "purchase": (.45, .26), "swing": (.235, .28),
    "arrow": (.225, .25), "hit": (.155, .27), "hurt": (.265, .28),
    "mark": (.56, .28), "frost": (.53, .24), "jump": (.16, .20),
    "land": (.19, .23), "victory": (1.14, .30), "defeat": (.99, .27),
}


def tone(hz, t, phi=0):
    return math.sin(TAU * hz * t + phi)


def strike(t, hz, decay=.13, bell=False):
    if t < 0:
        return 0
    phase = TAU * hz * t
    attack = min(1., t / .004)
    fundamental = math.sin(phase) * math.exp(-t/decay)
    if bell:
        tail = math.sin(2.71*phase)*.24*math.exp(-t/(decay*.54)) + math.sin(4.09*phase)*.12*math.exp(-t/(decay*.31))
    else:
        tail = math.sin(2*phase)*.23*math.exp(-t/(decay*.60)) + math.sin(3*phase)*.10*math.exp(-t/(decay*.41))
    return attack * (fundamental + tail)


def slide(t, start, end, rate):
    # Analytic frequency glide, keeps phase continuous.
    return math.sin(TAU * (end*t + (start-end)*(1-math.exp(-rate*t))/rate))


def foley(key):
    length, peak = SFX[key]
    r = random.Random(1837 + list(SFX).index(key))
    low = mid = old = 0.
    a = []
    for i in range(round(RATE*length)):
        t = i/RATE
        x = r.uniform(-1, 1)
        low += .027*(x-low)
        mid += .28*(x-mid)
        hiss = x-mid
        body = mid-low
        if key == "swing":
            arc = math.exp(-((t-.085)/.05)**2)
            v = arc*(1.55*body+.11*hiss) + .25*slide(t,640,170,8)*math.exp(-((t-.11)/.064)**2)
        elif key == "arrow":
            v = .81*slide(t,495,180,29)*math.exp(-t/.044) + .38*strike(t,632,.03) + .96*body*math.exp(-((t-.051)/.039)**2) + .16*hiss*math.exp(-t/.02)
        elif key == "hit":
            v = slide(t,338,102,51)*math.exp(-t/.040) + 1.25*body*math.exp(-t/.026) + .34*strike(t,418,.022)
        elif key == "hurt":
            v = slide(t,212,90,25)*math.exp(-t/.072) + .56*strike(t-.048,133,.073) + .63*body*math.exp(-t/.059)
        elif key == "frost":
            v = sum(w*strike(t-on,f,d,True) for on,f,d,w in [(0,1480,.14,.56),(.025,1960,.14,.39),(.063,2472,.15,.25),(.092,988,.19,.28)]) + .55*body*math.exp(-((t-.047)/.052)**2)
        elif key == "mark":
            v = .72*slide(t,345,196,12)*math.exp(-t/.12) + .48*strike(t-.088,392,.16,True) + .26*strike(t-.11,588,.12) + .58*body*math.exp(-((t-.04)/.029)**2)
        elif key == "jump":
            v = slide(t,160,346,15)*math.exp(-t/.045) + .80*body*math.exp(-((t-.052)/.032)**2)
        elif key == "land":
            v = .85*slide(t,196,69,55)*math.exp(-t/.051) + .90*body*math.exp(-t/.044) + .18*hiss*math.exp(-t/.014)
        elif key == "tap":
            v = strike(t,725,.017) + .34*strike(t,1065,.026)
        elif key == "purchase":
            v = .73*strike(t,990,.087,True) + .88*strike(t-.084,1485,.12,True) + .20*strike(t-.102,1980,.07)
        elif key == "victory":
            v = sum(w*strike(t-on,f,d) for on,f,d,w in [(0,392,.14,.63),(.115,494,.15,.65),(.235,587,.19,.67),(.405,784,.25,.75),(.407,392,.27,.39),(.42,494,.30,.28)])
        else:
            v = sum(w*strike(t-on,f,d) for on,f,d,w in [(0,330,.17,.72),(.185,294,.19,.70),(.395,220,.25,.76),(.40,165,.25,.37)])
        gate = min(1, t/.003, (length-t)/.018)
        # One-pole DC blocker; end in digital silence.
        value = (v - old*.002) * gate
        old += .002 * (v-old)
        a.append(value)
    a[0] = a[-1] = 0
    gain = peak / max(map(abs,a))
    return [v*gain for v in a]


def atmos(zone, duration=8.):
    r = random.Random(2411+zone)
    low = wand = mid = 0.
    samples, overlap = int(RATE*duration), int(RATE*.65)
    a = []
    for i in range(samples+overlap):
        t = i/RATE
        n = r.uniform(-1,1)
        low += .010*(n-low)
        mid += .070*(n-mid)
        wand += .00024*(n-wand)
        if zone == 0:
            wind = (.58+.18*tone(.25,t)+.10*tone(.625,t))*(low+.36*mid+2.6*wand)
            birds = 0.
            for on,pitch in [(1.74,1430),(2.01,1720),(5.67,1485)]:
                age=t-on
                if 0 <= age < .17:
                    birds += .033*math.sin(math.pi*age/.17)**2 * math.sin(TAU*(pitch*age+1700*age**2))
            v = wind+birds
        elif zone == 1:
            room = (.042*tone(76,t)+.022*tone(114,t,.3))*(.78+.22*tone(.375,t)) + .66*low+2.0*wand
            drops = 0.
            for on,pitch in [(1.31,785),(4.57,652),(6.09,991)]:
                drops += .105*strike(t-on,pitch,.092,True)+.035*strike(t-on-.125,pitch,.081,True)
            v = room+drops
        else:
            air = .79*low+.17*mid+2.25*wand+(.021*tone(181,t)+.016*tone(272,t))*(.5+.34*tone(.25,t))
            ice = 0.
            for on,pitch in [(.98,1108.7),(3.09,830.6),(5.64,1244.5)]:
                ice += .064*strike(t-on,pitch,.32,True)+.022*strike(t-on-.076,pitch*1.5,.24,True)
            v=air+ice
        a.append(v)
    # First samples continue the actual signal after the last sample, fading to the
    # natural beginning. No fade-to-silence pulse or abrupt restart at the loop.
    for i in range(overlap):
        w = .5-.5*math.cos(math.pi*i/overlap)
        a[i] = a[samples+i]*(1-w) + a[i]*w
    a = a[:samples]
    g = .22/max(map(abs,a))
    return [v*g for v in a]


def write_wav(path, data):
    with wave.open(str(path), "wb") as w:
        w.setparams((1,2,RATE,0,"NONE","not compressed"))
        w.writeframes(struct.pack("<%dh" % len(data), *(round(32767*x) for x in data)))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name in SFX:
        write_wav(OUT/(name+".wav"), foley(name))
    with tempfile.TemporaryDirectory() as work:
        wav = Path(work)/"bed.wav"
        for zone,name in enumerate(("plain","cave","ice")):
            write_wav(wav, atmos(zone))
            subprocess.run(["ffmpeg","-v","error","-nostdin","-y","-fflags","+bitexact","-i",str(wav),
                    "-map_metadata","-1","-c:a","libvorbis","-flags:a","+bitexact","-q:a","2",
                    "-serial_offset","137","-fflags","+bitexact",str(OUT/("bed_"+name+".ogg"))],check=True)
    print("12 one-shots and three seamless 8-second environment loops written.")


if __name__ == "__main__":
    main()
