"""I paesaggi in pixel art della schermata di avvio: 640x360 pixel, ingranditi 4 volte. Disegnati da zero, nei colori della tavolozza.
Strati: notte (cielo), chiarore, astro (sole o luna), terra e terra-luce; le stelle cadenti e le lucciole le muove impasto.script."""
import math, random
import cairo, numpy as np
from PIL import Image
W, H, K = 640, 360, 4
YY, XX = np.mgrid[0:H, 0:W].astype(float)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])/16-.47
RETINO = np.tile(BAYER, (H//4, W//4))
# astro: posizione orizzontale, altezza di partenza e di arrivo (parti di schermo); lucciole: quante e dove (x, y, larghezza, altezza)
PAESAGGI = {
    "collina":  'astro = 1; ax = 0.16; ay0 = 0.98; ay1 = 0.52; luccA = 14; lx = 0.36; ly = 0.86; lw = 0.60; lh = 0.12; aurora = 0; acqua = 0;',
    "deserto":  'astro = 1; ax = 0.50; ay0 = 0.84; ay1 = 0.40; luccA = 0; lx = 0; ly = 0; lw = 0; lh = 0; aurora = 0; acqua = 0;',
    "montagne": 'astro = 1; ax = 0.55; ay0 = 0.80; ay1 = 0.34; luccA = 0; lx = 0; ly = 0; lw = 0; lh = 0; aurora = 0; acqua = 0;',
    "mare":     'astro = 1; ax = 0.42; ay0 = 0.80; ay1 = 0.44; luccA = 1; lx = 0.8595; ly = 0.4625; lw = 0; lh = 0; aurora = 0; acqua = 1;',
    "bosco":    'astro = 0; ax = 0; ay0 = 0; ay1 = 0; luccA = 18; lx = 0.18; ly = 0.76; lw = 0.64; lh = 0.18; aurora = 1; acqua = 0;'}

def rumore(seme, passo, ottave=4, piatto=1.0):
    """Rumore morbido 0..1; piatto > 1 lo stira in orizzontale."""
    g = np.random.default_rng(seme); tot = np.zeros((H, W)); peso = 0
    for o in range(ottave):
        p = passo/2**o; n = g.random((int(H/p)+3, int(W/p/piatto)+3)); y, x = YY/p, XX/p/piatto; iy, ix = y.astype(int), x.astype(int)
        fy, fx = y-iy, x-ix; fy, fx = fy*fy*(3-2*fy), fx*fx*(3-2*fx)
        tot += .5**o*((n[iy, ix]*(1-fx)+n[iy, ix+1]*fx)*(1-fy)+(n[iy+1, ix]*(1-fx)+n[iy+1, ix+1]*fx)*fy); peso += .5**o
    return tot/peso
def linea(seme, passo, ottave=5): return rumore(seme, passo, ottave)[40]           # profilo 0..1 lungo x

def paesaggio(nome, dove, BUIO, ACC, CON, BIANCO):
    B, A, C, O = (np.array(c) for c in (BUIO, ACC, CON, BIANCO)); mix = lambda a, b, t: a+(b-a)*np.asarray(t)[..., None]
    caso = random.Random(nome)
    def salva(file, rgb, alfa=None, passi=22, k=K):
        """Pochi toni e retino, come nella pixel art."""
        h, w = rgb.shape[:2]; d = RETINO[:h, :w] if h <= H and w <= W else 0
        v = np.clip(np.round((rgb+d[..., None]/passi)*passi)/passi, 0, 1) if passi else rgb
        a = np.ones((h, w)) if alfa is None else np.clip(np.round((alfa+d/12)*12)/12, 0, 1)*(alfa > .004)
        im = Image.fromarray((np.dstack([v, a])*255).round().astype(np.uint8), "RGBA"); im.resize((w*k, h*k), Image.NEAREST).save(f"{dove}/{file}.png", optimize=False, compress_level=9)
    piano = lambda c: np.broadcast_to(np.array(c), (H, W, 3)).copy()
    def terra(strati):
        """strati: (maschera, colore di notte, colore illuminato), dal fondo."""
        n, l, a = piano(B), piano(B), np.zeros((H, W), bool)
        for m, cn, cl in strati: n[m] = (cn if np.ndim(cn) == 3 else piano(cn))[m]; l[m] = (cl if np.ndim(cl) == 3 else piano(cl))[m]; a |= m
        y0 = int(np.argmax(a.any(1))); salva("terra", n[y0:], a[y0:].astype(float)); salva("terra-luce", l[y0:], a[y0:].astype(float))
    def disegno(f, w=W, h=H):
        """Sagoma fatta con cairo, senza sfumature: ritorna la maschera."""
        s = cairo.ImageSurface(cairo.FORMAT_A8, w, h); c = cairo.Context(s); c.set_antialias(cairo.ANTIALIAS_NONE); f(c); s.flush()
        return np.ndarray((h, s.get_stride()), np.uint8, s.get_data())[:, :w] > 127
    tono = lambda t, caldo=0: (B+(A-B)*t)*(1-caldo)+C*caldo

    # ── Cielo ──
    t = YY/H; cielo = mix(piano(B*.72), tono(.40), np.clip(t*1.35, 0, 1)**1.7)
    nubi = rumore(caso.randrange(999), 60, 5, 2.6); fascia = np.exp(-((t-.56)/.17)**2)
    q = np.clip((nubi-.50)*7, 0, 1)*fascia; cielo = mix(cielo, tono(.24), q*.75); cielo = mix(cielo, tono(.62), np.clip((nubi-.60)*9, 0, 1)*fascia*.35)
    via = np.exp(-((XX*.55+YY-210)/70)**2)*rumore(caso.randrange(999), 40)       # la Via Lattea, dove le stelle sono piu' fitte
    cielo = mix(cielo, tono(.5), via*.22)
    g = np.random.default_rng(caso.randrange(999)); probab = (.0025+.030*via)*np.clip(1.25-t*1.6, 0, 1); su = g.random((H, W)) < probab; luce = g.random((H, W))**2.2*.85+.15
    cielo = np.round((cielo+RETINO[..., None]/26)*26)/26; cielo[su] = mix(cielo, O, luce)[su]
    for _ in range(26):
        x, y = g.integers(4, W-4), int(g.random()**1.4*H*.5)+3; cielo[y, x] = O
        for a, b in ((0, 1), (0, -1), (1, 0), (-1, 0)): cielo[y+a, x+b] = mix(cielo[y+a, x+b], O, .32)
    salva("notte", np.clip(cielo, 0, 1), passi=0)

    # ── Chiarore dell'orizzonte e astro ──
    sole = nome in ("deserto", "mare", "montagne")
    if nome != "bosco":
        px = float(PAESAGGI[nome].split("ax = ")[1].split(";")[0])*W; vic = np.exp(-((XX-px)/(300 if sole else 170))**2)
        if sole: c = mix(mix(piano(A), A*.45+C*.55, np.clip((t-.25)/.28, 0, 1)), C, np.clip((t-.48)/.2, 0, 1)); a = np.clip((t-.05)/.62, 0, 1)**1.5*(.45+.5*vic)
        else: c = piano(A*.8+O*.2); a = np.clip((t-.1)/.6, 0, 1)**1.6*(.10+.34*vic)
        alto = 335 if nome == "collina" else 300; a = a*np.clip((alto-YY)/20, 0, 1); salva("chiarore", c[:alto], a[:alto]*.95)
        R, m = (30, 100) if sole else (23, 80); y, x = np.mgrid[-m:m, -m:m]+.5; d = np.hypot(x, y); dentro = d < R
        if sole: col = mix(np.broadcast_to(C, d.shape+(3,)), C*.35+O*.65, np.clip((R-y)/(2*R), 0, 1)); al = C
        else:                                              # luna: luce da in alto a sinistra e qualche cratere
            lum = np.clip(.62-(x+y)/(3.1*R), .12, 1); n = np.random.default_rng(3)
            for cx, cy, cr in ((-6, -4, 5), (7, 5, 6), (3, -12, 3), (-10, 9, 4), (12, -5, 3)): lum = lum-.13*(np.hypot(x-cx, y-cy) < cr)
            col = mix(np.broadcast_to(tono(.34), d.shape+(3,)), A*.25+O*.75, np.clip(lum, 0, 1)); al = A*.6+O*.4
        alone = np.clip(1-(d-R)/(m-R), 0, 1)**2.4*(.62 if sole else .34)
        v = np.where(dentro[..., None], np.round((col+np.tile(BAYER, (m//2, m//2))[..., None]/9)*9)/9, al); a = np.where(dentro, 1, np.round((alone+np.tile(BAYER, (m//2, m//2))/12)*12)/12)
        im = Image.fromarray((np.clip(np.dstack([v, a]), 0, 1)*255).astype(np.uint8), "RGBA"); im.resize((2*m*K, 2*m*K), Image.NEAREST).save(f"{dove}/astro.png")

    # ── Terra ──
    def erba(m, seme, alta=3):                             # ciuffi irregolari sul bordo
        n = np.random.default_rng(seme); top = np.argmax(m, 0)
        for x in range(W):
            if m[:, x].any(): m[max(0, top[x]-n.integers(0, alta+1)):top[x], x] = True
        return m
    def versante(y, k, seme, ampio=5):
        """Pendenza del bordo, letta spostandosi di lato man mano che si scende: il confine luce/ombra diventa un costone."""
        d = np.gradient(y[0]); d = np.convolve(np.pad(d, ampio, "edge"), np.ones(ampio)/ampio, "same")[ampio:-ampio]; prof = np.clip(YY-y, 0, H)
        return d[np.clip(XX+prof*k+(rumore(seme, 16, 3)-.5)*np.clip(prof, 0, 40)*.9, 0, W-1).astype(int)]
    if nome == "collina":
        lontano = YY > 312+26*np.sin(XX/118+2.6)*.6+8*linea(5, 40); y2 = np.where(XX < 190, 352-6*np.sin(XX/60), 0); u = np.clip((XX-190)/450, 0, 1)
        colle = YY > 350-34*np.clip((XX-150)/190, 0, 1)**.8-(np.clip((XX-430)/210, 0, 1)**1.25*88)+9*linea(8, 50)
        colle = erba(colle, 1, 3); tx, ty = 372, int(np.argmax(colle[:, 372]))+3
        def tronco(c):
            c.set_line_cap(cairo.LINE_CAP_ROUND)
            for x0, y0, x1, y1, s in ((0, 0, 0, -26, 9), (-3, -14, -20, -38, 4), (3, -14, 22, -40, 4), (0, -22, -7, -52, 4), (1, -22, 9, -54, 4), (-4, 1, -11, 5, 4), (4, 1, 12, 5, 4)):
                c.move_to(tx+x0, ty+y0); c.curve_to(tx+x0, ty+(y0+y1)/2, tx+x1, ty+(y0+y1)/2, tx+x1, ty+y1); c.set_line_width(s); c.stroke()
        ciuffi = []                                        # chioma a cupola: tanti ciuffi, piu' larghi in basso
        for _ in range(520):
            v = caso.random(); largo = 56*math.sin(math.pi*min(1, .16+v*.70))**.75; x = caso.uniform(-largo, largo); ciuffi.append((x, -34-v*82+abs(x)*.13, caso.uniform(4, 9)))
        ciuffi += [(caso.gauss(0, 20), -72+caso.gauss(0, 17), 9) for _ in range(60)]
        def chioma(c, dx=0, dy=0, stringi=0, quali=lambda x, y: True):
            for x, y, z in ciuffi:
                if quali(x, y): c.arc(tx+x+dx, ty+y+dy, max(1, z-stringi), 0, 7); c.fill()
        foglie = disegno(chioma); chiare = disegno(lambda c: chioma(c, -2, -3, 5.2, lambda x, y: (int(x*7+y*3) % 5) < 2)) & foglie & (rumore(31, 7, 2)+(tx-XX)/260+(ty-62-YY)/210 > .5)
        terra([(lontano, tono(.20), tono(.40)), (colle, tono(.075), mix(piano(tono(.10)), tono(.24), np.clip(1-(YY-np.argmax(colle, 0)[None])/26, 0, 1))),
               (disegno(tronco), tono(.035), tono(.12)), (foglie, tono(.065), tono(.15)), (chiare, tono(.115), tono(.36))])
    elif nome == "deserto":
        st = []; n = random.Random(5)
        for i in range(6):
            f, p = i/5, [n.uniform(0, 6.3) for _ in range(3)]; q = XX/H
            y = H*(.60+.073*i)+H*(.046-.003*i)*(np.sin(q*2.1+p[0])+.5*np.abs(np.sin(q*2.6+p[1]))*1.4-.5+.10*np.sin(q*11+p[2])); m = YY > y
            ombra = np.clip(.5+versante(y, .9 if i % 2 else -1.1, 40+i, 9)*2.6, 0, 1); prof = np.clip((YY-y)/40, 0, 1)
            st.append((m, tono(.25*(1-f)+.03), mix(mix(piano(tono(.78*(1-f)+.10, .20*(1-f))), tono(.42*(1-f)+.05), ombra*.8), B, prof*.35)))
            cresta = m & (YY < y+1.6); st.append((cresta, tono(.32*(1-f)+.05), tono(.62*(1-f)+.14, .50*(1-f)**1.5)))
        terra(st)
    elif nome == "montagne":
        def cime(seme, base, alta, passo, picchi=()):
            r_ = 1-np.abs(linea(seme, passo, 6)*2-1); y = base-alta*r_**1.3
            for x, h, s in picchi: y = np.minimum(y, base-h*np.clip(1-np.abs(np.arange(W)-x)/s, 0, 1)**1.1+9*(linea(seme+3, 14, 3)-.5)*2)
            return y[None]*np.ones((H, 1))
        y1, y2, y3 = cime(21, 236, 60, 90, ((90, 118, 130), (590, 126, 140))), cime(33, 268, 54, 70, ((210, 132, 120), (470, 108, 105))), cime(47, 306, 44, 60, ((40, 74, 90), (350, 58, 90), (620, 84, 110))); st = []
        for i, (y, tn, tl) in enumerate(((y1, .24, .46), (y2, .16, .34), (y3, .10, .22))):
            m = YY > y; sx = versante(y, (.42, -.38, .3)[i], 60+i)+(rumore(66+i, 10, 3)-.5)*.5 < 0      # versante a sinistra o a destra
            prof = YY-y; neve = m & (prof < (34-9*i)*np.clip((y.max()-y)/110, 0, 1)*(.55+rumore(70+i, 9, 3)*.9)); verso = sx if i == 2 else ~sx
            piedi = np.clip(prof/95, 0, 1); st += [(m, mix(mix(piano(tono(tn)), tono(tn*.62), (~verso)*.8), tono(tn*.95), piedi), mix(mix(piano(tono(tl, .10)), tono(tl*.55), (~verso)*.9), tono(tl*.9, .06), piedi)),
                   (neve, mix(piano(tono(.66)), tono(.38), (~verso)*1.0), mix(piano(C*.55+O*.45), tono(.62, .12), (~verso)*1.0))]
        def pini(c):
            n = random.Random(8)
            for x in range(-4, W+6, 5):
                h = n.uniform(12, 30)*(1.15+.5*math.cos(x/95)); b = H-4-10*math.cos(x/140+1)
                for k in range(5): z = b-h*k/5; l = h*.24*(1-k/5.6); c.move_to(x-l, z); c.line_to(x+l, z); c.line_to(x, z-h*.36); c.close_path(); c.fill()
                c.rectangle(x-3, b-2, 7, H); c.fill()
        terra(st+[(disegno(pini), tono(.035), tono(.07))])
    elif nome == "mare":
        oriz = 226; acqua = YY > oriz; p = (YY-oriz)/(H-oriz); onde = np.zeros((H, W)); n = np.random.default_rng(6)
        for _ in range(520): y = int(oriz+2+(H-oriz-3)*n.random()**1.4); l = int(4+30*(y-oriz)/(H-oriz)*n.random()+3); x = n.integers(-10, W); onde[y, max(0, x):x+l] = n.uniform(.3, 1)
        mn, ml = mix(mix(piano(tono(.30)), tono(.07), np.clip(p, 0, 1)**.7), tono(.5), onde*.38), mix(mix(piano(tono(.62, .28)), tono(.17), np.clip(p, 0, 1)**.6), tono(.85, .15), onde*.45)
        isola = YY > np.where(np.arange(W) < 175, 230-26*np.sin(np.clip(np.arange(W)/175, 0, 1)*math.pi*.9+.35)-7*linea(9, 22), 999)[None]
        isola &= YY < oriz+3
        prof = 366-140*np.clip((np.arange(W)-448)/88, 0, 1)**.5-9*linea(12, 26)*np.clip((np.arange(W)-448)/30, 0, 1)-10*np.clip((np.arange(W)-560)/80, 0, 1); scoglio = (YY > prof[None]) & (XX > 448)
        def faro(c): c.move_to(543, 224); c.line_to(546, 174); c.line_to(554, 174); c.line_to(557, 224); c.close_path(); c.fill(); c.rectangle(543, 171, 14, 3); c.fill(); c.move_to(545, 162); c.line_to(550, 156); c.line_to(555, 162); c.close_path(); c.fill()
        f = disegno(faro); fasce = f & (((YY-174)//10) % 2 == 1) & (YY > 174); lampada = (XX >= 546) & (XX < 554) & (YY >= 162) & (YY < 171)
        terra([(acqua, mn, ml), (isola, tono(.17), tono(.33)), (scoglio, mix(piano(tono(.045)), tono(.11), rumore(4, 9, 3) > .56), mix(piano(tono(.09)), tono(.26), rumore(4, 9, 3) > .54)),
               (f, tono(.40), tono(.75)), (fasce, tono(.10), tono(.22)), (lampada, tono(.16), tono(.3))])
        px = .42*W                                         # il riflesso: due disegni che si alternano fanno il luccichio
        for k in (0, 1):
            n = np.random.default_rng(20+k); w = 220; a = np.zeros((H-oriz, w))
            for y in range(1, H-oriz):
                sp = 9+44*(y/(H-oriz)); l = n.random(w//4+2).repeat(4)[y % 4:][:w] if y % 2 else n.random(w//7+2).repeat(7)[:w]; a[y] = (l > .52)*np.clip(1-np.abs(np.arange(w)-w/2)/sp, 0, 1)**.7*(1-.55*y/(H-oriz))
            salva(f"riflesso-{k}", np.broadcast_to(C*.6+O*.4, a.shape+(3,)), a)
    else:                                                  # bosco
        for k in (0, 1):                                   # due veli di aurora che si danno il cambio
            a = np.zeros((H, W)); n1 = linea(80+k, 150, 3); n2 = linea(90+k, 9, 3); n3 = linea(95+k, 120, 3)
            for off, forte in ((0, 1), (46, .55)):
                bordo = 150+off*-.8+64*(n1-.5)*2+22*np.sin(np.arange(W)/70+k*2+off); d = bordo[None]-YY; raggi = .45+.75*n2; alto = 60+75*n3
                a = np.maximum(a, forte*np.where(d < 0, np.exp(d/5), np.exp(-d/alto))*raggi*np.clip((n3-.18)*2.6, 0, 1))
            d = np.clip((190-YY)/170, 0, 1); salva(f"aurora-{k}", mix(mix(piano(A*.75+O*.25), A, np.clip(d*1.6, 0, 1)), A*.55+C*.45, np.clip((d-.55)*2, 0, 1))[:250], np.clip(a*.85, 0, 1)[:250])
        def fila(seme, base, h0, h1, passo, vuoto=0):
            def f(c):
                n = random.Random(seme); x = -20
                while x < W+20:
                    lato = abs(x-W/2)/(W/2); h = n.uniform(h0, h1)*(1 if not vuoto else (.25+.95*lato**1.5)); b = base+n.uniform(-3, 5); k_ = max(5, int(h/9))
                    c.rectangle(x-max(1, h/50), b-h*.3, max(2, h/25), H); c.fill()
                    for k in range(k_): z = b-h*.10-h*.86*k/k_; l = h*.19*(1-k/k_)**.85+1; c.move_to(x-l, z+n.uniform(0, 2)); c.line_to(x+l, z+n.uniform(0, 2)); c.line_to(x, z-h*.20); c.close_path(); c.fill()
                    x += passo*n.uniform(.6, 1.4)*(1 if not vuoto else 1.5-lato*.6)
            return disegno(f)
        f1, f2, f3 = fila(1, 262, 34, 62, 9), fila(2, 292, 60, 98, 17), fila(4, 336, 190, 300, 34, 1); suolo = erba(YY > 304+7*np.sin(XX/85)+7*linea(3, 40), 3, 4)
        prato = mix(piano(tono(.055)), tono(.03), np.clip((YY-304)/40, 0, 1)); pratol = mix(piano(tono(.10)), tono(.045), np.clip((YY-304)/30, 0, 1))
        terra([(f1 | (YY > 258), tono(.17), tono(.33)), (f2 | (YY > 280), tono(.105), tono(.20)), (suolo, prato, pratol), (f3, tono(.03), tono(.07))])

    # ── Stelle cadenti: linee sottili e dritte, tutte nella stessa direzione; e la lucciola ──
    for k, (lunga, forte) in enumerate(((13, .75), (30, .8), (56, .95), (92, 1))):
        h = int(lunga*1.08)+3; c = np.broadcast_to(A*.45+O*.55, (h, lunga+3, 3)).copy(); a = np.zeros((h, lunga+3))
        for q in np.linspace(0, 1, lunga*3):
            y, x = int(q*lunga*1.08), int(q*lunga); a[y, x] = max(a[y, x], forte*q**1.7*.9)
            if q > .8: c[y, x] = O
        y, x = int(lunga*1.08), lunga; c[y-1:y+1, x-1:x+1] = O; a[y, x] = 1; a[y-1, x-1] = 1
        if k > 1: a[y-1, x] = max(a[y-1, x], .55); a[y, x-1] = max(a[y, x-1], .55)
        im = Image.fromarray((np.dstack([c, a])*255).astype(np.uint8), "RGBA"); im.resize((im.width*K, im.height*K), Image.NEAREST).save(f"{dove}/s-{k}.png")
    m = 12 if nome == "mare" else 4; y, x = np.mgrid[-m:m+1, -m:m+1]; d = np.hypot(x, y); a = np.where(d < (3 if nome == "mare" else 1), 1, np.clip(1-d/m, 0, 1)**2*.55); a = np.round(a*8)/8
    im = Image.fromarray((np.dstack([np.where((d < 1)[..., None], C*.4+O*.6, C), a])*255).astype(np.uint8), "RGBA"); im.resize((im.width*K, im.height*K), Image.NEAREST).save(f"{dove}/lucciola.png")
