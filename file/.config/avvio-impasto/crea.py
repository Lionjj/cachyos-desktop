#!/usr/bin/env python3
"""Disegna le animazioni della schermata di avvio, nei colori della tavolozza in uso.
crea.py [--lettere XY] [alba|alba-cometa|cometa|simbolo|valstrax|anello ...]     senza nomi: tutte
Ognuna finisce in immagini/NOME: fotogrammi c-0000.png... (entrata, poi ciclo) o strati a tutto schermo, piu' dati.script."""
import json, math, os, random, shutil, sys
from multiprocessing import Pool
import cairo
QUI = os.path.dirname(os.path.realpath(__file__)); H = os.path.expanduser("~")
TUTTE = ["alba", "alba-cometa", "cometa", "simbolo", "valstrax", "anello"]
try: _c = json.load(open(H+"/.local/state/colori-desktop.json"))
except (OSError, ValueError): _c = {}
esa = lambda h: tuple(int(h[i:i+2], 16)/255 for i in (1, 3, 5))
mix = lambda a, b, t: tuple(x*(1-t)+y*t for x, y in zip(a, b))
ACC, CON = esa(_c.get("accento", "#a98bfa")), esa(_c.get("contrasto", "#f08a3c"))
BUIO = mix((0, 0, 0), ACC, .14); FONDO = mix(BUIO, ACC, .13); BIANCO = (1, .96, .93); ICONA = mix(ACC, BIANCO, .42)
FPS = 25
liscio = lambda t: (lambda t: t*t*(3-2*t))(max(0, min(1, t)))

def tela(l, a):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, l, a); return s, cairo.Context(s)
def alone(c, x, y, r, col, forza):
    g = cairo.RadialGradient(x, y, 0, x, y, r)
    for k in range(9): g.add_color_stop_rgba(k/8, *col, forza*(1-k/8)**2.2)
    c.set_source(g); c.arc(x, y, r, 0, 7); c.fill()

# ── Cometa ─────────────────────────────────────────────────────────────────────
CL, CA, CE, CC = 1000, 700, 65, 50
def via(t):
    """Dove sta la cometa: scende a spirale fino all'anello, poi ci gira sopra (un giro ogni ciclo). t in fotogrammi."""
    w = 2*math.pi/CC; r0 = 155
    if t < 38: u = 1-t/38; r = r0+525*u**2.1; a = -math.pi/2+w*(t-38)-1.9*u**1.6
    else: r, a = r0, -math.pi/2+w*(t-38)
    return CL/2+r*math.cos(a), CA/2+r*.94*math.sin(a) if t < 38 else CA/2+r*math.sin(a)*(.94+.06*min(1, (t-38)/20))
def cometa(i, dove):
    s, c = tela(CL, CA); c.set_line_cap(cairo.LINE_CAP_ROUND)
    chiuso = liscio((i-38)/CC*1.0) if i < 38+CC else 1
    # l'anello che la cometa lascia dietro di se'
    if i > 38:
        a0 = -math.pi/2; n = min(CC, i-38); polso = .5+.5*math.sin(2*math.pi*(i-CE)/CC)
        alone(c, CL/2, CA/2, 290, ACC, .20*chiuso*(.7+.3*polso))
        c.set_source_rgba(*ACC, .55+.15*polso*chiuso); c.set_line_width(8)
        for k in range(n): (x0, y0), (x1, y1) = via(38+k), via(39+k); c.move_to(x0, y0); c.line_to(x1, y1)
        c.stroke()
    c.set_line_cap(cairo.LINE_CAP_BUTT)                 # estremi piatti: i pezzi non si sovrappongono in puntini
    for k in range(70, 0, -1):                          # scia: arancione in testa, lilla in coda
        q = k/70; (x0, y0), (x1, y1) = via(i-k*.32), via(i-(k-1)*.32)
        if i-k*.32 < -6: continue
        c.set_source_rgba(*mix(CON, ACC, min(1, q*1.5)), (1-q)**1.4*.9); c.set_line_width(2+13*(1-q)**1.3); c.move_to(x0, y0); c.line_to(x1, y1); c.stroke()
    caso = random.Random(4)                             # scintille che si staccano e cadono; si ripetono a ogni ciclo
    for n in range(46):
        nato = caso.random()*CC; vita = 12+caso.random()*16; dx, dy = caso.uniform(-1.5, 1.5), caso.uniform(-1.2, .9); g = caso.uniform(1.2, 3.4)
        eta = (i-nato) % CC
        if eta < vita and i-eta > 2:
            x, y = via(i-eta); q = eta/vita; c.set_source_rgba(*mix(BIANCO, CON, min(1, q*2.2)), (1-q)*.9); c.arc(x+dx*eta, y+dy*eta+.045*eta*eta, g*(1-q*.6), 0, 7); c.fill()
    x, y = via(i); alone(c, x, y, 62, CON, .75); alone(c, x, y, 17, BIANCO, 1); c.set_source_rgb(*BIANCO); c.arc(x, y, 6.5, 0, 7); c.fill()
    s.write_to_png(dove)

