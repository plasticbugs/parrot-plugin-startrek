// stcard.h -- the ROMs on the card, through fsro: the file the menu found
// for NEEDS (firmware 1.11), then the rest of its folder; under an older
// menu /ARCADE/startrek.zip and its folder, then loose or zipped in
// /STARTREK (MAME's startrek.zip, as it is), or /STARTREK.ZIP. Portable:
// the plugin and the Mac model build it. (Time Pilot's tpcard.c, from
// Donkey Kong's.)
#pragma once
#include <stdbool.h>
#include <stdint.h>

#include "cvsd.h"                       // (fs_t: the SDK's sdplayer/fsro.h)
#include "stroms.h"

#define STCARD_HOME "/STARTREK"
#define STCARD_ZIP  "/STARTREK.ZIP"

// path's file f (the set where the menu found it: cvsd_need), then the
// other files in its folder (f skipped by its first cluster), until all
// are found. found: those found already, never taken twice. Each ROM to
// its place (stroms.h). A zip is never read whole: its directory, then
// each wanted entry's packed bytes into buf and unpacked after them.
// buf: max bytes (the directory, and a packed ROM with the ROM after it,
// must fit); tick: called between sectors (the plugin serves the
// console), or NULL. Returns stroms' found bits.
uint32_t stcard_load_here(fs_t *fs, const char *path, const fs_file_t *f, uint32_t found, uint8_t *buf, uint32_t max,
                          void (*tick)(void));
// Every file in STCARD_HOME, then STCARD_ZIP (where the set was before
// NEEDS), until all are found, as stcard_load_here.
uint32_t stcard_load_roms(fs_t *fs, uint32_t found, uint8_t *buf, uint32_t max, void (*tick)(void));
