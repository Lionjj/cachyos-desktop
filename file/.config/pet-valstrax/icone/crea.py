#!/usr/bin/env python3
"""Crea il carattere "JetBrainsMono Phosphor": JetBrains Mono Nerd con le icone di Phosphor (le stesse di Crest)
al posto di quelle usate da Impasto. Cio' che Phosphor non ha resta com'era.
Le icone sono a due toni: questo carattere ha i contorni, "JetBrainsMono Fondo" l'interno, che theme/Icona.qml disegna velato.
crea.py [spessore in piu' per lato, su 256; predefinito 2.5: il tratto passa da 16 a 21]"""
import json, math, os, re, subprocess, sys
from fontTools.ttLib import TTFont
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen
Q = os.path.dirname(os.path.realpath(__file__)); PIU = float((sys.argv[1:] or ["2.5"])[0])
NOME, FUORI = "JetBrainsMono Phosphor", os.path.expanduser("~/.local/share/fonts/impasto")
# nome Nerd Font (senza md-) : nome Phosphor; "!" davanti = versione piena
MAPPA = dict(x.split("=") for x in """
account_circle=user-circle airplane=airplane-tilt airplane_off=airplane alert=warning alert_outline=warning android=android-logo apps=squares-four
arrow_down=arrow-down arrow_left=arrow-left arrow_right=arrow-right arrow_up=arrow-up av_timer=timer backburger=sidebar-simple backspace=backspace
battery=battery-full battery_10=battery-low battery_20=battery-low battery_30=battery-low battery_40=battery-medium battery_50=battery-medium
battery_60=battery-high battery_70=battery-high battery_80=battery-high battery_90=battery-full battery_alert=battery-warning battery_charging=battery-charging
battery_outline=battery-empty battery_unknown=battery-warning bell=bell bell_off=bell-slash bluetooth=bluetooth bluetooth_connect=bluetooth-connected
bluetooth_off=bluetooth-slash brightness_3=moon brightness_4=moon-stars brightness_5=sun-dim brightness_6=sun-dim brightness_7=sun calculator=calculator
calendar=calendar-blank camera=camera camera_iris=aperture cellphone=device-mobile chart_bar=chart-bar check=check checkbox_blank_circle_outline=circle
checkbox_blank_outline=square checkbox_marked=check-square chevron_down=caret-down chevron_left=caret-left chevron_right=caret-right chevron_up=caret-up
clipboard_text=clipboard-text clock_outline=clock close=x cloud_off_outline=cloud-slash coffee=coffee console=terminal-window content_copy=copy
content_save=floppy-disk cube_outline=cube delete=trash cursor_move=arrows-out-cardinal dots_horizontal=dots-three download=download-simple
emoticon_outline=smiley ethernet_cable=network eye=eye eye_off=eye-slash eyedropper=eyedropper file_export=export floppy=floppy-disk
folder=folder gamepad_variant=game-controller github=github-logo google_controller=game-controller google_glass=eyeglasses harddisk=hard-drive
headphones=headphones help_circle=question hexagon=hexagon home=house image=image import=download information=info invert_colors=drop-half
keyboard=keyboard keyboard_return=arrow-elbow-down-left keyboard_tab=arrow-line-right laptop=laptop leaf=leaf lock=lock-simple
magnify=magnifying-glass map_marker=map-pin memory=memory menu=list message=chat-circle microphone=microphone microphone_off=microphone-slash
microphone_variant=microphone-stage minus=minus monitor=monitor mouse=mouse music_note=music-note music_note_2=music-notes note_text=note
numeric=hash package_variant=package package_variant_closed=package palette=palette pause=!pause paw=paw-print pen=pen pencil=pencil-simple
phone_hangup=phone-disconnect pin=push-pin play=!play plus=plus power=power record=record refresh=arrow-clockwise reload=arrows-clockwise
rename_box=textbox server=hard-drives cog=gear-six skip_next=!skip-forward skip_previous=!skip-back speaker=speaker-hifi speedometer=gauge star=star
stop=!stop swap_horizontal=arrows-left-right target=target thermometer=thermometer-simple timer_outline=timer timer_sand=hourglass
trending_down=trend-down trending_up=trend-up video=video-camera view_carousel=slideshow view_dashboard=layout view_grid=squares-four view_quilt=layout
volume_high=speaker-high volume_low=speaker-none volume_medium=speaker-low volume_off=speaker-slash volume_mute=speaker-x water=drop
weather_cloudy=cloud weather_fog=cloud-fog weather_night=moon weather_partly_cloudy=cloud-sun weather_pouring=cloud-rain web=globe
white_balance_sunny=sun wifi=wifi-high wifi_off=wifi-slash window_maximize=browser window_minimize=minus window_restore=browsers
microsoft_windows=windows-logo scale_balance=scales logout_variant=sign-out chip=cpu apple_keyboard_caps=arrow-fat-line-up
apple_keyboard_shift=arrow-fat-up box_shadow=subtract-square discord=discord-logo weather_lightning_rainy=cloud-lightning power_plug_off=plugs
robot=robot update=clock-counter-clockwise language_typescript=file-ts lightbulb_on=lightbulb network=network page_layout_sidebar_right=sidebar
restart=arrow-counter-clockwise search_web=globe-hemisphere-west music=music-notes circle_outline=circle arrow_collapse_up=arrow-line-up
arrow_expand_down=arrow-line-down arrow_expand_right=arrow-line-right console_line=terminal desktop_classic=desktop-tower arrow_expand_horizontal=arrows-horizontal
arrow_expand_vertical=arrows-vertical bitcoin=currency-btc ethereum=currency-eth application=app-window hammer=hammer power_sleep=moon
wifi_strength_1=wifi-low wifi_strength_2=wifi-medium wifi_strength_3=wifi-high wifi_strength_4=wifi-high wifi_strength_off_outline=wifi-slash
wifi_strength_outline=wifi-x clock=clock restore=clock-counter-clockwise shield_lock=shield-check desktop_mac_dashboard=desktop
toggle_switch_outline=toggle-left selection_drag=selection caps_lock=arrow-fat-line-up circle_slice_4=circle-half egg=egg
format_letter_case_upper=text-aa wallpaper=image-square monitor_screenshot=frame-corners gamepad_square=joystick cpu_64_bit=cpu
weather_night_partly_cloudy=cloud-moon weather_partly_rainy=cloud-rain weather_snowy_heavy=cloud-snow web_minus=globe-x dock_bottom=square-half-bottom
text_recognition=scan tray=tray timer=timer lightning_bolt=lightning rocket_launch=rocket-launch language_python=file-py language_rust=file-rs
monitor_off=monitor
""".split())
MAPPA["oct-terminal"] = "terminal"
# Il segno sbarrato che Phosphor non ha si disegna: icona + barra
SBARRATE = {"headphones_off": "headphones", "coffee_off": "coffee", "monitor_off": "monitor", "keyboard_off": "keyboard", "airplane_off": "airplane-tilt"}

