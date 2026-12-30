// bordi <schermo> <foto al secondo>
// Legge solo i quattro bordi dello schermo e scrive, per ogni foto, COLONNE*2 + RIGHE*2 terne RGB:
// sopra (sx->dx), destra (alto->basso), sotto (sx->dx), sinistra (alto->basso).
// Chiede le foto solo quando l'immagine cambia: a schermo fermo non consuma nulla.
#define _GNU_SOURCE
#include <errno.h>
#include <poll.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>
#include <wayland-client.h>
#include "wlr-screencopy.h"

#define COLONNE 32
#define RIGHE 18
#define SCHERMI 8

static struct wl_shm *shm;
static struct zwlr_screencopy_manager_v1 *gestore;
static struct { struct wl_output *o; char nome[64]; int l, a, scala; int32_t trasf; } schermi[SCHERMI];
static int quanti;

struct lato {
    struct wl_buffer *buffer; uint8_t *dati; size_t byte;
    uint32_t formato, l, a, passo; struct zwlr_screencopy_frame_v1 *foto; int visto, capovolto, fatto, errore, parti, verticale, inizio;
};
static struct lato lati[4];
static uint8_t uscita[(COLONNE + RIGHE) * 2 * 3];

static void media(struct lato *s) {
    for (int p = 0; p < s->parti; p++) {
        uint32_t x0 = 0, x1 = s->l, y0 = 0, y1 = s->a;
        if (s->verticale) { y0 = s->a * p / s->parti; y1 = s->a * (p + 1) / s->parti; }
        else              { x0 = s->l * p / s->parti; x1 = s->l * (p + 1) / s->parti; }
        uint64_t r = 0, g = 0, b = 0, n = 0;
        for (uint32_t y = y0; y < y1; y += 3) {          // un punto ogni tre basta per una media
            const uint32_t *riga = (const uint32_t *)(s->dati + (size_t)(s->capovolto ? s->a - 1 - y : y) * s->passo);
            for (uint32_t x = x0; x < x1; x += 3) {
                uint32_t v = riga[x], c1, c2, c3;
                int dieci = s->formato == WL_SHM_FORMAT_XRGB2101010 || s->formato == WL_SHM_FORMAT_ARGB2101010
                         || s->formato == WL_SHM_FORMAT_XBGR2101010 || s->formato == WL_SHM_FORMAT_ABGR2101010;
                if (dieci) { c1 = v >> 22 & 255; c2 = v >> 12 & 255; c3 = v >> 2 & 255; }
                else       { c1 = v >> 16 & 255; c2 = v >> 8 & 255;  c3 = v & 255; }
                if (s->formato == WL_SHM_FORMAT_XBGR8888 || s->formato == WL_SHM_FORMAT_ABGR8888
                    || s->formato == WL_SHM_FORMAT_XBGR2101010 || s->formato == WL_SHM_FORMAT_ABGR2101010) { uint32_t t = c1; c1 = c3; c3 = t; }
                r += c1 * c1; g += c2 * c2; b += c3 * c3; n++;     // media dei quadrati: vicina alla luce vera
            }
        }
        uint8_t *u = uscita + (s->inizio + p) * 3;
        uint64_t m[3] = { r, g, b };
        for (int i = 0; i < 3; i++) { uint32_t q = n ? m[i] / n : 0, k = 0; while ((k + 1) * (k + 1) <= q) k++; u[i] = k; }
    }
}

