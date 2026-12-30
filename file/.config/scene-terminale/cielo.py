#!/usr/bin/env python3
"""Fa volare il soggetto di un file dell'utente in un cielo che passa dal giorno alla notte.
Uso: cielo.py file uscita.gif [inizio] [durata] [tolleranza sfondo, predefinita 60]
Lo sfondo viene tolto se il file e' gia' trasparente o se ha un colore uniforme ai bordi."""
import math, random, subprocess, sys, tempfile, glob, os
from PIL import Image, ImageDraw, ImageChops
W, H, Z, N = 90, 100, 3, 80
TAPPE = [(0, (74,150,214), (176,220,240)), (.25, (70,140,205), (190,222,235)), (.42, (74,70,130), (244,150,96)),
         (.55, (14,20,48), (40,54,104)), (.8, (10,16,40), (34,48,96)), (.92, (92,96,160), (246,184,150)), (1, (74,150,214), (176,220,240))]
mix = lambda a, b, u: tuple(round(x+(y-x)*u) for x, y in zip(a, b))
def colori(p):
    for (a, s1, b1), (b, s2, b2) in zip(TAPPE, TAPPE[1:]):
        if a <= p <= b: u = (p-a)/(b-a); return mix(s1, s2, u), mix(b1, b2, u)
def cielo(t):
    p = t/N; su, giu = colori(p); im = Image.new("RGB", (W, H)); d = ImageDraw.Draw(im)
    for y in range(H): d.line((0, y, W, y), fill=mix(su, giu, (y//7*7)/H))
    buio = max(0, min(1, 1-abs(p-.68)/.2)); r = random.Random(7)
    for i in range(45):
        x, y, f = r.randrange(W), r.randrange(75), r.randrange(8)
        if (t+f) % 8: d.point((x, y), fill=mix(im.getpixel((x, y)), (240,244,255), buio))
    a = math.pi*(p+.07)*2  # sole e luna girano opposti
    for k, col in ((0, (255,226,130)), (math.pi, (236,234,214))):
        x, y = W/2-38*math.cos(a+k), 62-48*math.sin(a+k)
        if y < H:
            m = Image.new("L", (W, H), 0); dm = ImageDraw.Draw(m); dm.ellipse((x-6, y-6, x+6, y+6), fill=255)
            if k: dm.ellipse((x-1, y-7, x+8, y+3), fill=0)
            im.paste(col, (0, 0, W, H), m)
    for piano, (y0, giri, q) in enumerate(((66, 1, .35), (78, 2, .55), (90, 3, .75))):
        c = mix(giu, mix((255,255,255), (60,74,120), buio), q)
        for x, dy, rr in ((8, 0, 11), (30, 4, 9), (52, -2, 12), (76, 3, 10)):
            xx = (x+piano*13-giri*W*p) % W
            for g in (-W, 0, W): d.ellipse((xx+g-rr*1.5, y0+dy, xx+g+rr*1.5, y0+dy+rr*2), fill=c)
        d.rectangle((0, min(H, y0+13), W, H), fill=c)
    return im, buio
def ritaglia(im, toll):
    im = im.convert("RGBA")
    if im.getchannel("A").getextrema()[0] > 250:
        w, h = im.size; rgb = im.convert("RGB")
        bordo = sorted(rgb.getpixel(q) for q in ((0,0), (w-1,0), (0,h-1), (w-1,h-1), (w//2,0), (0,h//2), (w-1,h//2)))[3]
        diff = ImageChops.difference(rgb, Image.new("RGB", (w, h), bordo)).split()
        m = ImageChops.lighter(ImageChops.lighter(diff[0], diff[1]), diff[2]).point(lambda v: 255 if v > toll else 0)
        im.putalpha(m)
    return im
def main():
    src, out = sys.argv[1:3]; ini, dur, toll = (sys.argv[3:]+["0", "4", "60"][len(sys.argv)-3:])[:3]
    with tempfile.TemporaryDirectory() as T:
        subprocess.run(["ffmpeg", "-v", "error", "-ss", ini, "-t", dur, "-i", os.path.abspath(src), "-vf", "fps=10,scale='min(480,iw)':-1:flags=neighbor", "-pix_fmt", "rgba", T+"/%04d.png"], check=True)
        q = [ritaglia(Image.open(f), int(toll)) for f in sorted(glob.glob(T+"/*.png"))]
    box = None
    for i in q:
        b = i.getchannel("A").getbbox()
        if b: box = b if not box else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
    if not box: sys.exit("Non trovo il soggetto: prova con una tolleranza piu' bassa")
    k = min(70/(box[2]-box[0]), 58/(box[3]-box[1])); dim = (max(1, round((box[2]-box[0])*k)), max(1, round((box[3]-box[1])*k)))
    q = [i.crop(box).resize(dim, Image.BOX) for i in q]; giro = q+q[-2:0:-1]  # avanti e indietro: nessun salto
    fine = []
    for t in range(N):
        im, buio = cielo(t); s = giro[t % len(giro)]; a = s.getchannel("A").point(lambda v: 255 if v > 127 else 0)
        s = Image.blend(s.convert("RGB"), Image.new("RGB", dim, (30,44,92)), .3*buio)
        im.paste(s, (round((W-dim[0])/2+5*math.sin(2*math.pi*t/N)), round(42-dim[1]/2+4*math.sin(6*math.pi*t/N))), a)
        fine.append(im.resize((W*Z, H*Z), Image.NEAREST))
    g = [f.quantize(255, dither=Image.Dither.NONE) for f in fine]
    g[0].save(out, save_all=True, append_images=g[1:], duration=100, loop=0)
main()
