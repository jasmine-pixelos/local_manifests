#!/usr/bin/env bash
# Shrink vendor_a/vendor_b on the Xiaomi Mi A2 (jasmine_sprout) from 2 GiB to 4 MiB each
# and give the freed ~4 GiB to userdata. See README.md next to this script first.
#
# Run from bash on a PC (Linux, macOS, or Git Bash on Windows), with the phone booted into this ROM's recovery, adb enabled in the
# recovery menu (root shell). ERASES ALL DATA ON THE PHONE (userdata moves).
#
#   ./jasmine-repartition.sh                  dry run: checks and prints, changes nothing
#   ./jasmine-repartition.sh --apply          really repartition (asks to type a confirmation)
#   ./jasmine-repartition.sh --restore FILE   put back a GPT saved by this script
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
SGDISK_LOCAL="$HERE/bin/sgdisk"      # arm64 build of AOSP external/gptfdisk
SGDISK=/tmp/sgdisk
DISK=/dev/block/mmcblk0
SECTORS_4M=8192                      # 4 MiB in 512-byte sectors
SECTORS_2G=4194304                   # 2 GiB in 512-byte sectors
MODE=dry
case "${1:-}" in
  "") ;;
  --apply) MODE=apply ;;
  --restore) MODE=restore; RESTORE_FILE=${2:?"--restore needs the .sgdisk backup file"} ;;
  *) echo "usage: $0 [--apply | --restore FILE]"; exit 2 ;;
esac

die() { echo "ABORT: $*" >&2; exit 1; }
sh_() { adb shell "$@" | tr -d '\r'; }
run() { echo "+ adb shell $*"; [ "$MODE" = dry ] || sh_ "$@"; }

# 1. The right phone, in recovery, with a root shell
command -v adb >/dev/null || die "adb not found"
[ "$(adb get-state 2>/dev/null)" = recovery ] || die "phone not in recovery over adb (boot this ROM's recovery, enable adb in its menu)"
[ "$(sh_ id -u)" = 0 ] || die "recovery shell is not root"
dev=$(sh_ getprop ro.product.device)
case "$dev" in jasmine_sprout|jasmine) ;; *) die "this is '$dev', not a Mi A2 (jasmine_sprout)";; esac
[ -f "$SGDISK_LOCAL" ] || die "missing $SGDISK_LOCAL"
adb push -q "$SGDISK_LOCAL" "$SGDISK" >/dev/null && sh_ chmod 755 "$SGDISK"
sh_ "$SGDISK" --verify "$DISK" | grep -q "No problems found" || die "sgdisk --verify reports problems with the current GPT; not touching it"

# 2. Back up the current GPT to the PC before anything else
serial=$(adb get-serialno)
BK="$PWD/gpt-backup-$serial-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK"
sh_ "$SGDISK" --backup=/tmp/gpt.sgdisk "$DISK" >/dev/null
adb pull -q /tmp/gpt.sgdisk "$BK/gpt.sgdisk" >/dev/null
sh_ "$SGDISK" --print "$DISK" > "$BK/sgdisk-print.txt"
echo "GPT backed up to $BK"

if [ "$MODE" = restore ]; then
  [ -f "$RESTORE_FILE" ] || die "no such file: $RESTORE_FILE"
  echo "About to load $RESTORE_FILE onto $DISK (wipes data again). Type RESTORE to go on:"
  read -r a; [ "$a" = RESTORE ] || die "not confirmed"
  adb push -q "$RESTORE_FILE" /tmp/restore.sgdisk >/dev/null
  sh_ "$SGDISK" --load-backup=/tmp/restore.sgdisk "$DISK"
  sh_ "$SGDISK" --verify "$DISK"
  echo "Restored. Now flash a ROM made for that layout (see README)."
  exit 0
fi

