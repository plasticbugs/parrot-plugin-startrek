#!/bin/sh
# test/dips.sh -- the settings page (keypad 3, lib/dips) on the Mac.
#
#   ST_ROMS=path/to/startrek.zip [MAME_ROMPATH=folder/with/coleco.zip] test/dips.sh
#
#   1. lib/dips's own test: the keys, the page's lines, the file's bytes
#   2. test/st/restart.c: st_init() again with the switches changed is the
#      board at power on with them, frame for frame (after a game under way)
#   3. src/ on the kit's model of the console and the card (test/host), as
#      test/run.sh runs it:
#        dips-menu   a card as firmware 1.14's menu leaves it (startrek.dip,
#                    16 zeros, made beside the set): keypad 3, down to
#                    TORPEDOES, left twice (4 to 2), keypad 3 again: the file
#                    has them, the game starts again, and a game has 2
#        dips-kept   the same card again, the page left shut: 2 from the start
#        dips-old    a card with no startrek.dip (a menu before 1.14): the page
#                    says the change isn't kept, the game has 2 all the same,
#                    and no file is made (the plugin makes none:
#                    DIPS_NO_CREATE, src/stdips.c)
#        dips-none   a card with no startrek.dip, the page never opened: no
#                    file, 4
#      Each run's lists then go to the real kernel in headless MAME
#      (tools/mame-replay.sh, with the BIOS in MAME_ROMPATH), and MAME's
#      picture must be the model's.
#
# The photon torpedoes are the short bars right of PHOTON TORPEDOES at the
# bottom of the screen, one a torpedo. test/st/compare.sh game with
# ST_DSW="95 33" checks the board against MAME with the switches changed.
# Output in a new folder each time, $TMPDIR/startrek-dips.XXXXXX (it says
# which).
set -e
here=$(cd "$(dirname "$0")" && pwd)
top=$(cd "$here/.." && pwd)
out=$(mktemp -d "${TMPDIR:-/tmp}/startrek-dips.XXXXXX")
echo "(output in $out)"
status=0
cc=${CC:-cc}
flags="-std=c11 -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined -Wall -Wextra -Wno-missing-field-initializers"

echo "lib/dips"
# shellcheck disable=SC2086
$cc $flags -I"$top/lib" "$top/lib/dips/test.c" "$top/lib/dips/dips.c" -o "$out/dips-test"
"$out/dips-test" | tail -1 || status=1

[ -n "$ST_ROMS" ] || { echo "(the rest needs ST_ROMS, MAME's startrek.zip)"; exit $status; }
[ -f "$ST_ROMS" ] || { echo "test/dips.sh: no $ST_ROMS" >&2; exit 2; }

echo "restart"
mkdir -p "$out/set"
unzip -q -o "$ST_ROMS" -d "$out/set"
$cc -std=c11 -O2 -g -Wall -Wextra -Wno-unused-parameter -I"$top/src" "$here/st/restart.c" \
    "$top/src/st.c" "$top/src/stz80.c" "$top/src/st48usb.c" "$top/src/st48sp.c" -lm -o "$out/restart"
"$out/restart" "$out/set" fresh "$out/fresh.txt" | sed 's/^/  /'
"$out/restart" "$out/set" again "$out/again.txt" | sed 's/^/  /'
if cmp -s "$out/fresh.txt" "$out/again.txt"; then echo "  restarted with 2 torpedoes, medium: the board as at power on with them, 3600 frames"
else echo "  FAIL: the restarted board differs from one powered on: $(cmp "$out/fresh.txt" "$out/again.txt")"; status=1; fi

# the plugin's src/ on the model, as test/run.sh builds it
sh "$here/host/build.sh" "$top/src" "$out/run" > "$out/build.log" 2>&1 || { echo "FAIL: the model's build:"; tail "$out/build.log"; exit 1; }
have_mame=0
if [ -n "$MAME_ROMPATH" ] && command -v mame >/dev/null 2>&1 && command -v sjasmplus >/dev/null 2>&1; then have_mame=1; fi

