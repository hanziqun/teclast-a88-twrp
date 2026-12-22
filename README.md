# TWRP 3.7.0_9 for the Teclast A88 mini quad-core (a88)

Complete TWRP device tree and build tooling that produces a TWRP 3.7.0_9
recovery image for the Teclast A88 mini quad-core tablet
(fiber-a31st512m-t78-a88s, Allwinner A31s / sun6i, stock kernel 3.3.0).

It replaces the old working TWRP 2.6.0.0 port and is built from the official
TWRP minimal manifest branch twrp-6.0 (AOSP 6.0.1_r74 platform plus TeamWin
android-9.0 recovery source, i.e. TWRP 3.7.0_9), the right base for flashing
and backing up Android 6.0.1 firmware on this tablet.

## Device facts used by this port

| Item | Value |
| --- | --- |
| Model | Teclast A88 mini quad-core (M1C5) |
| Board / device | fiber-a31st512m-t78-a88s, platform fiber (sun6i / A31s) |
| CPU | 4x Cortex-A7 (armeabi-v7a + NEON), 512 MB RAM |
| Kernel | stock 3.3.0 SMP PREEMPT (td@Teclast, 2014-05-27), zImage |
| Kernel cmdline | console=ttyS0,115200 rw init=/init loglevel=4 ion_reserve=256M |
| Display | fb0 768x1024, 32 bpp; brightness /sys/devices/virtual/disp/disp/attr/lcd_bl (0..255) |
| Touch | Goodix GT9xx (touch.ko), loaded from the recovery ramdisk |
| Other modules | nand.ko disp.ko lcd.ko hdmi.ko keyboard.ko (stock, vermagic 3.3.0) |
| Partitions | nanda bootloader 16M, nandb env 16M, nandc boot 16M, nandd system 1G, nande data 1G, nandf misc 16M, nandg recovery 32M, nandh cache 512M, nandi databk 128M, nandj UDISK/internal storage ~4G (vfat) |
| Recovery partition | /dev/block/nandg (32 MiB) |

## Layout

    device/softwinner/a88/        TWRP device tree
      BoardConfig.mk              kernel base/offsets, cmdline, partition sizes,
                                  TW_THEME=portrait_hdpi, brightness path
      a88.mk / omni_a88.mk        product config (lunch omni_a88-eng), ro.hardware=sun8i
      kernel                      stock A88 kernel (from recovery.img / boot.img)
      recovery/root/              init.recovery.sun8i.rc, ueventd.sun8i.rc,
                                  etc/twrp.fstab, 6 stock kernel modules
      sepolicy/module.te          register init sys_module for insmod
      BLOBS.sha256                sha256 of kernel + modules
    build_twrp.sh                 one-shot Linux build script
    docker/                       Ubuntu 20.04 build environment
    tools/verify_recovery.py      check a built recovery.img against the stock layout
    tools/bootimg.py              unpack/inspect Android boot images
    .github/workflows/            GitHub Actions build + release publish

## Building

### Option A - GitHub Actions

Push this repository; the Build TWRP 3.7 (Teclast A88 mini / a88) workflow
runs on push to main (or manually). It builds inside the Ubuntu 20.04
container from docker/, verifies the image layout, uploads the
twrp-a88-recovery artifact and publishes twrp-a88-recovery.img as a release
asset on tag twrp-3.7.0_9-a88.

### Option B - native Ubuntu 20.04 / 22.04

    sudo apt-get install openjdk-8-jdk git gnupg flex bison gperf build-essential \
      zip curl zlib1g-dev gcc-multilib g++-multilib libc6-dev-i386 \
      lib32ncurses-dev x11proto-core-dev libx11-dev lib32z1-dev ccache \
      libgl1-mesa-dev libxml2-utils xsltproc unzip python2 python3 bc libssl-dev
    curl https://storage.googleapis.com/git-repo-downloads/repo | sudo tee /usr/local/bin/repo
    sudo chmod a+x /usr/local/bin/repo

    BUILD_DIR=$HOME/twrp-build-a88 ./build_twrp.sh

Output: out/twrp-a88-recovery.img.

## Flashing

Only the recovery partition (nandg) is written. Back up the current working
recovery first:

    adb shell "dd if=/dev/block/nandg of=/sdcard/recovery-backup.img bs=1048576"

Then:

    adb push twrp-a88-recovery.img /sdcard/twrp-a88-recovery.img
    adb shell "dd if=/sdcard/twrp-a88-recovery.img of=/dev/block/nandg bs=1048576"
    adb shell "sync"
    adb reboot recovery

Or from the currently installed TWRP: Install -> Install Image ->
twrp-a88-recovery.img -> Recovery.

## Testing checklist

- TWRP UI on the 768x1024 panel; if red/blue are swapped, uncomment
  TARGET_RECOVERY_PIXEL_FORMAT := "BGRA_8888" in BoardConfig.mk and rebuild.
- Touch works (gt9xx via touch.ko).
- Mount system, data, cache, internal storage (nandj), MicroSD, USB OTG.
- Full backup and restore to internal storage or MicroSD; flash a zip.
- adb shell inside TWRP.
