#!/usr/bin/env python3
"""Sfondo libero, disegnato da zero: dune viola con un sole arancione (60/30/10). crea.py LARGHEZZA ALTEZZA uscita.png"""
import math, random, subprocess, sys
L, A = int(sys.argv[1]), int(sys.argv[2]); random.seed(7); lato = min(L, A); sx, sy = L*.68, A*.42
f = [a+(b-a)*i/6 for i in range(7) for a, b in ((0, 1),)]
def tinta(a, b, t): return "#"+"".join(f"{round(int(a[i:i+2], 16)*(1-t)+int(b[i:i+2], 16)*t):02x}" for i in (1, 3, 5))
s = [f'''<svg xmlns="http://www.w3.org/2000/svg" width="{L}" height="{A}"><defs>
<linearGradient id="c" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#140d22"/><stop offset=".5" stop-color="#3a2766"/><stop offset=".8" stop-color="#8f62c9"/><stop offset="1" stop-color="#d98a7a"/></linearGradient>
<radialGradient id="a"><stop offset="0" stop-color="#f08a3c" stop-opacity=".55"/><stop offset="1" stop-color="#f08a3c" stop-opacity="0"/></radialGradient></defs>
<rect width="{L}" height="{A}" fill="url(#c)"/>''']
for _ in range(170):
    y = random.random()**1.7*A*.5; s.append(f'<circle cx="{random.random()*L:.0f}" cy="{y:.0f}" r="{random.uniform(.5, 1.7)*lato/1400:.2f}" fill="#f6ecf4" opacity="{random.uniform(.2, .9)*(1-y/A*1.8):.2f}"/>')
s.append(f'<circle cx="{sx}" cy="{sy}" r="{lato*.42}" fill="url(#a)"/><circle cx="{sx}" cy="{sy}" r="{lato*.095}" fill="#f5a55f"/>')
for i, t in enumerate(f):
    base, alta = A*(.52+.075*i), A*(.05-.003*i); p = [random.uniform(0, 6.3) for _ in range(3)]
    y = lambda x: base+alta*(math.sin(x/lato*2.1+p[0])+.45*math.sin(x/lato*4.7+p[1])+.12*math.sin(x/lato*11+p[2]))
    s.append(f'<path d="M0 {A}'+"".join(f"L{x} {y(x):.1f}" for x in range(0, L+9, 8))+f'L{L} {A}Z" fill="{tinta("#7650b0", "#140d22", t**.75)}"/>')
subprocess.run(["magick", "svg:-", sys.argv[3]], input="".join(s+["</svg>"]).encode(), check=True)
