# Producto A20s: sistema AOSP 11 minimo sobre el vendor stock de Samsung.
# Los blobs NO se copian: viven en /vendor y no se tocan.

$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/aosp_base_telephony.mk)

PRODUCT_NAME := a20s
PRODUCT_DEVICE := a20s
PRODUCT_BRAND := samsung
PRODUCT_MODEL := SM-A207M
PRODUCT_MANUFACTURER := samsung

PRODUCT_CHARACTERISTICS := nosdcard

# Particiones fisicas, sin A/B y sin dinamicas
PRODUCT_USE_DYNAMIC_PARTITIONS := false
AB_OTA_UPDATER := false

# Animacion de arranque propia (tools/bootanimation.py la genera)
PRODUCT_COPY_FILES += \
    device/samsung/a20s/prebuilt/bootanimation.zip:$(TARGET_COPY_OUT_SYSTEM)/media/bootanimation.zip

# Overlay propio: los defaults del sistema salen de fabrica con los valores
# de este telefono, no con los genericos de AOSP.
DEVICE_PACKAGE_OVERLAYS += device/samsung/a20s/overlay

# Apps minimas (el resto no se compila)
PRODUCT_PACKAGES += \
    Camera2 \
    Contacts \
    Dialer \
    Messaging \
    Gallery2 \
    webview \
    Launcher3QuickStep \
    Settings \
    SystemUI

# Interfaces del vendor que el framework necesita. Las que empiezan con
# android.hardware.* las trae AOSP; las vendor.samsung.* hay que construirlas
# (ver docs/INGENIERIA_INVERSA.md).
PRODUCT_PACKAGES += \
    android.hardware.audio@6.0 \
    android.hardware.camera.provider@2.4 \
    android.hardware.gnss@2.1 \
    android.hardware.wifi@1.0 \
    android.hardware.biometrics.fingerprint@2.1

# Configuracion del vendor (generada por tools/port-vendor.sh)
-include $(DEVICE_PATH)/vendor-config.mk

# Props: nada de zram, sin iorapd, heaps ajustados
PRODUCT_PROPERTY_OVERRIDES += \
    ro.setupwizard.mode=DISABLED \
    ro.iorapd.enable=false \
    persist.sys.zram_enabled=0 \
    ro.config.low_ram=false \
    dalvik.vm.heapstartsize=16m \
    dalvik.vm.heapgrowthlimit=192m \
    dalvik.vm.heapsize=512m
