#!/usr/bin/env python3
"""Crea il carattere "JetBrainsMono Phosphor": JetBrains Mono Nerd con le icone di Phosphor (le stesse di Crest)
al posto di quelle usate da Impasto. Cio' che Phosphor non ha resta com'era.   crea.py [regular|bold]"""
import json, os, subprocess, sys
from fontTools.ttLib import TTFont
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen
Q = os.path.dirname(os.path.realpath(__file__)); PESO = (sys.argv[1:] or ["regular"])[0]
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

def fonte(peso):
    f = TTFont(f"{Q}/Phosphor{'' if peso == 'regular' else '-'+peso.capitalize()}.ttf"); c = f.getBestCmap()
    return f.getGlyphSet(), c, json.load(open(f"{Q}/nomi.json"))[peso], f["head"].unitsPerEm, f["hhea"]
LINEA, PIENE = fonte(PESO), fonte("fill")
mancano = [v for v in MAPPA.values() if v.lstrip("!") not in (PIENE if v[0] == "!" else LINEA)[2]]
if mancano: sys.exit("Phosphor non ha: "+", ".join(mancano))

def disegna(nome, barra=False):
    gs, c, nomi, em, hh = PIENE if nome[0] == "!" else LINEA
    k = 1000/em; dy = 360-(hh.ascent+hh.descent)/2*k            # centro della riga di JetBrains Mono
    p = TTGlyphPen(None); gs[c[nomi[nome.lstrip("!")]]].draw(TransformPen(p, (k, 0, 0, k, 0, dy)))
    if barra:
        s = 31 if PESO == "regular" else 47                     # mezzo tratto, come le icone "slash" di Phosphor
        a, b = (200, 360+330), (800, 360-330); L = ((b[0]-a[0])**2+(b[1]-a[1])**2)**.5
        n = (-(b[1]-a[1])/L*s, (b[0]-a[0])/L*s)
        p.moveTo((a[0]+n[0], a[1]+n[1])); p.lineTo((b[0]+n[0], b[1]+n[1])); p.lineTo((b[0]-n[0], b[1]-n[1])); p.lineTo((a[0]-n[0], a[1]-n[1])); p.closePath()
    return p.glyph()

os.makedirs(FUORI, exist_ok=True)
for stile in ("Regular", "Medium", "SemiBold", "Bold"):
    f = TTFont(f"/usr/share/fonts/TTF/JetBrainsMonoNerdFontMono-{stile}.ttf"); cm = f.getBestCmap(); inv = {}
    for k, n in cm.items(): inv.setdefault(n.removeprefix("md-"), n)
    fatte = 0
    for n, ph in {**MAPPA, **SBARRATE}.items():
        if n not in inv: print("Nerd Font non ha", n); continue
        g = disegna(ph, n in SBARRATE); g.recalcBounds(f["glyf"]); f["glyf"][inv[n]] = g; f["hmtx"][inv[n]] = (1000, g.xMin); fatte += 1
    f["post"].isFixedPitch = 0; f["OS/2"].panose.bProportion = 0
    for r in list(f["name"].names):
        if r.nameID in (16, 17, 21, 22, 25): f["name"].removeNames(nameID=r.nameID)
    legato = stile in ("Regular", "Bold")
    for i, t in {1: NOME if legato else f"{NOME} {stile}", 2: stile if legato else "Regular", 3: f"{NOME} {stile}", 4: f"{NOME} {stile}", 6: f"{NOME.replace(' ', '')}-{stile}", 16: NOME, 17: stile}.items():
        f["name"].setName(t, i, 3, 1, 0x409); f["name"].setName(t, i, 1, 0, 0)
    f.save(f"{FUORI}/{NOME.replace(' ', '')}-{stile}.ttf")
subprocess.run(["fc-cache", FUORI]); print(f"{fatte} icone, tratto {PESO}")