# Segni semplici: un interno velato li sformerebbe
SEMPLICI = re.compile(r"x|check|power|plus|minus|list|hash|sign-out|dots-.*|caret-.*|arrow-(?!fat).*|arrows-.*|trend-.*|text-.*|bluetooth.*")

def fonte(file, chiave):
    f = TTFont(f"{Q}/{file}.ttf"); c = f.getBestCmap()
    return f.getGlyphSet(), f["glyf"], c, json.load(open(f"{Q}/nomi.json"))[chiave], f["head"].unitsPerEm, f["hhea"]
DUE, PIENE, LINEA = fonte("Phosphor-Duotone", "duotone"), fonte("Phosphor-Fill", "fill"), fonte("Phosphor", "regular")
mancano = [v for v in MAPPA.values() if v.lstrip("!") not in (PIENE if v[0] == "!" else LINEA)[3]]
if mancano: sys.exit("Phosphor non ha: "+", ".join(mancano))

def ispessisci(g, d):
    """Sposta ogni punto di d lungo la bisettrice dei due lati. In Phosphor il verso dei contorni non e' costante:
    chi sta dentro un numero dispari di altri contorni e' un buco e si stringe, gli altri si allargano."""
    if g.numberOfContours <= 0: return g
    co, inizio = g.coordinates, 0; nuovi = list(co)
    poligoni, da = [], 0
    for fine in g.endPtsOfContours: poligoni.append([co[i] for i in range(da, fine+1)]); da = fine+1
    area = lambda p: sum(p[i-1][0]*p[i][1]-p[i][0]*p[i-1][1] for i in range(len(p)))
    def dentro(q, p):
        si = False
        for i in range(len(p)):
            (x1, y1), (x2, y2) = p[i-1], p[i]
            if (y1 > q[1]) != (y2 > q[1]) and q[0] < (x2-x1)*(q[1]-y1)/(y2-y1)+x1: si = not si
        return si
    def buco(k):                                        # a maggioranza dei punti: i contorni possono toccarsi
        p = poligoni[k]
        return sum(sum(dentro(q, o) for q in p)*2 > len(p) for j, o in enumerate(poligoni) if j != k and abs(area(o)) > abs(area(p))) % 2 == 1
    versi = [(1 if area(p) < 0 else -1)*(-1 if buco(k) else 1) for k, p in enumerate(poligoni)]
    for verso, fine in zip(versi, g.endPtsOfContours):
        idx = list(range(inizio, fine+1)); inizio = fine+1; m = len(idx)
        for k, i in enumerate(idx):
            x, y = co[i]; a = b = None
            for q in range(1, m):                       # vicini diversi dal punto stesso
                p = co[idx[k-q]]
                if p != (x, y): a = (x-p[0], y-p[1]); break
            for q in range(1, m):
                p = co[idx[(k+q) % m]]
                if p != (x, y): b = (p[0]-x, p[1]-y); break
            if not a or not b: continue
            la, lb = math.hypot(*a), math.hypot(*b); a, b = (a[0]/la, a[1]/la), (b[0]/lb, b[1]/lb)
            na, nb = (-a[1], a[0]), (-b[1], b[0]); den = 1+na[0]*nb[0]+na[1]*nb[1]
            if den < 0.3: den = 0.3                     # spigoli vivi: niente punte lunghe
            nuovi[i] = (round(x+verso*d*(na[0]+nb[0])/den), round(y+verso*d*(na[1]+nb[1])/den))
    for i, p in enumerate(nuovi): co[i] = p
    return g

