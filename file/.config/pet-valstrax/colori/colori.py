# ── Aggiunto da ~/.config/pet-valstrax/colori/colori.py ──────────────────────

def hsv(value):
    return colorsys.rgb_to_hsv(*(channel / 255 for channel in hex_to_rgb(value)))


def from_hsv(hue, sat, val):
    return rgb_to_hex(*(round(channel * 255) for channel in colorsys.hsv_to_rgb(hue % 1, sat, val)))


def palette_60_30_10(swatches):
    """60% fondi scuri nella tinta dell'immagine, 30% il suo colore piu' presente e vivo,
    10% il colore vivo piu' lontano da quello (o il complementare, se l'immagine ne ha uno solo)."""
    vivi = [c for c in (hsv(value) for value in swatches) if c[1] > 0.25 and c[2] > 0.25]
    if vivi:
        accent = max(vivi, key=lambda c: c[1] * (1 - abs(c[2] - 0.7)))
        lontano = lambda c: min(abs(c[0] - accent[0]), 1 - abs(c[0] - accent[0]))
        altri = [c for c in vivi if lontano(c) > 0.14]
        contrast = max(altri, key=lambda c: c[1] * c[2] * (0.5 + lontano(c)))[0] if altri else accent[0] + 0.5
        hue, sat = accent[0], accent[1]
    else:
        hue, sat, contrast = 0.6, 0.12, 0.08
    main = from_hsv(hue, min(max(sat, 0.35), 0.55), 0.96)
    return {
        "background": from_hsv(hue, 0.45, 0.13),
        "surface": from_hsv(hue, 0.43, 0.19),
        "surfaceHover": from_hsv(hue, 0.40, 0.28),
        "border": from_hsv(hue, 0.38, 0.38),
        "text": from_hsv(hue, 0.05, 0.96),
        "textMuted": from_hsv(hue, 0.16, 0.76),
        "accent": main,
        "accentHover": from_hsv(contrast, 0.72, 0.95),
        "accentText": from_hsv(hue, 0.55, 0.12),
        "red": "#f2788f", "green": "#a3d39c", "yellow": "#f7c873", "blue": main,
    }


def push_desktop_colors(colors):
    """Bordo delle finestre e LED, solo quando la tavolozza cambia davvero."""
    accent, hover = colors.get("accent", "#a98bfa"), colors.get("accentHover", "#f08a3c")
    if (accent.lower(), hover.lower()) == ("#a98bfa", "#f08a3c"):
        led = {"base": "#7a14ff", "secondo": "#a850ff", "accento": "#ff5a00"}   # tarati a occhio
    else:
        first, second = hsv(accent), hsv(hover)
        led = {"base": from_hsv(first[0], 0.92, 1), "secondo": from_hsv(first[0], 0.68, 1),
               "accento": from_hsv(second[0], 1, 1)}
    path = os.path.expanduser("~/.local/state/colori-desktop.json")
    text = json.dumps({"accento": accent, "contrasto": hover, "led": led}, indent=1)
    try:
        with open(path, encoding="utf-8") as handle:
            if handle.read() == text:
                return
    except OSError:
        pass
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(text)
    for command in (["hyprctl", "reload"], [os.path.expanduser("~/.local/bin/luci"), "aggiorna"]):
        try:
            subprocess.Popen(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        except OSError as error:
            sys.stderr.write(f"{command[0]}: {error}\n")


def firefox_profile():
    root = os.path.expanduser("~/.config/mozilla/firefox")
    if not os.path.isdir(root):
        root = os.path.expanduser("~/.mozilla/firefox")
    parser = configparser.ConfigParser(interpolation=None)
    try:
        parser.read(os.path.join(root, "installs.ini"), encoding="utf-8")
    except (configparser.Error, OSError, UnicodeDecodeError):
        return None
    for section in parser.sections():
        path = os.path.join(root, parser.get(section, "Default", fallback=""))
        if parser.get(section, "Default", fallback="") and os.path.isdir(path):
            return path
    return None


def build_firefox_css(colors):
    c = {name: colors.get(name, "#241c33") for name in
         ("background", "surface", "surfaceHover", "border", "text", "textMuted", "accent", "accentHover", "accentText")}
    return """/* Scritto da impasto a ogni cambio di tavolozza: le modifiche fatte qui si perdono.
   60%% fondi, 30%% accento, 10%% contrasto. Firefox lo legge all'avvio. */
:root {
  color-scheme: dark !important;
  --toolbox-bgcolor: %(background)s !important;
  --toolbox-bgcolor-inactive: %(background)s !important;
  --toolbox-textcolor: %(text)s !important;
  --lwt-accent-color: %(background)s !important;
  --lwt-text-color: %(text)s !important;
  --toolbar-bgcolor: %(surface)s !important;
  --toolbar-color: %(text)s !important;
  --toolbar-field-background-color: %(background)s !important;
  --toolbar-field-focus-background-color: %(background)s !important;
  --toolbar-field-color: %(text)s !important;
  --toolbar-field-focus-color: %(text)s !important;
  --toolbar-field-border-color: %(border)s !important;
  --tab-selected-bgcolor: %(surfaceHover)s !important;
  --tab-selected-textcolor: %(text)s !important;
  --arrowpanel-background: %(surface)s !important;
  --arrowpanel-color: %(text)s !important;
  --arrowpanel-border-color: %(border)s !important;
  --sidebar-background-color: %(background)s !important;
  --sidebar-text-color: %(text)s !important;
  --color-accent-primary: %(accent)s !important;
  --color-accent-primary-hover: %(accentHover)s !important;
  --focus-outline-color: %(accent)s !important;
  --toolbarbutton-icon-fill: %(textMuted)s !important;
}
#navigator-toolbox { background-color: %(background)s !important; border-color: %(border)s !important; }
#nav-bar, #PersonalToolbar { background-color: %(surface)s !important; color: %(text)s !important; }
.tabbrowser-tab[selected] .tab-background { background-color: %(surfaceHover)s !important; box-shadow: inset 0 -2px %(accentHover)s !important; }
.tabbrowser-tab:not([selected]) { color: %(textMuted)s !important; }
.urlbar-background, #urlbar-background, #searchbar { background-color: %(background)s !important; border-color: %(border)s !important; }
#urlbar[focused] > .urlbar-background { border-color: %(accent)s !important; outline-color: %(accent)s !important; }
#sidebar-main, #sidebar-box { background-color: %(background)s !important; color: %(text)s !important; }
""" % c


def write_firefox_css(colors):
    profile = firefox_profile()
    if not profile:
        return
    try:
        os.makedirs(os.path.join(profile, "chrome"), exist_ok=True)
        with open(os.path.join(profile, "chrome", "userChrome.css"), "w", encoding="utf-8") as handle:
            handle.write(build_firefox_css(colors))
        prefs, line = os.path.join(profile, "user.js"), 'user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);\n'
        present = open(prefs, encoding="utf-8").read() if os.path.exists(prefs) else ""
        if line not in present:
            with open(prefs, "a", encoding="utf-8") as handle:
                handle.write(line)
    except OSError as error:
        sys.stderr.write(f"Cannot write Firefox's chrome: {error}\n")

