#!/usr/bin/env python3
"""Disegna le animazioni della schermata di avvio, nei colori della tavolozza in uso.
crea.py [alba|alba-cometa|cometa|valstrax|anello ...]     senza nomi: tutte
Ognuna finisce in immagini/NOME: fotogrammi c-0000.png... (entrata, poi ciclo) o strati a tutto schermo, piu' dati.script."""
import json, math, os, random, shutil, sys
from multiprocessing import Pool
import cairo
QUI = os.path.dirname(os.path.realpath(__file__)); H = os.path.expanduser("~")
TUTTE = ["alba", "alba-cometa", "cometa", "valstrax", "anello"]
try: _c = json.load(open(H+"/.local/state/colori-desktop.json"))
except (OSError, ValueError): _c = {}
esa = lambda h: tuple(int(h[i:i+2], 16)/255 for i in (1, 3, 5))
mix = lambda a, b, t: tuple(x*(1-t)+y*t for x, y in zip(a, b))
ACC, CON = esa(_c.get("accento", "#a98bfa")), esa(_c.get("contrasto", "#f08a3c"))
BUIO = mix((0, 0, 0), ACC, .14); FONDO = mix(BUIO, ACC, .13); BIANCO = (1, .96, .93)
FPS = 25
liscio = lambda t: (lambda t: t*t*(3-2*t))(max(0, min(1, t)))

def tela(l, a):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, l, a); return s, cairo.Context(s)
def alone(c, x, y, r, col, forza):
    g = cairo.RadialGradient(x, y, 0, x, y, r)
    for k in range(9): g.add_color_stop_rgba(k/8, *col, forza*(1-k/8)**2.2)
    c.set_source(g); c.arc(x, y, r, 0, 7); c.fill()

def nastro(c, l, a, punti):
    """Scia senza giunture: quadrilateri con i lati in comune, disegnati a 3x senza sfumare i bordi e poi rimpiccioliti.
    punti: (x, y, larghezza, colore, opacita') dal fondo alla testa."""
    if len(punti) < 2: return
    xs, ys = [p[0] for p in punti], [p[1] for p in punti]; x0, y0 = max(0, int(min(xs))-20), max(0, int(min(ys))-20)
    w, h = min(l, int(max(xs))+20)-x0, min(a, int(max(ys))+20)-y0
    if w < 1 or h < 1: return
    s, k = tela(w*3, h*3); k.scale(3, 3); k.translate(-x0, -y0); k.set_antialias(cairo.ANTIALIAS_NONE); k.set_operator(cairo.OPERATOR_SOURCE); lati = []
    for i, p in enumerate(punti):
        a_, b_ = punti[max(0, i-1)], punti[min(len(punti)-1, i+1)]; dx, dy = b_[0]-a_[0], b_[1]-a_[1]; L = math.hypot(dx, dy) or 1; m = p[2]/2
        lati.append(((p[0]-dy/L*m, p[1]+dx/L*m), (p[0]+dy/L*m, p[1]-dx/L*m)))
    for i in range(len(punti)-1):
        k.move_to(*lati[i][0]); k.line_to(*lati[i+1][0]); k.line_to(*lati[i+1][1]); k.line_to(*lati[i][1]); k.close_path(); k.set_source_rgba(*punti[i][3], max(0, min(1, punti[i][4]))); k.fill()
    c.save(); c.translate(x0, y0); c.scale(1/3, 1/3); c.set_source_surface(s, 0, 0); c.get_source().set_filter(cairo.FILTER_BEST); c.paint(); c.restore()

# ── Cometa ─────────────────────────────────────────────────────────────────────
CL, CA, CE, CC = 1000, 700, 65, 50
R0 = 155
def via(t):
    """Dove sta la cometa: scende a spirale fino all'anello e lo prende di tangente, poi ci gira sopra (un giro ogni ciclo)."""
    w = 2*math.pi/CC; u = max(0, 1-t/38); r = R0+525*u**2.3; a = -math.pi/2+w*(t-38)-1.9*u**1.8
    return CL/2+r*math.cos(a), CA/2+r*math.sin(a)
