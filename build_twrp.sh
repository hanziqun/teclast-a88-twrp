#!/usr/bin/env bash
#
# Build TWRP 3.7.0_9 for the Teclast A88 mini quad-core
# (fiber-a31st512m-t78-a88s, Allwinner A31s / sun6i, stock kernel 3.3.0).
#
# The build uses the official TWRP minimal manifest (twrp-6.0 branch =
# AOSP 6.0.1_r74 platform + TWRP android-9.0 recovery source = TWRP 3.7.0_9),
# which is the right base for this Android 6.0.1-compatible tablet.
#
# Usage:
#   ./build_twrp.sh
#   BUILD_DIR=/ssd/twrp JOBS=8 ./build_twrp.sh
#
# The finished image is copied to ./out/twrp-a88-recovery.img and verified
# against the stock A88 boot layout automatically.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${BUILD_DIR:-$ROOT/build/twrp-6.0}"
OUT_DIR="${OUT_DIR:-$ROOT/out}"
JOBS="${JOBS:-$(nproc)}"
MANIFEST_URL="https://github.com/minimal-manifest-twrp/platform_manifest_twrp_omni.git"
MANIFEST_BRANCH="twrp-6.0"
DEVICE_PATH="device/softwinner/a88"

log() { printf '\n==> %s\n' "$*"; }

for tool in repo git python3 curl; do
    command -v "$tool" >/dev/null 2>&1 || {
        echo "error: '$tool' is required but was not found in PATH" >&2
        echo "       (see docker/Dockerfile for a ready-made environment)" >&2
        exit 1
    }
done

if [ "$(uname -s)" != "Linux" ]; then
    echo "error: recovery builds require Linux x86_64 (the prebuilt toolchains are Linux binaries)." >&2
    exit 1
fi

mkdir -p "$BUILD_DIR" "$OUT_DIR"
cd "$BUILD_DIR"

if [ ! -d .repo ]; then
    log "Initialising TWRP minimal manifest ($MANIFEST_BRANCH)"
    repo init -u "$MANIFEST_URL" -b "$MANIFEST_BRANCH" --depth=1
fi

log "Syncing source tree (this downloads ~10-15 GB on first run)"
repo sync -c -j"$JOBS" --force-sync --no-clone-bundle --no-tags

log "Installing device tree into $DEVICE_PATH"
rm -rf "$DEVICE_PATH"
mkdir -p "$(dirname "$DEVICE_PATH")"
cp -a "$ROOT/device/softwinner/a88" "$DEVICE_PATH"

log "Trimming languages from the TWRP theme (keep en, zh_CN, zh_TW)"
# The stock ramdisk grows past what the old A88 bootloader/kernel can
# unpack once CJK fonts are added (v7: 10.35 MB ramdisk -> "Initramfs
# unpacking failed: uncompression error" -> black screen). Drop languages
# the user does not need, plus the Japanese-only NotoSansCJKjp font, and
# patch the TWRP gui Android.mk so they are removed from the ramdisk after
# the theme copy step.
TW_GUI_MK="bootable/recovery/gui/Android.mk"
if [ -f "$TW_GUI_MK" ]; then
    python3 - "$TW_GUI_MK" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
marker = "TW_A88_TRIM_LANGS"
if marker not in s:
    needle = "\tcp -fr $(TWRP_THEME_LOC)/* $(TARGET_RECOVERY_ROOT_OUT)$(TWRES_PATH)\n"
    assert needle in s, "theme copy rule not found in gui/Android.mk"
    extra = (
        "\trm -f $(TARGET_RECOVERY_ROOT_OUT)$(TWRES_PATH)/languages/es.xml \\\n"
        "\t      $(TARGET_RECOVERY_ROOT_OUT)$(TWRES_PATH)/languages/ru.xml \\\n"
        "\t      $(TARGET_RECOVERY_ROOT_OUT)$(TWRES_PATH)/languages/de.xml \\\n"
        "\t      $(TARGET_RECOVERY_ROOT_OUT)$(TWRES_PATH)/languages/fr.xml \\\n"
        "\t      $(TARGET_RECOVERY_ROOT_OUT)$(TWRES_PATH)/languages/it.xml \\\n"
        "\t      $(TARGET_RECOVERY_ROOT_OUT)$(TWRES_PATH)/languages/pt_BR.xml \\\n"
        "\t      $(TARGET_RECOVERY_ROOT_OUT)$(TWRES_PATH)/languages/pt_PT.xml \\\n"
        "\t      $(TARGET_RECOVERY_ROOT_OUT)$(TWRES_PATH)/languages/ja.xml \\\n"
        "\t      $(TARGET_RECOVERY_ROOT_OUT)$(TWRES_PATH)/fonts/NotoSansCJKjp-Regular.ttf # " + marker + "\n"
    )
    s = s.replace(needle, needle + extra, 1)
    open(p, "w", encoding="utf-8", newline="\n").write(s)
    print("patched", p)
else:
    print("already patched", p)
PYEOF
fi

log "Building recovery image (-j$JOBS)"
# envsetup.sh/lunch predate `set -u` discipline: run them without it.
set +eu
# shellcheck disable=SC1091
source build/envsetup.sh
lunch "omni_a88-eng"
set -eu
if [ "${TARGET_PRODUCT:-}" != "omni_a88" ]; then
    echo "error: lunch omni_a88-eng failed (TARGET_PRODUCT='${TARGET_PRODUCT:-}')" >&2
    exit 1
fi
make -j"$JOBS" recoveryimage

BUILT_IMG="out/target/product/a88/recovery.img"
FINAL_IMG="$OUT_DIR/twrp-a88-recovery.img"

if [ ! -f "$BUILT_IMG" ]; then
    echo "error: build finished but $BUILT_IMG was not produced" >&2
    exit 1
fi

cp -f "$BUILT_IMG" "$FINAL_IMG"
log "Verifying $FINAL_IMG"
python3 "$ROOT/tools/verify_recovery.py" "$FINAL_IMG"

log "Done: $FINAL_IMG"
