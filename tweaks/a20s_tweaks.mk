# Ajustes propios para el A20s (se incluyen al final del producto GSI)

# --- Rendimiento / ligereza ---
PRODUCT_PROPERTY_OVERRIDES += \
    ro.setupwizard.mode=DISABLED \
    ro.iorapd.enable=false \
    ro.control_privapp_permissions=log \
    dalvik.vm.heapstartsize=16m \
    dalvik.vm.heapgrowthlimit=192m \
    dalvik.vm.heapsize=512m \
    dalvik.vm.heaptargetutilization=0.75 \
    dalvik.vm.heapminfree=8m \
    dalvik.vm.heapmaxfree=32m \
    ro.config.max_starting_bg=24 \
    persist.sys.zram_enabled=0 \
    ro.config.low_ram=false \
    persist.sys.purgeable_assets=1

# --- Sin servicios ni apps de Samsung/Google (nada que apagar) ---

# --- Paquetes que SI queremos (ver tools/apply-tweaks.sh) ---
# Dialer, Messaging, Contacts, Camera2, Settings, Launcher3QuickStep, SystemUI
# llegan por el producto; galeria y navegador se anaden aparte.

# Energia: lmkd, freezer, bateria
$(call inherit-product, $(dir $(lastword $(MAKEFILE_LIST)))a20s_power.mk)