def cometa(i, dove):
    s, c = tela(CL, CA); c.set_line_cap(cairo.LINE_CAP_ROUND)
    chiuso = liscio((i-38)/CC*1.0) if i < 38+CC else 1
    # l'anello che la cometa lascia dietro di se'
    if i > 38:
        polso = .5+.5*math.sin(2*math.pi*(i-CE)/CC)
        alone(c, CL/2, CA/2, 290, ACC, .20*chiuso*(.7+.3*polso))
        c.set_source_rgba(*ACC, .55+.15*polso*chiuso); c.set_line_width(8)
        c.new_path(); c.arc(CL/2, CA/2, R0, -math.pi/2, -math.pi/2+2*math.pi*min(1, (i-38)/CC)); c.stroke()
    # scia: arancione in testa, lilla in coda
    nastro(c, CL, CA, [(*via(i-q*22.4), 2+13*(1-q)**1.3, mix(CON, ACC, min(1, q*1.5)), (1-q)**1.4*.95) for q in (k/260 for k in range(260, -1, -1)) if i-q*22.4 > -6])
    caso = random.Random(4)                             # scintille che si staccano e cadono; si ripetono a ogni ciclo
    for n in range(46):
        nato = caso.random()*CC; vita = 12+caso.random()*16; dx, dy = caso.uniform(-1.5, 1.5), caso.uniform(-1.2, .9); g = caso.uniform(1.2, 3.4)
        eta = (i-nato) % CC
        if eta < vita and i-eta > 2:
            x, y = via(i-eta); q = eta/vita; c.set_source_rgba(*mix(BIANCO, CON, min(1, q*2.2)), (1-q)*.9); c.arc(x+dx*eta, y+dy*eta+.045*eta*eta, g*(1-q*.6), 0, 7); c.fill()
    x, y = via(i); alone(c, x, y, 62, CON, .75); alone(c, x, y, 17, BIANCO, 1); c.set_source_rgb(*BIANCO); c.arc(x, y, 6.5, 0, 7); c.fill()
    s.write_to_png(dove)