# ── Simbolo ────────────────────────────────────────────────────────────────────
SL, SE, SC = 640, 62, 75
def tracciati(lettere):
    """Contorno delle lettere e dell'esagono attorno, come liste di punti a passo costante."""
    s, c = tela(SL, SL); c.select_font_face("Inter", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD); c.set_font_size(100)
    e = c.text_extents(lettere); k = min(190/e.height, 250/e.width)*100; c.set_font_size(k); e = c.text_extents(lettere)
    c.move_to(SL/2-e.width/2-e.x_bearing, SL/2-e.height/2-e.y_bearing); c.text_path(lettere); tutti, ora = [], []
    for tipo, p in c.copy_path_flat():
        if tipo == cairo.PATH_MOVE_TO: ora = [p]; tutti.append(ora)
        elif tipo == cairo.PATH_LINE_TO: ora.append(p)
        elif ora[0] != ora[-1]: ora.append(ora[0])
    c.new_path(); R, r = 232, 46; v = [(SL/2+R*math.sin(math.pi/3*k), SL/2-R*math.cos(math.pi/3*k)) for k in range(6)]
    for k in range(6):
        a, b, d = v[k-1], v[k], v[(k+1) % 6]; L = math.dist(a, b); p = tuple(b[j]+(a[j]-b[j])*r/L for j in (0, 1)); q = tuple(b[j]+(d[j]-b[j])*r/L for j in (0, 1))
        (c.line_to if k else c.move_to)(*p); c.curve_to(*(p[j]+(b[j]-p[j])*.6 for j in (0, 1)), *(q[j]+(b[j]-q[j])*.6 for j in (0, 1)), *q)
    c.close_path(); esa_ = [p for t, p in c.copy_path_flat() if p]; esa_.append(esa_[0])
    def passo(p, d=2.0):
        fuori, resto = [p[0]], 0.0
        for a, b in zip(p, p[1:]):
            L = math.dist(a, b); x = d-resto
            while x <= L: fuori.append((a[0]+(b[0]-a[0])*x/L, a[1]+(b[1]-a[1])*x/L)); x += d
            resto = (resto+L) % d
        return fuori+[p[0]]
    return [passo(p) for p in tutti if len(p) > 2], passo(esa_)
