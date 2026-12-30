#!/usr/bin/env python3
"""Divide lo sfondo Wilds in due parti, una per schermo, tenendo conto delle misure reali.
Uso: ritaglia.py [mm di cui il Samsung sta piu' in basso del bordo alto del BenQ]"""
import json, os, shutil, sys, subprocess
Q = os.path.dirname(os.path.abspath(__file__)); giu = float(sys.argv[1]) if len(sys.argv) > 1 else 95
ORIG = os.path.expanduser("~/.local/share/Steam/steamapps/workshop/content/431960/3268447414")
base = Q+"/originale"
if not os.path.isdir(base):
    subprocess.run(["frame-tools", "pkg-extract", ORIG+"/scene.pkg", base], check=True, stdout=subprocess.DEVNULL)
    shutil.copy(ORIG+"/project.json", base)
PX = 1440/530; X0 = 30; CORNICE = 20               # pixel per mm, margine sinistro, mm fra i due pannelli
bw = 1440*9/16; sx = X0+bw+CORNICE*PX; sw = 600*PX; sh = sw*9/16
for nome, x, y, w, h in (("benq", X0, 0, bw, 1440), ("samsung", sx, min(giu*PX, 1440-sh), sw, sh)):
    d = f"{Q}/{nome}"; shutil.rmtree(d, ignore_errors=True); shutil.copytree(base, d)
    j = json.load(open(d+"/scene.json", encoding="utf-8-sig"))
    j["general"]["orthogonalprojection"] = {"width": round(w), "height": round(h)}
    for o in j["objects"]:
        a, b, c = map(float, o["origin"].split()); o["origin"] = f"{a-x:.5f} {b-(1440-y-h):.5f} {c:.5f}"
    json.dump(j, open(d+"/scene.json", "w")); print(nome, round(x), round(y), round(w), round(h))
