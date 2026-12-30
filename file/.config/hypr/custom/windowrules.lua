-- Niente blocco o spegnimento schermo mentre si gioca (il controller non conta come attivita')
-- o con qualsiasi finestra a schermo intero, per esempio un video
hl.window_rule({
    name  = "sveglio-schermo-intero",
    match = { class = ".*" },
    idle_inhibit = "fullscreen",
})
hl.window_rule({
    name  = "sveglio-giochi",
    match = { class = "^(steam_app_.*|gamescope|mhgurecomp|mh4u.*)$" },
    idle_inhibit = "always",
})

-- Bordo sottile lilla, con una punta di arancione, attorno alla finestra attiva (0 = nessun bordo)
-- I colori seguono la tavolozza del desktop, se e' cambiata
local accento, contrasto = "a98bfa", "f08a3c"
local file = io.open(os.getenv("HOME") .. "/.local/state/colori-desktop.json")
if file then
    local testo = file:read("a"); file:close()
    accento   = testo:match('"accento": "#(%x+)"') or accento
    contrasto = testo:match('"contrasto": "#(%x+)"') or contrasto
end
hl.config({
    general = {
        border_size = 2,
        col = {
            active_border   = { colors = { "rgba(" .. accento .. "ee)", "rgba(" .. accento .. "ee)", "rgba(" .. accento .. "ee)", "rgba(" .. contrasto .. "ee)" }, angle = 45 },
            inactive_border = "rgba(4a3c6366)",
        },
    },
})

-- I giochi si aprono sul Samsung (il BenQ e' in verticale)
hl.window_rule({
    name    = "giochi-samsung",
    match   = { class = "^(steam_app_.*|gamescope|mhgurecomp|mh4u.*)$" },
    monitor = "DP-3",
})

-- Vetro sfocato dietro la finestra delle applicazioni, non dietro tutto lo schermo
hl.layer_rule({
    name  = "applicazioni-sfocatura",
    match = { namespace = "^(impasto-applicazioni)$" },

    blur         = true,
    ignore_alpha = 0.4,
})
