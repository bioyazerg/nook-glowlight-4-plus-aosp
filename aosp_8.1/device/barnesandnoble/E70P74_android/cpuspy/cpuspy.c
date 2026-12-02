#define _POSIX_C_SOURCE 200809L

#include <errno.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#define MAX_FREQS   64
#define TIS_PATH    "/sys/devices/system/cpu/cpu0/cpufreq/stats/time_in_state"
#define AVAIL_PATH  "/sys/devices/system/cpu/cpu0/cpufreq/scaling_available_frequencies"
#define BASE_PATH   "/data/local/tmp/.cpuspy_baseline"
#define BASE_TMP    "/data/local/tmp/.cpuspy_baseline.tmp"

typedef struct { int64_t khz; int64_t ms; } freq_t;
typedef struct { int64_t bt; size_t n; freq_t e[MAX_FREQS]; } snap_t;

static int64_t now_bt(void) {
    struct timespec ts;
    if (clock_gettime(CLOCK_BOOTTIME, &ts) != 0) return -1;
    return (int64_t)ts.tv_sec * 1000LL + (int64_t)(ts.tv_nsec / 1000000LL);
}

static int cmp_desc(const void *a, const void *b) {
    const freq_t *fa = (const freq_t *)a, *fb = (const freq_t *)b;
    return (fa->khz < fb->khz) - (fa->khz > fb->khz);
}

static void upsert(snap_t *s, int64_t khz, int64_t ms) {
    for (size_t i = 0; i < s->n; i++) {
        if (s->e[i].khz == khz) { s->e[i].ms = ms; return; }
    }
    if (s->n < MAX_FREQS) {
        s->e[s->n].khz = khz;
        s->e[s->n].ms = ms;
        s->n++;
    }
}

static int64_t get_ms(const snap_t *s, int64_t khz) {
    for (size_t i = 0; i < s->n; i++) {
        if (s->e[i].khz == khz) return s->e[i].ms;
    }
    return 0;
}

static int read_cur(snap_t *s, bool avail) {
    memset(s, 0, sizeof(*s));
    if ((s->bt = now_bt()) < 0) { perror("clock_gettime"); return -1; }
    long hz = sysconf(_SC_CLK_TCK);
    if (hz <= 0) hz = 100;
    if (avail) {
        FILE *fa = fopen(AVAIL_PATH, "r");
        if (fa) {
            int64_t f = 0;
            while (fscanf(fa, "%" SCNd64, &f) == 1) if (f > 0) upsert(s, f, 0);
            fclose(fa);
        }
    }
    FILE *fp = fopen(TIS_PATH, "r");
    if (!fp) { fprintf(stderr, "cpuspy: open %s: %s\n", TIS_PATH, strerror(errno)); return -1; }
    int64_t f = 0, ticks = 0;
    while (fscanf(fp, "%" SCNd64 " %" SCNd64, &f, &ticks) == 2) upsert(s, f, (ticks * 1000LL) / hz);
    fclose(fp);
    if (s->n == 0) return -1;
    qsort(s->e, s->n, sizeof(freq_t), cmp_desc);
    return 0;
}

static int save_base(const snap_t *s) {
    FILE *fp = fopen(BASE_TMP, "w");
    if (!fp) return -1;
    fprintf(fp, "boottime %" PRId64 "\n", s->bt);
    for (size_t i = 0; i < s->n; i++) fprintf(fp, "%" PRId64 " %" PRId64 "\n", s->e[i].khz, s->e[i].ms);
    if (fclose(fp) != 0) { unlink(BASE_TMP); return -1; }
    chmod(BASE_TMP, 0666);
    if (rename(BASE_TMP, BASE_PATH) != 0) { unlink(BASE_TMP); return -1; }
    chmod(BASE_PATH, 0666);
    return 0;
}