def simbolo(i, dove, lettere):
    lett, esag = tracciati(lettere); s, c = tela(SL, SL); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND)
    t1, t2 = liscio(i/34), liscio((i-10)/36); pieno = liscio((i-40)/20); giro = ((i-SE) % SC)/SC; polso = .5-.5*math.cos(2*math.pi*giro)
    alone(c, SL/2, SL/2, 300, ACC, .20*pieno*(.75+.25*polso))
    def linea(p, parte, largo, col, op):
        n = int(len(p)*parte)
        if n < 2: return None
        c.move_to(*p[0]); [c.line_to(*q) for q in p[1:n]]
        if parte >= 1: c.close_path()
        c.set_line_width(largo); c.set_source_rgba(*col, op); c.stroke(); return p[n-1]
    if pieno:
        for p in lett: c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]; c.close_path()
        c.set_fill_rule(cairo.FILL_RULE_WINDING); c.set_source_rgba(*ICONA, (.34+.14*polso)*pieno); c.fill()
    punte = [linea(esag, t1, 9, ACC, .85)]+[linea(p, t2, 10, ICONA, 1) for p in lett]
    for p, t in zip(punte, [t1]+[t2]*len(lett)):
        if p and 0 < t < 1: alone(c, *p, 40, CON, .9); c.set_source_rgb(*BIANCO); c.arc(*p, 5, 0, 7); c.fill()
    if i >= 34:                                         # disegnato l'esagono, la luce arancione continua a percorrerlo
        k = ((i-34) % SC)/SC*len(esag); n = 80; a = liscio((i-30)/8)
        for j in range(n):
            p, q = esag[int(k-n+j) % (len(esag)-1)], esag[int(k-n+j+1) % (len(esag)-1)]
            c.move_to(*p); c.line_to(*q); c.set_line_width(9); c.set_source_rgba(*CON, a*(j/n)**1.6); c.stroke()
        p = esag[int(k) % (len(esag)-1)]; alone(c, *p, 36, CON, .7*a); c.set_source_rgba(*BIANCO, a); c.arc(*p, 4.5, 0, 7); c.fill()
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
    if con_cometa:                                      # punta in basso a destra, verso il centro dell'orizzonte
        s, c = tela(520, 340); c.set_line_cap(cairo.LINE_CAP_ROUND); x1, y1, x0, y0 = 460, 280, 20, 26
        for k in range(120, 0, -1):
            q = k/120; c.set_source_rgba(*mix(CON, ACC, min(1, q*1.5)), (1-q)**1.5*.95); c.set_line_width(1+12*(1-q)**1.2); c.move_to(x1+(x0-x1)*q, y1+(y0-y1)*q); c.line_to(x1+(x0-x1)*(q-1/120), y1+(y0-y1)*(q-1/120)); c.stroke()
        alone(c, x1, y1, 56, CON, .85); alone(c, x1, y1, 16, BIANCO, 1); s.write_to_png(dove+"/cometa.png")

FOTO = {"cometa": (cometa, 38+CC, CC), "simbolo": (simbolo, SE, SC), "valstrax": (valstrax, VE, VC), "anello": (anello, 0, 50)}
def uno(x): x[0](*x[1:])
if __name__ == "__main__":
    a = sys.argv[1:]; lettere = "A"
    if a[:1] == ["--lettere"]: lettere = a[1]; a = a[2:]
    lavori = []
    for nome in a or TUTTE:
        if nome not in TUTTE: sys.exit(f"Non conosco '{nome}'. Scegli tra: {', '.join(TUTTE)}")
        if nome == "valstrax" and not os.path.exists(H+"/.config/pet-valstrax/valstrax.png"): print("valstrax: manca il disegno, la salto"); continue
        d = f"{QUI}/immagini/{nome}"; shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
        if nome in FOTO:
            f, entrata, ciclo = FOTO[nome]; dati = f'tipo = "foto"; entrata = {entrata}; ciclo = {ciclo};'
            lavori += [(f, i, f"{d}/c-{i}.png")+((lettere,) if nome == "simbolo" else ()) for i in range(entrata+ciclo)]
        else: dati = f'tipo = "alba"; cometa = {int(nome == "alba-cometa")};'; lavori.append((alba, d, nome == "alba-cometa"))
        v = lambda c: ", ".join(f"{x:.3f}" for x in c)
        open(d+"/dati.script", "w").write(f"{dati}\nWindow.SetBackgroundTopColor({v(BUIO)});\nWindow.SetBackgroundBottomColor({v(FONDO)});\n")
    with Pool(8) as p: p.map(uno, lavori, chunksize=2)