static void f_buffer(void *d, struct zwlr_screencopy_frame_v1 *f, uint32_t formato, uint32_t l, uint32_t a, uint32_t passo) {
    struct lato *s = d; size_t byte = (size_t)passo * a;
    if (passo < l * 4) { s->errore = 1; return; }
    if (!s->buffer || s->byte != byte || s->formato != formato || s->l != l) {
        if (s->buffer) { wl_buffer_destroy(s->buffer); munmap(s->dati, s->byte); s->buffer = NULL; }
        int fd = memfd_create("bordi", MFD_CLOEXEC);
        if (fd < 0 || ftruncate(fd, byte)) { s->errore = 1; if (fd >= 0) close(fd); return; }
        s->dati = mmap(NULL, byte, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
        if (s->dati == MAP_FAILED) { close(fd); s->errore = 1; return; }
        struct wl_shm_pool *pool = wl_shm_create_pool(shm, fd, byte);
        s->buffer = wl_shm_pool_create_buffer(pool, 0, l, a, passo, formato);
        wl_shm_pool_destroy(pool); close(fd);
        s->byte = byte; s->formato = formato; s->l = l; s->a = a; s->passo = passo;
    }
}
static void f_flags(void *d, struct zwlr_screencopy_frame_v1 *f, uint32_t v) { ((struct lato *)d)->capovolto = v & 1; }
static void f_ready(void *d, struct zwlr_screencopy_frame_v1 *f, uint32_t h, uint32_t l, uint32_t n) { media(d); ((struct lato *)d)->fatto = 1; }
static void f_failed(void *d, struct zwlr_screencopy_frame_v1 *f) { ((struct lato *)d)->errore = 1; }
static void f_damage(void *d, struct zwlr_screencopy_frame_v1 *f, uint32_t x, uint32_t y, uint32_t l, uint32_t a) {}
static void f_dmabuf(void *d, struct zwlr_screencopy_frame_v1 *f, uint32_t a, uint32_t b, uint32_t c) {}
static void f_done(void *d, struct zwlr_screencopy_frame_v1 *f) {
    struct lato *s = d;
    if (!s->buffer) { s->errore = 1; return; }
    if (!s->visto) zwlr_screencopy_frame_v1_copy(f, s->buffer);
    else zwlr_screencopy_frame_v1_copy_with_damage(f, s->buffer);
}
static const struct zwlr_screencopy_frame_v1_listener ascolta = { f_buffer, f_flags, f_ready, f_failed, f_damage, f_dmabuf, f_done };

static void o_geometry(void *d, struct wl_output *o, int32_t x, int32_t y, int32_t a, int32_t b, int32_t s, const char *m, const char *n, int32_t t) { schermi[(intptr_t)d].trasf = t; }
static void o_mode(void *d, struct wl_output *o, uint32_t f, int32_t l, int32_t a, int32_t r) {}
static void o_done(void *d, struct wl_output *o) {}
static void o_scale(void *d, struct wl_output *o, int32_t s) {}
static void o_name(void *d, struct wl_output *o, const char *n) { snprintf(schermi[(intptr_t)d].nome, 64, "%s", n); }
static void o_desc(void *d, struct wl_output *o, const char *n) {}
static const struct wl_output_listener ascolta_o = { o_geometry, o_mode, o_done, o_scale, o_name, o_desc };

static void r_global(void *d, struct wl_registry *r, uint32_t id, const char *i, uint32_t v) {
    if (!strcmp(i, wl_shm_interface.name)) shm = wl_registry_bind(r, id, &wl_shm_interface, 1);
    else if (!strcmp(i, zwlr_screencopy_manager_v1_interface.name) && v >= 3) gestore = wl_registry_bind(r, id, &zwlr_screencopy_manager_v1_interface, 3);
    else if (!strcmp(i, wl_output_interface.name) && v >= 4 && quanti < SCHERMI) {
        schermi[quanti].o = wl_registry_bind(r, id, &wl_output_interface, 4);
        wl_output_add_listener(schermi[quanti].o, &ascolta_o, (void *)(intptr_t)quanti); quanti++;
    }
}
static void r_remove(void *d, struct wl_registry *r, uint32_t id) {}
static const struct wl_registry_listener ascolta_r = { r_global, r_remove };

int main(int c, char **v) {
    if (c != 5) { fprintf(stderr, "bordi <schermo> <larghezza> <altezza> <foto al secondo>\n"); return 2; }
    int L = atoi(v[2]), A = atoi(v[3]), fps = atoi(v[4]), spesso = A / 12;
    if (L < 100 || A < 100 || fps < 1 || fps > 60) return 2;
    struct wl_display *w = wl_display_connect(NULL);
    if (!w) { fprintf(stderr, "Wayland non raggiungibile\n"); return 1; }
    struct wl_registry *r = wl_display_get_registry(w);
    wl_registry_add_listener(r, &ascolta_r, NULL); wl_display_roundtrip(w); wl_display_roundtrip(w);
    struct wl_output *o = NULL;
    for (int i = 0; i < quanti; i++) if (!strcmp(schermi[i].nome, v[1])) o = schermi[i].o;
    if (!o || !shm || !gestore) { fprintf(stderr, "schermo o cattura non disponibili\n"); return 1; }
    int zone[4][4] = { {0, 0, L, spesso}, {L - spesso, 0, spesso, A}, {0, A - spesso, L, spesso}, {0, 0, spesso, A} };
    int inizi[4] = { 0, COLONNE, COLONNE + RIGHE, COLONNE * 2 + RIGHE };
    for (int i = 0; i < 4; i++) { lati[i].verticale = i & 1; lati[i].parti = i & 1 ? RIGHE : COLONNE; lati[i].inizio = inizi[i]; }
    int sbagli = 0;
    for (;;) {
        struct timespec t0, t1; clock_gettime(CLOCK_MONOTONIC, &t0);
        // I quattro lati si chiedono insieme: cosi' escono dallo stesso disegno dello schermo. Uno alla volta
        // Hyprland lo ridisegnava per ognuno e si mangiava un core intero. Chi non cambia resta in attesa.
        for (int i = 0; i < 4; i++) if (!lati[i].foto) {
            lati[i].fatto = lati[i].errore = 0;
            lati[i].foto = zwlr_screencopy_manager_v1_capture_output_region(gestore, 0, o, zone[i][0], zone[i][1], zone[i][2], zone[i][3]);
            zwlr_screencopy_frame_v1_add_listener(lati[i].foto, &ascolta, &lati[i]);
        }
        int pronti = 0, male = 0;
        while (!pronti && !male) {
            if (wl_display_dispatch(w) < 0) return 1;
            for (int i = 0; i < 4; i++) if (lati[i].foto && (lati[i].fatto || lati[i].errore)) {
                zwlr_screencopy_frame_v1_destroy(lati[i].foto); lati[i].foto = NULL;
                if (lati[i].errore) male = 1; else pronti = lati[i].visto = 1;
            }
        }
        if (male) { if (++sbagli > 20) return 1; usleep(200000); continue; }
        sbagli = 0;
        if (write(1, uscita, sizeof uscita) != sizeof uscita) return 0;
        clock_gettime(CLOCK_MONOTONIC, &t1);
        long us = 1000000 / fps - ((t1.tv_sec - t0.tv_sec) * 1000000 + (t1.tv_nsec - t0.tv_nsec) / 1000);
        if (us > 0) usleep(us);
    }
}