def tratto(gs, glifo, em, hh, piu, barra=False):
    k = 1000/em; dy = 360-(hh.ascent+hh.descent)/2*k            # centro della riga di JetBrains Mono
    p = TTGlyphPen(None); gs[glifo].draw(TransformPen(p, (k, 0, 0, k, 0, dy)))
    g = ispessisci(p.glyph(), piu*1000/256)
    if barra and g.numberOfContours > 0:                        # il segno sbarrato, nello stesso verso del contorno esterno
        s = 31+piu*1000/256; a, b = (200, 360+330), (800, 360-330); L = ((b[0]-a[0])**2+(b[1]-a[1])**2)**.5
        n = (-(b[1]-a[1])/L*s, (b[0]-a[0])/L*s); co, da, aree = g.coordinates, 0, []
        for fine in g.endPtsOfContours:
            q = [co[i] for i in range(da, fine+1)]; da = fine+1
            aree.append(sum(q[i-1][0]*q[i][1]-q[i][0]*q[i-1][1] for i in range(len(q))))
        punti = [(a[0]+n[0], a[1]+n[1]), (b[0]+n[0], b[1]+n[1]), (b[0]-n[0], b[1]-n[1]), (a[0]-n[0], a[1]-n[1])]
        if max(aree, key=abs) > 0: punti.reverse()              # cosi' elencati girano in senso orario
        p = TTGlyphPen(None); g.draw(p, None); p.moveTo(punti[0]); [p.lineTo(x) for x in punti[1:]]; p.closePath(); g = p.glyph()
    return g

def disegna(nome, barra=False):
    """Contorno e fondo di un'icona; le piene ("!") e quelle che non hanno un interno non hanno fondo."""
    vuoto = TTGlyphPen(None).glyph()
    if nome[0] == "!":
        gs, _, c, nomi, em, hh = PIENE; return tratto(gs, c[nomi[nome[1:]]], em, hh, 0), vuoto
    gs, _, c, nomi, em, hh = DUE; dentro, fuori = (None, None) if SEMPLICI.fullmatch(nome) else nomi.get(nome, (None, None))
    if not fuori:
        gs, _, c, nomi, em, hh = LINEA; return tratto(gs, c[nomi[nome]], em, hh, PIU, barra), vuoto
    return tratto(gs, c[fuori], em, hh, PIU, barra), tratto(gs, c[dentro], em, hh, 0) if dentro in c else vuoto

os.makedirs(FUORI, exist_ok=True)
VUOTO = TTGlyphPen(None).glyph()
def battezza(f, nome, stile, legato):
    f["post"].isFixedPitch = 0; f["OS/2"].panose.bProportion = 0
    for r in list(f["name"].names):
        if r.nameID in (16, 17, 21, 22, 25): f["name"].removeNames(nameID=r.nameID)
    for i, t in {1: nome if legato else f"{nome} {stile}", 2: stile if legato else "Regular", 3: f"{nome} {stile}", 4: f"{nome} {stile}", 6: f"{nome.replace(' ', '')}-{stile}", 16: nome, 17: stile}.items():
        f["name"].setName(t, i, 3, 1, 0x409); f["name"].setName(t, i, 1, 0, 0)
    f.save(f"{FUORI}/{nome.replace(' ', '')}-{stile}.ttf")

for stile in ("Regular", "Medium", "SemiBold", "Bold", "Fondo"):
    fondo = stile == "Fondo"
    f = TTFont(f"/usr/share/fonts/TTF/JetBrainsMonoNerdFontMono-{'Regular' if fondo else stile}.ttf"); cm = f.getBestCmap(); inv = {}
    for k, n in cm.items(): inv.setdefault(n.removeprefix("md-"), n)
    if fondo:                                                   # tutte le icone vuote, tranne quelle con un interno
        for k, n in cm.items():
            if 0xE000 <= k <= 0xF8FF or k >= 0xF0000: f["glyf"][n] = VUOTO; f["hmtx"][n] = (f["hmtx"][n][0], 0)
    fatte = 0
    for n, ph in {**MAPPA, **SBARRATE}.items():
        if n not in inv: print("Nerd Font non ha", n); continue
        g = disegna(ph, n in SBARRATE)[fondo]; g.recalcBounds(f["glyf"]); f["glyf"][inv[n]] = g
        f["hmtx"][inv[n]] = (1000, getattr(g, "xMin", 0) if g.numberOfContours else 0); fatte += 1
    if fondo: battezza(f, "JetBrainsMono Fondo", "Regular", True)
    else: battezza(f, NOME, stile, stile in ("Regular", "Bold"))
subprocess.run(["fc-cache", FUORI]); print(f"{fatte} icone a due toni, +{PIU:g} per lato")