# 3. Read p67/p68/p69 and refuse anything but the expected stock layout
info() { sh_ "$SGDISK" --info="$1" "$DISK"; }
field() { sed -n "s/^$2: *\([^ ]*\).*/\1/p" <<<"$1"; }
name() { sed -n "s/^Partition name: '\(.*\)'/\1/p" <<<"$1"; }
I67=$(info 67); I68=$(info 68); I69=$(info 69)
[ "$(name "$I67")" = vendor_a ] && [ "$(name "$I68")" = vendor_b ] && [ "$(name "$I69")" = userdata ] \
  || die "partitions 67/68/69 are not vendor_a/vendor_b/userdata"
s67=$(field "$I67" "First sector"); e67=$(field "$I67" "Last sector")
s68=$(field "$I68" "First sector"); e68=$(field "$I68" "Last sector")
s69=$(field "$I69" "First sector"); e69=$(field "$I69" "Last sector")
if [ $((e67 - s67 + 1)) = $SECTORS_4M ] && [ $((e68 - s68 + 1)) = $SECTORS_4M ]; then
  echo "Already repartitioned (vendor_a/vendor_b are 4 MiB). Nothing to do."; exit 0
fi
[ $((e67 - s67 + 1)) = $SECTORS_2G ] && [ $((e68 - s68 + 1)) = $SECTORS_2G ] || die "vendor_a/vendor_b are not the stock 2 GiB"
[ $((e67 + 1)) = "$s68" ] && [ $((e68 + 1)) = "$s69" ] || die "vendor_a, vendor_b, userdata are not back to back"

n67=$s67; m67=$((s67 + SECTORS_4M - 1))
n68=$((m67 + 1)); m68=$((n68 + SECTORS_4M - 1))
n69=$((m68 + 1))
[ $(( n69 % 8192 )) = 0 ] || die "new userdata start $n69 is not 4 MiB aligned"
t67=$(field "$I67" "Partition GUID code"); u67=$(field "$I67" "Partition unique GUID"); a67=$(field "$I67" "Attribute flags")
t68=$(field "$I68" "Partition GUID code"); u68=$(field "$I68" "Partition unique GUID"); a68=$(field "$I68" "Attribute flags")
t69=$(field "$I69" "Partition GUID code"); u69=$(field "$I69" "Partition unique GUID"); a69=$(field "$I69" "Attribute flags")

echo
echo "Current:  vendor_a $s67-$e67  vendor_b $s68-$e68  userdata $s69-$e69"
echo "New:      vendor_a $n67-$m67  vendor_b $n68-$m68  userdata $n69-$e69"
echo "userdata grows by $(( (s69 - n69) * 512 / 1048576 )) MiB. Numbers, names, GUIDs and slot flags are kept."
echo

if [ "$MODE" = apply ]; then
  echo "THIS ERASES ALL DATA ON THE PHONE. Backup of the old table: $BK/gpt.sgdisk"
  echo "Type REPARTITION to go on:"
  read -r a; [ "$a" = REPARTITION ] || die "not confirmed"
fi

# 4. Rewrite the three entries (one sgdisk call) and verify
run "$SGDISK" --delete=67 --delete=68 --delete=69 \
  --new=67:$n67:$m67 --typecode=67:$t67 --partition-guid=67:$u67 --change-name=67:vendor_a --attributes=67:=:$a67 \
  --new=68:$n68:$m68 --typecode=68:$t68 --partition-guid=68:$u68 --change-name=68:vendor_b --attributes=68:=:$a68 \
  --new=69:$n69:$e69 --typecode=69:$t69 --partition-guid=69:$u69 --change-name=69:userdata --attributes=69:=:$a69 \
  "$DISK"
run "$SGDISK" --verify "$DISK"

if [ "$MODE" = dry ]; then
  echo; echo "Dry run: nothing was changed. Run with --apply to do it."; exit 0
fi
sh_ "$SGDISK" --print "$DISK" > "$BK/sgdisk-print-after.txt"
echo
echo "Done. Next (see README): adb reboot bootloader; fastboot flash boot boot.img;"
echo "fastboot wipe-super super_empty.img; boot recovery; Format data; adb sideload the ROM zip."
