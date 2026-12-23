#
# BoardConfig.mk
#
# TWRP 3.7.0_9 device configuration for the Teclast A88 mini quad-core
# (board "fiber-a31st512m-t78-a88s", SoC Allwinner A31s / sun6i,
#  stock kernel 3.3.0, Android 4.4.2 base, runs the ported Android 6.0.1 ROM).
#
# All hardware constants below were taken from the tablet's own stock
# recovery/boot images (and confirmed against the running stock system):
#   * kernel cmdline : console=ttyS0,115200 rw init=/init loglevel=4 ion_reserve=256M
#   * framebuffer    : fb0 768x1024, 32 bpp
#   * modules        : nand.ko touch.ko keyboard.ko disp.ko lcd.ko hdmi.ko
#   * partitions     : nanda..nandj (see recovery/root/etc/twrp.fstab)
#

LOCAL_PATH := device/softwinner/a88

USE_CAMERA_STUB := false

# ---------------------------------------------------------------------------
# Architecture
# ---------------------------------------------------------------------------
TARGET_ARCH := arm
TARGET_NO_BOOTLOADER := true
TARGET_BOARD_PLATFORM := fiber
TARGET_CPU_ABI := armeabi-v7a
TARGET_CPU_ABI2 := armeabi
TARGET_CPU_SMP := true
TARGET_CPU_VARIANT := cortex-a7
TARGET_ARCH_VARIANT := armv7-a-neon
TARGET_BOOTLOADER_BOARD_NAME := fiber

# The twrp-6.0 minimal manifest expects this to be tolerated.
ALLOW_MISSING_DEPENDENCIES := true

TARGET_GLOBAL_CFLAGS += -mtune=cortex-a7 -mfpu=neon -mfloat-abi=softfp
TARGET_GLOBAL_CPPFLAGS += -mtune=cortex-a7 -mfpu=neon -mfloat-abi=softfp

# ---------------------------------------------------------------------------
# Kernel - stock Allwinner A31s zImage from the A88 mini recovery partition
# (boot.img and recovery.img of the stock ROM carry the same kernel).
# ---------------------------------------------------------------------------
BOARD_KERNEL_BASE := 0x40000000
BOARD_KERNEL_PAGESIZE := 2048
# Exactly the cmdline stored in the stock A88 recovery.img header. u-boot's
# boota appends vmalloc/boot_type/partitions=... at boot time.
BOARD_KERNEL_CMDLINE := console=ttyS0,115200 rw init=/init loglevel=4 ion_reserve=256M androidboot.hardware=sun8i
BOARD_MKBOOTIMG_ARGS := --kernel_offset 0x00008000 --ramdisk_offset 0x01000000 --tags_offset 0x00000100
TARGET_PREBUILT_KERNEL := $(LOCAL_PATH)/kernel

# ---------------------------------------------------------------------------
# Partitions (sizes in bytes, from the stock A88 partition table, 分区.txt)
#   nanda  bootloader 16M   nandb env 16M   nandc boot 16M   nandd system 1G
#   nande  data 1G          nandf misc 16M  nandg recovery 32M
#   nandh  cache 512M       nandi databk 128M  nandj UDISK (~4G)
# ---------------------------------------------------------------------------
BOARD_FLASH_BLOCK_SIZE := 4096
BOARD_BOOTIMAGE_PARTITION_SIZE := 16777216
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 33554432
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 1073741824
BOARD_USERDATAIMAGE_PARTITION_SIZE := 1073741824
BOARD_CACHEIMAGE_PARTITION_SIZE := 536870912
BOARD_HAS_LARGE_FILESYSTEM := true
TARGET_USERIMAGES_USE_EXT4 := true

# ---------------------------------------------------------------------------
# Recovery / TWRP
# ---------------------------------------------------------------------------
TARGET_RECOVERY_FSTAB := $(LOCAL_PATH)/recovery/root/etc/twrp.fstab

# The panel's framebuffer is 768x1024 portrait (the same 9:16 shape the old
# TWRP 2.6 540x960 theme used). portrait_hdpi (720x1280) scales cleanly to
# 768x1024 and keeps the UI crisp.
TW_THEME := portrait_hdpi
TW_DEVICE_VERSION := A88

TW_NO_REBOOT_BOOTLOADER := true
TW_EXCLUDE_TWRPAPP := true
# Keep the compressed ramdisk small (bash + nano/libssh/libssl/libncurses
# cost ~0.5 MB); the old Allwinner bootloader is very picky about it.
TW_EXCLUDE_BASH := true
TW_EXCLUDE_NANO := true
# Include the extra TWRP languages (zh_CN, zh_TW, ja) together with the
# CJK fallback fonts they need, and boot in Simplified Chinese by default.
TW_EXTRA_LANGUAGES := true
TW_DEFAULT_LANGUAGE := zh_CN
# The stock DroidSansFallback.ttf is 3.7 MB (1.8 MB compressed); the old
# Allwinner bootloader chokes when the ramdisk grows past ~8 MB. Use a
# GB2312 subset (6763 hanzi + ASCII + UI punctuation, ~1.1 MB raw) that
# TW_ADDITIONAL_RES copies over the stock font.
TW_ADDITIONAL_RES := $(LOCAL_PATH)/twres/fonts
# Sunxi disp brightness node used by the stock ROM (0..255).
TW_BRIGHTNESS_PATH := /sys/devices/virtual/disp/disp/attr/lcd_bl
TW_MAX_BRIGHTNESS := 255
TW_NO_SCREEN_BLANK := true

# Internal storage is the separate UDISK partition (nandj), not /data/media.
# It is declared directly in twrp.fstab, so RECOVERY_SDCARD_ON_DATA is NOT set.
BOARD_TOUCH_RECOVERY := true

# libtwrpdigest/libssl/libssh link against the platform libcrypto.so. On SDK 23
# TWRP only relinks libssl into the ramdisk and leaves libcrypto in system/lib,
# so /sbin/recovery dies at startup with
#   CANNOT LINK EXECUTABLE: library "libcrypto.so" not found
# Pull it into /sbin via the official TWRP relink hook.
TW_RECOVERY_ADDITIONAL_RELINK_FILES += $(TARGET_OUT_SHARED_LIBRARIES)/libcrypto.so
BOARD_HAS_NO_SELECT_BUTTON := true
BOARD_SUPPRESS_SECURE_ERASE := true
BOARD_SUPPRESS_EMMC_WIPE := true

# ---------------------------------------------------------------------------
# SELinux - init needs sys_module to insmod the display/touch/nand modules.
# ---------------------------------------------------------------------------
BOARD_SEPOLICY_DIRS += $(LOCAL_PATH)/sepolicy
