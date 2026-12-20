# Repartition script for the Mi A2 (jasmine_sprout)

**These PixelOS builds may need this once, before the first install. It erases all data on the phone.**

> **Disclaimer.** This script and the builds come with no warranty of any kind. You use them at
> your own risk. The authors are not responsible for bricked devices, lost data, or anything else that
> happens to your phone. Back up first and read every step before running anything.
>
> If something goes wrong, it's a skill issue.

## Why it exists

The Mi A2 ships with two `vendor` partitions of 2 GiB each (`vendor_a`, `vendor_b`).
The ROM uses *retrofit dynamic partitions*: system, vendor, product and friends all live inside
"super", which is made of the `system_a`/`system_b` partitions (3 GiB each). The old 2 GiB vendor
partitions are then left unused, 4 GiB of the phone's storage doing nothing.

This script shrinks `vendor_a` and `vendor_b` to 4 MiB each (the build still needs a small vendor
device to exist) and gives the freed ~4 GiB to `userdata`. On the 32 GB model, user storage grows
from about 17.7 GiB to 21.7 GiB.

The builds are made for that layout: super = `system_<slot>` (3 GiB) + `vendor_<slot>` (4 MiB).
A phone still on the stock layout may need this script before installing them (installing on the stock layout is untested).

## What it changes

Only partitions 67, 68 and 69 (`vendor_a`, `vendor_b`, `userdata`), at the end of the disk. Their
numbers, names, type GUIDs, unique GUIDs and slot flags are kept. Everything before them (bootloader,
modem, persist, system_a/b, ...) is untouched, so fastboot and recovery stay reachable.

| | before | after |
|---|---|---|
| vendor_a | 2 GiB | 4 MiB |
| vendor_b | 2 GiB | 4 MiB |
| userdata | rest | rest + ~4 GiB |

The script refuses to touch anything that isn't exactly the stock layout (2 GiB vendors directly
followed by userdata), and does nothing on a phone that is already repartitioned.

## How to use

You need: a PC with `adb` and `fastboot` ([Android platform-tools](https://developer.android.com/tools/releases/platform-tools)), a bash shell to run the script
(Linux and macOS have one; on Windows use Git Bash; only tested on Linux so far), an unlocked bootloader, and the files of one release
(`boot.img`, `super_empty.img`, the ROM zip). **Back up everything first. All data is erased.**

1. Boot the recovery from the release: `fastboot flash boot boot.img`, then boot to recovery (Volume Up + Power).
2. In the recovery menu, enable adb (it then gives a root shell).
3. Dry run, changes nothing, shows the old and new layout:
   ```
   ./jasmine-repartition.sh
   ```
   It saves a backup of your current partition table in `gpt-backup-<serial>-<time>/` in the
   current folder. **Keep that folder.**
4. Do it:
   ```
   ./jasmine-repartition.sh --apply
   ```
   Type `REPARTITION` when asked.
5. Then the usual first install:
   ```
   adb reboot bootloader
   fastboot flash boot boot.img
   fastboot wipe-super super_empty.img
   ```
   Boot to recovery, **Format data**, then `adb sideload` the ROM zip.

## Risks

- All data on the phone is erased.
- ROMs made for the stock layout won't install on the new layout until you roll back.
- A full Xiaomi stock fastboot ROM (the one that flashes `gpt_both0.bin`) puts the stock layout back
  by itself, also wiping data.
- Done once on a test phone on 2026-12-15 with the same commands. The script wraps those steps,
  but has not itself been run on other phones yet. The 64 GB model should work (the script reads the
  sizes from your phone and refuses anything unexpected), but is untested.

## Roll back

From recovery with adb enabled:
```
./jasmine-repartition.sh --restore gpt-backup-<serial>-<time>/gpt.sgdisk
```
Then install a ROM made for the stock layout (Format data first), or flash a full Xiaomi stock
fastboot ROM, which rewrites the partition table on its own.

`bin/sgdisk` is the arm64 build of AOSP's gptfdisk (GPL-2.0), see `bin/NOTICE`.
