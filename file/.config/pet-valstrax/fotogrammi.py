#!/usr/bin/env python3
"""Ricava i fotogrammi dell'animaletto dal disegno fornito dall'utente (originale.png)."""
import os
from PIL import Image
Q = os.path.dirname(os.path.abspath(__file__)); L, A, MX, MY = 53, 52, 3, 7
src = Image.open(Q+"/originale.png").convert("RGBA"); src = src.crop(src.getbbox()).resize((47, 45), Image.NEAREST)
BASE = {(x, y): src.getpixel((x, y))[:3] for x in range(47) for y in range(45) if src.getpixel((x, y))[3] > 127}
ROSSI = {(152,0,0): 0, (204,0,0): 1}
LUCE = {-1: ((60,14,18), (84,16,22)), 0: ((152,0,0), (204,0,0)), 1: ((214,20,34), (255,60,60)), 2: ((255,62,62), (255,170,140))}
OCCHIO = {(10,33), (9,34), (10,34), (11,34), (8,35), (9,35), (10,35), (9,36), (7,37), (5,38)}
PUNTE = ((19,0), (37,0), (45,2), (46,12), (12,1))
def foto(giu=0, ali=0, coda=0, luce=0, chiuso=False, salto=0, scintille=None):
    im = Image.new("RGBA", (L, A)); p = im.load()
    def metti(x, y, c):
        if 0 <= x < L and 0 <= y < A: p[x, y] = c+(255,)
    for (x, y), c in sorted(BASE.items(), key=lambda q: q[0][1]):
        if c in ROSSI: c = LUCE[luce][ROSSI[c]]
        if chiuso and (x, y) in OCCHIO: c = (20,20,24) if y == 35 or (x, y) == (10,34) else (119,140,153)
        dx = dy = 0
        if y < 24: dy += giu                      # il respiro abbassa ali e dorso
        if ali and y < 18:                        # le ali si aprono verso l'esterno
            q = (18-y)*ali/12; dx = -round(q) if x < 23 else round(q)
        if x >= 38 and 25 <= y <= 38: dy -= coda  # punta della coda
        metti(x+MX+dx, y+MY+dy-salto, c)
    if scintille is not None:
        for i, (x, y) in enumerate(PUNTE):
            k = (scintille+i*2) % 5; s = -1 if x < 23 else 1
            for n, c in ((0, (255,190,150)), (1, (255,60,60)), (2, (190,10,30))):
                if k+n < 6: metti(x+MX+s*(1+(k+n)//3), y+MY-2-k+n*2-salto, c)
    return im
F = [foto(), foto(giu=1), foto(chiuso=True), foto(coda=1), foto(ali=1, luce=1), foto(ali=2, luce=2, scintille=0),
     foto(ali=2, luce=2, scintille=1), foto(ali=2, luce=1, scintille=2), foto(ali=1, luce=2, salto=2, scintille=3), foto(ali=2, luce=2, salto=3, scintille=4),
     foto(giu=1, chiuso=True, luce=-1), foto(giu=2, chiuso=True, luce=-1), foto(giu=1, coda=1)]
f = Image.new("RGBA", (L*len(F), A)); [f.paste(i, (n*L, 0)) for n, i in enumerate(F)]; f.save(Q+"/valstrax.png")
