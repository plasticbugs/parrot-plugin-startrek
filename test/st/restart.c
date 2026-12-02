// restart.c -- st_init() again is the board at power on: the settings page
// (keypad 3) starts the board again with its DIP switches changed, and a
// restart must leave nothing of the run before it. Not for the cart.
//
//   restart ROMDIR fresh|again OUT
//
// ROMDIR holds MAME's startrek set, unzipped (test/st/setup.sh makes one).
// "fresh" powers the board on with D3D2 95 (2 photon torpedoes, medium)
// and plays st_host's bot's coins, start and game; "again" powers it on
// with MAME's 8d 33, plays a game for a while, then st_init()s it again
// with 95 33 and plays the same. Each writes a line a frame (the RAMs',
// the vectors' and the sound chips' writes' hashes, the three CPUs'
// registers and cycles) to OUT: the two files must be the same.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "st.h"
#include "st48.h"
#include "stz80.h"

static uint8_t maincpu[0xc000], speech_cpu[0x800], speech_data[0x4000], sine[0x400];

static void load(const char *dir, const char *name, uint8_t *dst, size_t size) {
	char path[1024];
	snprintf(path, sizeof path, "%s/%s", dir, name);
	FILE *f = fopen(path, "rb");
	if (!f || fread(dst, 1, size, f) != size) { fprintf(stderr, "restart: can't read %s\n", path); exit(2); }
	fclose(f);
}

static uint32_t fnv(uint32_t h, const void *v, size_t n) {
	const uint8_t *p = v;
	while (n--) h = (h ^ *p++) * 16777619u;
	return h;
}

// the sound chips' inputs, with their times, hashed a frame at a time
static uint32_t snd = 2166136261u;
void st_sp_sample(uint32_t index, int8_t dac) {
	snd = fnv(snd, &index, sizeof index);
	snd = fnv(snd, &dac, 1);
}
void st_usb_write(uint64_t tick, int reg, uint8_t value) {
	snd = fnv(snd, &tick, sizeof tick);
	snd = fnv(snd, &reg, sizeof reg);
	snd = fnv(snd, &value, 1);
}
void st_gain_write(uint64_t tick, uint8_t control) {
	snd = fnv(snd, &tick, sizeof tick);
	snd = fnv(snd, &control, 1);
}

// st_host's bot: two coins, a start, then turns, phasers, a photon torpedo
// now and then, impulse and warp
static void inputs(int n) {
	uint8_t d7d6 = 0xdf, fc = 0;
	if ((n >= 40 && n < 44) || (n >= 80 && n < 84)) d7d6 &= (uint8_t)~0x01;
	if (n >= 140 && n < 144) fc |= 0x01;
	int8_t dial = 0;
	if (n >= 200) {
		static const int8_t turn[8] = {3, 0, -5, 2, 0, 8, -2, -9};
		const int t = n - 200;
		dial = turn[(t / 37) % 8];
		if ((t % 9) < 3) fc |= 0x08;
		if ((t % 150) < 4) fc |= 0x04;
		if ((t % 400) < 90) fc |= 0x10;
		if ((t % 1300) > 1250) fc |= 0x20;
	}
	st_in.d7d6 = d7d6;
	st_in.d5d4 = 0xff;
	st_in.fc = fc;
	st_in.dial = dial;
}

static void regs48(uint32_t *h, int which) {
	st48_regs_t r;
	memset(&r, 0, sizeof r);            // (the hash takes its padding too)
	if (which) st_speech_regs(&r); else st_usb_regs(&r);
	*h = fnv(*h, &r, sizeof r);
}

static void play(FILE *out, int frames) {
	for (int n = 1; n <= frames; n++) {
		inputs(n);
		snd = 2166136261u;
		st_frame();
		uint32_t h = fnv(2166136261u, st_ram, sizeof st_ram);
		h = fnv(h, st_vram, sizeof st_vram);
		h = fnv(h, st_usb_pgm, sizeof st_usb_pgm);
		h = fnv(h, st_usb_work, sizeof st_usb_work);
		z80_regs_t r;
		memset(&r, 0, sizeof r);
		stz_regs(&r);
		h = fnv(h, &r, sizeof r);
		regs48(&h, 0);
		regs48(&h, 1);
		st_misc_t m;
		memset(&m, 0, sizeof m);
		st_misc(&m);
		h = fnv(h, &m, sizeof m);
		uint32_t v = fnv(2166136261u, st_segs, sizeof st_segs[0] * st_nsegs);
		if (out)
			fprintf(out, "%d %08x %08x %08x %u %llu %llu %llu %llu %u\n", n, h, v, snd, st_nsegs, (unsigned long long)st_time(),
			        (unsigned long long)st_cycles(), (unsigned long long)st_usb_cycles(),
			        (unsigned long long)st_speech_cycles(), st_frames);
	}
}

int main(int argc, char **argv) {
	if (argc != 4 || (strcmp(argv[2], "fresh") && strcmp(argv[2], "again"))) {
		fprintf(stderr, "usage: restart ROMDIR fresh|again OUT\n");
		return 2;
	}
	const char *dir = argv[1];
	load(dir, "1873.cpu-u25", maincpu, 0x800);
	for (int i = 0; i < 23; i++) {
		char name[32];
		snprintf(name, sizeof name, "%d.prom-u%d", 1848 + i, 1 + i);
		load(dir, name, maincpu + 0x800 + 0x800 * i, 0x800);
	}
	load(dir, "1607.speech-u7", speech_cpu, 0x800);
	load(dir, "1871.speech-u6", speech_data, 0x1000);
	load(dir, "1872.speech-u5", speech_data + 0x1000, 0x1000);
	load(dir, "s-c.xyt-u39", sine, 0x400);
	st_roms_t roms = {maincpu, speech_cpu, speech_data, sine};
	FILE *out = fopen(argv[3], "w");
	if (!out) { perror(argv[3]); return 2; }
	inputs(0);
	if (!strcmp(argv[2], "fresh")) {
		st_in.d3d2 = 0x95;
		st_in.d1d0 = 0x33;
		st_init(&roms);
	} else {
		st_init(&roms);
		play(NULL, 3000);                   // a game, under way
		st_in.d3d2 = 0x95;
		st_in.d1d0 = 0x33;
		inputs(0);
		st_init(&roms);                     // (the plugin's page_back: st_init, strun_start)
	}
	play(out, 3600);
	fclose(out);
	printf("restart %s: 3600 frames, main CPU at %llu cycles\n", argv[2], (unsigned long long)st_cycles());
	return 0;
}
