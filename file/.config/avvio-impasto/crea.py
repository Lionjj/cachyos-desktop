#!/usr/bin/env python3
"""Disegna l'animazione della schermata di avvio: anello lilla che gira, con la punta arancione (60/30/10)."""
import math, os, subprocess, tempfile
QUI = os.path.dirname(os.path.realpath(__file__))+"/immagini"; N, L, R = 60, 160, 56
def punto(a, r=R): return L/2+r*math.sin(a), L/2-r*math.cos(a)
with tempfile.TemporaryDirectory() as t:
    for i in range(N):
        testa = 2*math.pi*i/N; pezzi = [f'<circle cx="{L/2}" cy="{L/2}" r="{R}" fill="none" stroke="#4a3c63" stroke-width="5"/>']
        lungo = 1.5+.9*math.sin(2*math.pi*i/N)               # la scia si allunga e si accorcia
        for k in range(40):                                  # sfuma verso la coda
            a0, a1 = testa-lungo*(k+1)/40, testa-lungo*k/40+.01; (x0, y0), (x1, y1) = punto(a0), punto(a1)
            pezzi.append(f'<path d="M{x0:.2f} {y0:.2f}A{R} {R} 0 0 1 {x1:.2f} {y1:.2f}" fill="none" stroke="#a98bfa" stroke-opacity="{(1-k/40)**1.3:.3f}" stroke-width="5"/>')
        x, y = punto(testa); pezzi.append(f'<circle cx="{x:.2f}" cy="{y:.2f}" r="6.5" fill="#f08a3c"/>')
        open(f"{t}/{i+1:04}.svg", "w").write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{L}" height="{L}">{"".join(pezzi)}</svg>')
    for f in sorted(os.listdir(t)):
        subprocess.run(["magick", "-background", "none", f"{t}/{f}", f"PNG32:{QUI}/throbber-{f[:4]}.png"], check=True)
