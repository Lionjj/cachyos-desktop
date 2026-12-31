# CachyOS, a modo mio

Le personalizzazioni del mio desktop: CachyOS, [Hyprland](https://hypr.land) e la shell [Impasto](https://github.com/andreumassanet/impasto), in **viola e arancione** secondo la regola 60/30/10: fondi viola scuro, comandi lilla, arancione solo dove serve attenzione. Cresce un po' alla volta.

![Scrivania](schermate/scrivania.png)

| Applicazioni | Centro di controllo |
|---|---|
| ![Applicazioni](schermate/applicazioni.png) | ![Centro di controllo](schermate/centro.png) |

<details><summary>Schermo verticale</summary>

![Schermo verticale](schermate/verticale.png)

</details>

## Cosa c'è

| Parte | Cosa fa | Dove |
|---|---|---|
| **Notch e barra** | Vetro viola, notch che scende sopra i giochi, avvisi Bluetooth | `.config/pet-valstrax/applica.sh` |
| **Discord nel notch** | Chi c'è in chiamata, chi parla, pulsanti per microfono, audio e uscita | `.local/bin/discord-notch` |
| **Finestra Applicazioni** | Tutte le app in una griglia con ricerca, dal pulsante del dock | `.config/pet-valstrax/applicazioni` |
| **Icone** | Set Phosphor a due toni in tutta la shell: contorno pieno, interno velato, nel colore della tavolozza | `.config/pet-valstrax/icone` |
| **Modalità gioco** | Ferma sfondi ed effetti mentre si gioca, poi ripristina | `.local/bin/modalita-gioco` |
| **Modalità** | Normale, Gioco, Film e Lavoro con Super+M o dal centro di controllo: notifiche, effetti, LED e sfondi insieme | `.config/pet-valstrax/modi`, `.local/bin/risparmio-desktop` |
| **Colori** | Tavolozza 60/30/10 presa dallo sfondo, oppure Personale: scegli due colori (Aspetto → Tavolozza, o il comando `colori`) e il resto si calcola; bordi, LED e Firefox seguono quella scelta | `.config/pet-valstrax/colori` |
| **Avvio** | Animazioni Plymouth a scelta (paesaggi in pixel art con stelle cadenti: collina, deserto, montagne, mare, bosco; oppure cometa e anello), nei colori della tavolozza: comando `avvio` | `.config/avvio-impasto`, `.local/bin/avvio` |
| **LED** | Striscia dietro lo schermo che nei giochi e nei video a schermo intero segue le immagini (tipo Ambilight), scheda madre MSI, pompa e ventole Corsair e tastiera Keychron Q2 nei colori del desktop | `.local/bin/luci`, `.config/luci` |
| **Misure** | Fotogrammi, memoria video e temperature durante il gioco | `.local/bin/misura-gioco` |
| **AirPods** | Associa, collega e scollega con un tasto | `.local/bin/airpods-associa`, `cuffie` |
| **Aggiornamenti** | Automatici, con controllo del desktop alla fine | `.local/bin/aggiorna` |
| **Terminale** | Kitty viola, scena animata che si adatta alla finestra, colore del vetro con il comando `vetro` | `.config/kitty`, `.config/fish` |
| **Sfondi animati** | Uno per schermo, con Frame | `.local/bin/sfondo-avvia` |

`impostazioni-impasto.json` contiene le mie scelte di aspetto per Impasto, da copiare a mano se piacciono.

## Installazione

È la configurazione di **un PC preciso** (due schermi, uno verticale, scheda NVIDIA): conviene leggere e prendere i pezzi che servono. Per copiare tutto serve Impasto in `~/impasto`, poi:

```
./installa.sh
```

I file sostituiti vengono conservati, e alla fine lo script elenca i passi da fare a mano. `applica.sh` parte sempre dagli originali di Impasto: se una versione nuova cambia un punto, salta quel file e lo dice. Per togliere le modifiche: `applica.sh annulla`.

### Nota sui LED

`luci` usa OpenRGB solo per la scheda madre. Prima di usarlo, in `~/.config/OpenRGB/OpenRGB.json` conviene lasciare attivo solo il rilevatore della propria scheda, così OpenRGB non tocca il controller di pompa e ventole. Le uscite `JRAINBOW` vanno dichiarate una volta, altrimenti vengono saltate: `openrgb -d MSI -z 1 -sz 100`, poi lo stesso con `-z 2`.

## Cosa non c'è

Sfondi, animazioni e disegni dei giochi, che non sono miei da distribuire. Senza di loro tutto il resto funziona. Uno sfondo libero negli stessi colori si disegna con `.config/sfondi/dune/crea.py`.

## Salvare una modifica

`./salva "cosa è cambiato"` raccoglie i file di `elenco.txt`, si ferma se trova chiavi, dati personali o immagini, poi fa commit e push.

## Licenze e crediti

GPL-3.0, come Impasto, da cui derivano le modifiche alla shell. Le icone sono di [Phosphor](https://phosphoricons.com) (MIT). L'idea di Discord nel notch viene da [Crest](https://github.com/andrealo20/crest).