static bool load_base(snap_t *b) {
    memset(b, 0, sizeof(*b));
    FILE *fp = fopen(BASE_PATH, "r");
    if (!fp) return false;
    if (fscanf(fp, "boottime %" SCNd64, &b->bt) != 1 || b->bt < 0) { fclose(fp); return false; }
    int64_t f = 0, ms = 0;
    while (fscanf(fp, "%" SCNd64 " %" SCNd64, &f, &ms) == 2) upsert(b, f, ms);
    fclose(fp);
    return b->n > 0;
}

static void fmt_dur(int64_t ms, char *b, size_t n) {
    if (ms < 0) ms = 0;
    int64_t s = ms / 1000LL, d = s / 86400LL, r = s % 86400LL;
    if (d > 0) snprintf(b, n, "%" PRId64 "d %02" PRId64 ":%02" PRId64 ":%02" PRId64, d, r / 3600LL, (r % 3600LL) / 60LL, r % 60LL);
    else snprintf(b, n, "%02" PRId64 ":%02" PRId64 ":%02" PRId64, r / 3600LL, (r % 3600LL) / 60LL, r % 60LL);
}

static void print_row(const char *lbl, int64_t ms, int64_t tot) {
    char dur[32], bar[21];
    fmt_dur(ms, dur, sizeof(dur));
    double pct = (tot > 0) ? (100.0 * (double)ms / (double)tot) : 0.0;
    if (pct > 100.0) pct = 100.0;
    if (pct < 0.0) pct = 0.0;
    int fill = (int)((pct / 100.0) * 20.0 + 0.5);
    for (int i = 0; i < 20; i++) bar[i] = (i < fill) ? '#' : ' ';
    bar[20] = '\0';
    printf("%-14s %11s  %5.1f%%  [%s]\n", lbl, dur, pct, bar);
}

int main(int argc, char **argv) {
    bool clear_mode = false;
    if (argc == 2 && (!strcmp(argv[1], "-c") || !strcmp(argv[1], "--clear"))) clear_mode = true;
    else if (argc > 1) { fprintf(stderr, "Usage: cpuspy [-c|--clear]\n"); return 1; }

    snap_t cur;
    if (read_cur(&cur, !clear_mode) != 0) return 1;
    if (clear_mode) {
        if (save_base(&cur) != 0) return 1;
        printf("CPU Spy timers cleared.\n");
        return 0;
    }

    snap_t base;
    bool has_base = load_base(&base);
    if (has_base && cur.bt < base.bt) { has_base = false; unlink(BASE_PATH); }

    int64_t deltas[MAX_FREQS], act = 0;
    for (size_t i = 0; i < cur.n; i++) {
        int64_t bms = has_base ? get_ms(&base, cur.e[i].khz) : 0;
        if (has_base && cur.e[i].ms < bms) { has_base = false; unlink(BASE_PATH); i = (size_t)-1; act = 0; continue; }
        deltas[i] = cur.e[i].ms - bms;
        act += deltas[i];
    }
    int64_t tot = cur.bt - (has_base ? base.bt : 0);
    if (tot < act) tot = act;
    int64_t ds = tot - act;

    char tstr[32];
    fmt_dur(tot, tstr, sizeof(tstr));
    printf("CPU Spy (%s)\nTotal State Time: %s\n\n%-14s %11s  %6s  %s\n---------------------------------------------------------\n",
           has_base ? "since clear" : "since boot", tstr, "State", "Time", "Pct", "Distribution");

    int64_t unused[MAX_FREQS];
    size_t un = 0;
    for (size_t i = 0; i < cur.n; i++) {
        if (deltas[i] <= 0) { unused[un++] = cur.e[i].khz; continue; }
        char lbl[24];
        snprintf(lbl, sizeof(lbl), "%" PRId64 " MHz", cur.e[i].khz / 1000LL);
        print_row(lbl, deltas[i], tot);
    }
    if (ds > 0 || act == 0) print_row("Deep Sleep", ds, tot);
    if (un > 0) {
        printf("\nUnused States:\n");
        for (size_t i = 0; i < un; i++) printf("%" PRId64 " MHz%s", unused[i] / 1000LL, (i + 1 < un) ? ", " : "\n");
    }
    return 0;
}
