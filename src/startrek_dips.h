// startrek_dips.h -- made by tools/mkdips.py from MAME 0.288's startrek (Star Trek); don't edit.
// Its ports: 0 D3D2, 1 D1D0.
// Command: tools/mkdips.py startrek --title 'STAR TREK' --label '2 Coins/1 Credit 5/3 6/4=2COIN/1CR 5/3 6/4' --label '1 Coin/2 Credits 5/11=1 COIN/2 CR 5/11' -o src/startrek_dips.h
#pragma once
#include "dips/dips.h"

static const dips_switch_t startrek_dips_sw[] = {
    {"DEMO SOUNDS", 0, 0x02, 0, 2},   // D3D2 Demo Sounds
    {"TORPEDOES", 0, 0x0c, 2, 4},   // D3D2 Photon Torpedoes
    {"DIFFICULTY", 0, 0x30, 6, 4},   // D3D2 Difficulty
    {"BONUS LIFE", 0, 0xc0, 10, 4},   // D3D2 Bonus Life
    {"COIN A", 1, 0x0f, 14, 16},   // D1D0 Coin A
};

static const dips_option_t startrek_dips_opt[] = {
    {0x02, DIPS_ALWAYS, 0, 0, "OFF"},
    {0x00, DIPS_ALWAYS, 0, 0, "ON"},
    {0x00, DIPS_ALWAYS, 0, 0, "1"},
    {0x04, DIPS_ALWAYS, 0, 0, "2"},
    {0x08, DIPS_ALWAYS, 0, 0, "3"},
    {0x0c, DIPS_ALWAYS, 0, 0, "4"},
    {0x00, DIPS_ALWAYS, 0, 0, "EASY"},
    {0x10, DIPS_ALWAYS, 0, 0, "MEDIUM"},
    {0x20, DIPS_ALWAYS, 0, 0, "HARD"},
    {0x30, DIPS_ALWAYS, 0, 0, "TOURNAMENT"},
    {0x00, DIPS_ALWAYS, 0, 0, "10000"},
    {0x40, DIPS_ALWAYS, 0, 0, "20000"},
    {0x80, DIPS_ALWAYS, 0, 0, "30000"},
    {0xc0, DIPS_ALWAYS, 0, 0, "40000"},
    {0x00, DIPS_ALWAYS, 0, 0, "4 COIN/1 CRED"},
    {0x01, DIPS_ALWAYS, 0, 0, "3 COIN/1 CRED"},
    {0x09, DIPS_ALWAYS, 0, 0, "2COIN/1CR 5/3 6/4"},
    {0x0a, DIPS_ALWAYS, 0, 0, "2 COIN/1 CRED 4/3"},
    {0x02, DIPS_ALWAYS, 0, 0, "2 COIN/1 CRED"},
    {0x03, DIPS_ALWAYS, 0, 0, "1 COIN/1 CRED"},
    {0x0b, DIPS_ALWAYS, 0, 0, "1 COIN/1 CRED 5/6"},
    {0x0c, DIPS_ALWAYS, 0, 0, "1 COIN/1 CRED 4/5"},
    {0x0d, DIPS_ALWAYS, 0, 0, "1 COIN/1 CRED 2/3"},
    {0x04, DIPS_ALWAYS, 0, 0, "1 COIN/2 CRED"},
    {0x0f, DIPS_ALWAYS, 0, 0, "1 COIN/2 CRED 4/9"},
    {0x0e, DIPS_ALWAYS, 0, 0, "1 COIN/2 CR 5/11"},
    {0x05, DIPS_ALWAYS, 0, 0, "1 COIN/3 CRED"},
    {0x06, DIPS_ALWAYS, 0, 0, "1 COIN/4 CRED"},
    {0x07, DIPS_ALWAYS, 0, 0, "1 COIN/5 CRED"},
    {0x08, DIPS_ALWAYS, 0, 0, "1 COIN/6 CRED"},
};

static const dips_game_t startrek_dips = {
    "STAR TREK", "startrek", 2, 5, 0,
    {0x8d, 0x33},
    {0xfe, 0x0f},
    startrek_dips_sw, startrek_dips_opt,
};