card() {        # card NAME [dip]: startrek.zip in /ARCADE, and the menu's startrek.dip with "dip"
    rm -rf "$out/tree-$1"
    mkdir -p "$out/tree-$1/ARCADE" "$out/tree-$1/PLUGINS"
    cp "$ST_ROMS" "$out/tree-$1/ARCADE/startrek.zip"
    [ "$2" != dip ] || head -c 16 /dev/zero > "$out/tree-$1/ARCADE/startrek.dip"
    hdiutil create -quiet -srcfolder "$out/tree-$1" -volname PARROTCART -fs "MS-DOS FAT32" -layout MBRSPUD -size 64m \
        -format UDTO -o "$out/$1"
}
dip_of() {      # dip_of CARD: startrek.dip's bytes in hex ("none": no file)
    mkdir -p "$out/mnt"
    hdiutil attach -quiet -readonly -nobrowse -mountpoint "$out/mnt" "$1"
    if [ -f "$out/mnt/ARCADE/startrek.dip" ]; then od -An -tx1 "$out/mnt/ARCADE/startrek.dip" | tr -d ' \n'; else echo none; fi
    hdiutil detach -quiet "$out/mnt"
}
# The DAC's lists run back to back, 60,036 T each by the kit's costs, and
# the model fails each as longer than a frame (test/run.sh's st_run): those
# lines alone are allowed.
long='^FAIL at [0-9]+ ms: a list takes 60[01][0-9][0-9] T: a frame is 59736$'
model() {       # model NAME CARD SCRIPT
    o=$out/$1
    mkdir -p "$o"
    echo "$1"
    PC_OUT=$o PC_CARD=$2 PC_NEED0=/ARCADE/startrek.zip PC_END=16000 PC_SCRIPT=$3 "$out/run" >"$o/run.log" 2>&1 || true
    if grep -Ev "$long" "$o/run.log" | grep -Eq '^FAIL|^  FAIL|runtime error'; then
        echo "  FAIL:"; grep -Ev "$long" "$o/run.log" | grep -E '^FAIL|^  FAIL|runtime error' | head -5 | sed 's/^/    /'; status=1
    fi
    echo "  $(grep -Ec "$long" "$o/run.log") lists of 60,1xx T: the DAC's, back to back (allowed)"
    grep -q 'note "ST [0-9]*/s' "$o/log.txt" || { echo "  FAIL: no game note"; status=1; }
    if [ $have_mame = 1 ]; then
        if "$top/tools/mame-replay.sh" "$o/lists.bin" "$o" 120 >"$o/mame.log" 2>&1 &&
           python3 -I "$top/tools/png256.py" same "$o/screen.png" "$o/mame-256x192.png" >>"$o/mame.log" 2>&1; then
            echo "  MAME: the real kernel shows the same picture ($(grep -o '[0-9]* of [0-9]* lists run' "$o/mame.log"))"
        else echo "  FAIL in MAME:"; tail -3 "$o/mame.log" | sed 's/^/    /'; status=1; fi
    fi
}
# 3: the page; down: TORPEDOES; left, left: 4 to 2; 3: back, the game
# again; a coin and a start once it's past its start-up
page="1500:key=3 1600:key= 2000:snap=page 2100:joy=down 2200:joy= 2300:joy=left 2400:joy= 2500:joy=left 2600:joy=
      2900:snap=changed 3000:key=3 3100:key= 6000:key=* 6150:key= 7000:key=1 7150:key= 15000:snap=game"
page=$(echo $page)      # one line: the model's script reads up to a space, not a line's end
plain="6000:key=* 6150:key= 7000:key=1 7150:key= 15000:snap=game"
torps2=44495053010285330000000000000096

card menu dip
model dips-menu "$out/menu.cdr" "$page"
d=$(dip_of "$out/menu.cdr")
if [ "$d" = $torps2 ]; then echo "  startrek.dip: $d (2 torpedoes)"; else echo "  FAIL: startrek.dip is $d"; status=1; fi
model dips-kept "$out/menu.cdr" "$plain"
card old
model dips-old "$out/old.cdr" "$page"
d=$(dip_of "$out/old.cdr")
if [ "$d" = none ]; then echo "  no startrek.dip made"; else echo "  FAIL: startrek.dip is $d"; status=1; fi
card none
model dips-none "$out/none.cdr" "$plain"
d=$(dip_of "$out/none.cdr")
if [ "$d" = none ]; then echo "  no startrek.dip made"; else echo "  FAIL: startrek.dip is $d"; status=1; fi
python3 -I - "$out" "$top/tools" <<'PYEND' || status=1
import sys
sys.path.insert(0, sys.argv[2])
import png256
bad = 0
# the torpedoes: the red boxes on line 62, right of the icon (x 12 on)
for name, want in (("dips-menu", 2), ("dips-kept", 2), ("dips-old", 2), ("dips-none", 4)):
    _, _, rows = png256.read(sys.argv[1] + "/" + name + "/game.png")
    lit = [rows[62][x][0] > 150 and rows[62][x][1] < 120 for x in range(12, 80)]
    n = sum(1 for i in range(len(lit)) if lit[i] and (i == 0 or not lit[i - 1]))
    print("  %s: %d photon torpedoes" % (name, n) if n == want else "  FAIL: %s shows %d torpedoes, not %d" % (name, n, want))
    bad += n != want
# the page's line 19 (lines 152-159), "NOT SAVED: GET FIRMWARE 1.14", on a
# card without the menu's file only
for name, want in (("dips-menu", False), ("dips-old", True)):
    _, _, rows = png256.read(sys.argv[1] + "/" + name + "/changed.png")
    lit = any(p != (0, 0, 0) for y in range(152, 160) for p in rows[y])
    print("  %s: the page %s" % (name, "says the change isn't kept" if lit else "says nothing of keeping it")
          if lit == want else "  FAIL: %s's page %s the not-saved line" % (name, "has" if lit else "lacks"))
    bad += lit != want
sys.exit(1 if bad else 0)
PYEND
[ $status = 0 ] && echo "dips: all passed" || echo "dips: FAILED"
exit $status
