#
# Shared product configuration for the Teclast A88 mini TWRP build.
#

LOCAL_PATH := device/softwinner/a88

# Inherit from the common AOSP product configuration.
$(call inherit-product, $(SRC_TARGET_DIR)/product/aosp_base_telephony.mk)

# Inherit some common Omni/TWRP stuff.
# (vendor/omni/config/common.mk already sets persist.sys.usb.config=adb)
$(call inherit-product, vendor/omni/config/common.mk)

# ro.hardware must be sun8i so that init imports init.recovery.sun8i.rc
# (the modules that bring up display/touch/nand live there).
PRODUCT_DEFAULT_PROPERTY_OVERRIDES += \
    ro.hardware=sun8i \
    ro.adb.secure=0