# ── Valstrax ───────────────────────────────────────────────────────────────────
VP, VE, VC = 10, 70, 48                                 # lato del pixel, entrata, ciclo
VL, VA = 73, 66
def valstrax(i, dove):
    from PIL import Image
    f = Image.open(H+"/.config/pet-valstrax/valstrax.png").convert("RGBA"); s, c = tela(VL*VP, VA*VP); c.set_antialias(cairo.ANTIALIAS_NONE)
    # fotogrammi del disegno: fermo, poi le ali che si accendono e tornano calme
    if i < VE: q = 0 if i < 52 else 4
    else: q = [5, 6, 7, 8, 9, 5, 6, 7, 4, 4, 0, 1, 1, 0, 0, 4][(i-VE)//3]
    acceso = 0 if i < 46 else 1; px = f.crop((q*53, 0, q*53+53, 52)).load(); caso = random.Random(9)
    forte = {4: .45, 5: .8, 6: 1, 7: .8, 8: 1, 9: .9}.get(q, .15)*min(1, max(0, (i-46)/14))
    if forte: alone(c, VL*VP*.6, VA*VP*.42, 330, CON, .30*forte)
    c.set_antialias(cairo.ANTIALIAS_NONE)
    for y in range(52):
        for x in range(53):
            quando = 2+(51-y)*.62+caso.random()*12      # si accende dal basso, un po' a caso
            r, g, b, a = px[x, y]
            if a < 128 or i < quando: continue
            col = (r/255, g/255, b/255)
            if r > 60 and r > 1.7*max(g, b): col = mix(mix((0, 0, 0), CON, .35+.65*r/255), BIANCO, g/255*.8) if acceso else mix(BUIO, CON, .3)
            elif r > 230 and g > 130 and b < 200: col = mix(CON, BIANCO, .55)
            nuovo = 1-(i-quando)/7
            if nuovo > 0: col = mix(col, mix(CON, BIANCO, .35), nuovo)
            c.set_source_rgb(*col); c.rectangle((x+10)*VP, (y+10)*VP, VP, VP); c.fill()
    s.write_to_png(dove)

# ── Anello (il primo) ──────────────────────────────────────────────────────────
def anello(i, dove):
    L, R, N = 200, 56, 50; s, c = tela(L, L); m = L/2; c.set_line_width(5)
    c.set_source_rgba(*mix(BUIO, ACC, .35)); c.arc(m, m, R, 0, 7); c.stroke(); testa = 2*math.pi*i/N-math.pi/2; lungo = 1.5+.9*math.sin(2*math.pi*i/N)
    for k in range(40): c.set_source_rgba(*ACC, (1-k/40)**1.3); c.arc(m, m, R, testa-lungo*(k+1)/40, testa-lungo*k/40+.01); c.stroke()
    c.set_source_rgb(*CON); c.arc(m+R*math.cos(testa), m+R*math.sin(testa), 6.5, 0, 7); c.fill(); s.write_to_png(dove)

# ── Alba sulle dune: strati a tutto schermo ────────────────────────────────────
def alba(dove, con_cometa):
    L, A = 1920, 1080; caso = random.Random(7)
    s, c = tela(L, A); g = cairo.LinearGradient(0, 0, 0, A)
    for p, k in ((0, .02), (.45, .10), (.62, .22)): g.add_color_stop_rgb(p, *mix(BUIO, ACC, k))
    c.set_source(g); c.paint()
    for _ in range(260):
        y = caso.random()**1.5*A*.55; c.set_source_rgba(*BIANCO, caso.uniform(.2, .95)*(1-y/A*1.5)); c.arc(caso.random()*L, y, caso.uniform(.6, 1.9), 0, 7); c.fill()
    s.write_to_png(dove+"/notte.png")
    s, c = tela(L, int(A*.66)); g = cairo.LinearGradient(0, 0, 0, A*.6)          # la luce che sale dall'orizzonte
    for p, col, a in ((0, ACC, 0), (.45, ACC, .30), (.75, mix(ACC, CON, .5), .55), (1, CON, .8)): g.add_color_stop_rgba(p, *col, a)
    c.set_source(g); c.paint(); s.write_to_png(dove+"/chiarore.png")
    s, c = tela(760, 760); alone(c, 380, 380, 380, CON, .85); g = cairo.LinearGradient(0, 280, 0, 480); g.add_color_stop_rgb(0, *mix(CON, BIANCO, .55)); g.add_color_stop_rgb(1, *CON)
    c.set_source(g); c.arc(380, 380, 100, 0, 7); c.fill(); s.write_to_png(dove+"/sole.png")
    onde = [[caso.uniform(0, 6.3) for _ in range(3)] for _ in range(6)]
    for nome, luce in (("dune", 0), ("dune-luce", 1)):
        s, c = tela(L, int(A*.52)); y0 = A*.48
        for i, p in enumerate(onde):
            t = i/5; f = lambda x: A*(.555+.077*i)-y0+A*(.045-.003*i)*(math.sin(x/A*2.1+p[0])+.45*math.sin(x/A*4.7+p[1])+.12*math.sin(x/A*11+p[2]))
            c.move_to(0, A); [c.line_to(x, f(x)) for x in range(0, L+7, 6)]; c.line_to(L, A); c.close_path()
            buio, chiaro = mix(BUIO, ACC, .20*(1-t)+.01), mix(mix(BUIO, ACC, .72*(1-t)**1.1+.06), CON, .16*(1-t))
            c.set_source_rgb(*(chiaro if luce else buio)); c.fill_preserve()
            if luce: c.save(); c.clip(); c.new_path(); [c.line_to(x, f(x)) for x in range(0, L+7, 6)]; g = cairo.LinearGradient(0, 0, L, 0); [g.add_color_stop_rgba(q, *mix(CON, BIANCO, .3), a) for q, a in ((.1, 0), (.5, .75*(1-t)), (.9, 0))]; c.set_source(g); c.set_line_width(5); c.stroke(); c.restore()
            c.new_path()
        s.write_to_png(dove+f"/{nome}.png")
    if con_cometa:
        s, c = tela(1500, 620); c.scale(1500/620, 1); alone(c, 310, 310, 310, mix(CON, BIANCO, .35), 1); s.write_to_png(dove+"/lampo.png")

# La caduta: un fotogramma ogni cinquantesimo di secondo, sul riquadro in alto a sinistra dello schermo
KL, KA, CADE, RESTA = 1240, 700, 40, 46
def rotta(q):
    """q da 0 (entra in cielo) a 1 (dietro le dune): quasi dritta, si incurva e accelera un po' verso terra."""
    q = max(-.2, q); s = .82*q+.18*q*abs(q); a, b, d = (130, -40), (640, 210), (962, 712)
    return tuple((1-s)**2*a[k]+2*s*(1-s)*b[k]+s*s*d[k] for k in (0, 1))
def caduta(i, dove):
    s, c = tela(KL, KA); q = i/CADE; caso = random.Random(11); viva = q <= 1
    nasce = liscio(q/.22)                               # prende fuoco entrando nell'aria
    vampa = 1+.22*math.sin(i*1.9)+.14*math.sin(i*3.7+1) # brucia in modo irregolare
    # traccia di fumo luminoso: resta in cielo, si allarga, si sposta e si spegne
    for k in range(150):
        p = k/150
        if p > min(q, 1): break
        eta = (q-p)*CADE/50; forza = math.exp(-eta*3.1)*liscio(p/.25)*(.75+.25*math.sin(k*.9+2))
        if forza < .02: continue
        (x0, y0), (x1, y1) = rotta(p), rotta(p+1/150); vento = eta*eta*26; onda = 5*eta*math.sin(k*.37)
        c.move_to(x0+vento+onda, y0-vento*.3); c.line_to(x1+vento+onda, y1-vento*.3); c.set_line_width(2+13*eta); c.set_source_rgba(*mix(CON, ACC, min(1, eta*2.6)), .34*forza); c.stroke()
    # coda ardente: corta, sottile in fondo, quasi bianca vicino alla testa
    lunga = .38*nasce
    for grosso, col, op in ((22, CON, .24), (10.5, mix(CON, BIANCO, .25), .6), (4.4, BIANCO, .97)):
        nastro(c, KL, KA, [(*rotta(q-lunga*f), max(.6, grosso*(1-f)**.8*(.9+.1*vampa)), mix(col, ACC, f**1.5*.8), op*(1-f)**1.6*nasce)
                           for f in (k/160 for k in range(160, -1, -1)) if -.1 <= q-lunga*f <= 1])
    # frammenti: si staccano, rallentano nell'aria e cadono
    for _ in range(70):
        p = caso.uniform(.12, .98); vita = caso.uniform(.18, .62); spinta = caso.uniform(.25, .75); lato = caso.gauss(0, 38); g = caso.uniform(.8, 2.3); eta = (q-p)*CADE/50
        if not 0 < eta < vita: continue
        (x, y), (x2, y2) = rotta(p), rotta(p+.02); vx, vy = (x2-x)*62*spinta, (y2-y)*62*spinta; m = 1-math.exp(-eta*4.5); f = eta/vita
        X, Y = x+vx*m/4.5*1.0+lato*eta, y+vy*m/4.5*1.0+150*eta*eta; c.move_to(X, Y); c.line_to(X-vx*.012*(1-m), Y-vy*.012*(1-m)-1)
        c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_width(g*(1-f*.6)); c.set_source_rgba(*mix(BIANCO, CON, min(1, f*2)), (1-f)**1.2); c.stroke(); c.set_line_cap(cairo.LINE_CAP_BUTT)
    if viva:
        x, y = rotta(q); alone(c, x, y, 120*vampa*nasce+1, CON, .55*nasce); alone(c, x, y, 34*vampa*nasce+1, mix(CON, BIANCO, .6), .95*nasce)
        (xa, ya) = rotta(q-.02); an = math.atan2(y-ya, x-xa); c.save(); c.translate(x, y); c.rotate(an); c.scale(1.9, 1); c.set_source_rgba(*BIANCO, nasce); c.arc(-1.5, 0, 5.2, 0, 7); c.fill(); c.restore()
    else:                                               # impatto: braci che saltano da dietro la duna
        eta = (i-CADE)/50
        for _ in range(60):
            an = caso.uniform(-.98, .98); v = caso.uniform(230, 760); vita = caso.uniform(.35, .95); g = caso.uniform(1, 2.8)
            if eta > vita: continue
            f = eta/vita; pos = lambda t: (962+math.sin(an)*v*t*.95, 690-math.cos(an)*v*t+430*t*t); (x, y), (x2, y2) = pos(eta), pos(max(0, eta-.018))
            c.move_to(x2, y2); c.line_to(x, y); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_width(g*(1-.5*f)); c.set_source_rgba(*mix(BIANCO, CON, min(1, f*1.8)), (1-f)**1.1); c.stroke()
    s.write_to_png(dove)

FOTO = {"cometa": (cometa, 38+CC, CC), "valstrax": (valstrax, VE, VC), "anello": (anello, 0, 50)}
def uno(x): x[0](*x[1:])
if __name__ == "__main__":
    a = sys.argv[1:]
    lavori = []
    for nome in a or TUTTE:
        if nome not in TUTTE: sys.exit(f"Non conosco '{nome}'. Scegli tra: {', '.join(TUTTE)}")
        if nome == "valstrax" and not os.path.exists(H+"/.config/pet-valstrax/valstrax.png"): print("valstrax: manca il disegno, la salto"); continue
        d = f"{QUI}/immagini/{nome}"; shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
        if nome in FOTO:
            f, entrata, ciclo = FOTO[nome]; dati = f'tipo = "foto"; entrata = {entrata}; ciclo = {ciclo};'
            lavori += [(f, i, f"{d}/c-{i}.png") for i in range(entrata+ciclo)]
        else: dati = f'tipo = "alba"; cometa = {int(nome == "alba-cometa")}; cade = {CADE}; resta = {RESTA};'; lavori.append((alba, d, nome == "alba-cometa")); lavori += [(caduta, i, f"{d}/k-{i}.png") for i in range(CADE+RESTA)] if nome == "alba-cometa" else []
        v = lambda c: ", ".join(f"{x:.3f}" for x in c)
        open(d+"/dati.script", "w").write(f"{dati}\nWindow.SetBackgroundTopColor({v(BUIO)});\nWindow.SetBackgroundBottomColor({v(FONDO)});\n")
    with Pool(8) as p: p.map(uno, lavori, chunksize=2)
