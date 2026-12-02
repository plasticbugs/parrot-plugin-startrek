#!/bin/sh
# mamerun.sh OUTDIR SCRIPT FRAMES [SNAPEVERY] -- MAME's startrek, headless,
# with stdump.lua: OUTDIR/mame.dump (and snapshots in OUTDIR/snap). ST_WAV
# set: MAME's sound to that file too (-wavwrite, 48 kHz). ST_ROMS is the
# set's zip. ST_DSW="95 33": the DIP switches D3D2 and D1D0 (hex, as MAME's
# ports read them; its defaults 8d 33), through a cfg file, as if set in
# MAME's menu.
#
# MAME runs headless, always: no window, no sound, as fast as it goes, and
# a time limit so it can't hang.
set -e
here=$(cd "$(dirname "$0")" && pwd)
out=$1; script=$2; frames=$3; snapevery=${4:-0}
roms=${ST_ROMS:?ST_ROMS is the startrek.zip to use}
mkdir -p "$out"
rp=$(mktemp -d "${TMPDIR:-/tmp}/strp.XXXXXX")
cp "$roms" "$rp/startrek.zip"
mkdir "$rp/cfg" "$rp/nvram"
if [ -n "${ST_DSW:-}" ]; then
    # shellcheck disable=SC2086
    set -- $ST_DSW
    d32=$((0x$1)) d10=$((0x$2))
    # each switch as MAME's cfg keeps a change made in its menu: mask, MAME's default, the value
    {
        echo '<?xml version="1.0"?>'
        echo '<mameconfig version="10"><system name="startrek"><input>'
        for f in "D3D2 1 1" "D3D2 2 0" "D3D2 12 12" "D3D2 48 0" "D3D2 192 128" "D1D0 15 3" "D1D0 240 48"; do
            # shellcheck disable=SC2086
            set -- $f
            v=$d32; [ "$1" = D1D0 ] && v=$d10
            echo "<port tag=\":$1\" type=\"DIPSWITCH\" mask=\"$2\" defvalue=\"$3\" value=\"$((v & $2))\" />"
        done
        echo '</input></system></mameconfig>'
    } > "$rp/cfg/startrek.cfg"
fi
secs=$(( frames / 40 + 30 ))
ST_SCRIPT="$script" ST_DUMP="$out/mame.dump" ST_FRAMES="$frames" ST_SNAPEVERY="$snapevery" \
SDL_VIDEODRIVER=dummy mame startrek -rompath "$rp" \
    -video none -videodriver dummy -window -nomaximize -sound none \
    -nothrottle -frameskip 0 -skip_gameinfo -seconds_to_run "$secs" \
    -cfg_directory "$rp/cfg" -nvram_directory "$rp/nvram" -snapshot_directory "$out/snap" \
    -autoboot_delay 0 -autoboot_script "$here/stdump.lua" ${ST_WAV:+-wavwrite "$ST_WAV"} >"$out/mame.log" 2>&1 || true
rm -rf "${rp:?}"
