# Energia y memoria del A20s (sin swap, 3 GB reales)

# lmkd por presion (PSI). Sin zram el kill tiene que ser preciso: no hay colchon.
PRODUCT_PROPERTY_OVERRIDES += \
    ro.lmk.use_minfree_levels=false \
    ro.lmk.psi_partial_stall_ms=70 \
    ro.lmk.psi_complete_stall_ms=700 \
    ro.lmk.thrashing_limit=100 \
    ro.lmk.thrashing_limit_decay=10 \
    ro.lmk.critical_upgrade=true \
    ro.lmk.upgrade_pressure=40 \
    ro.lmk.downgrade_pressure=60 \
    ro.lmk.kill_heaviest_task=true \
    ro.lmk.kill_timeout_ms=100 \
    ro.lmk.debug=false

# Freezer: congela apps en cache en vez de matarlas y recargarlas
PRODUCT_PROPERTY_OVERRIDES += \
    persist.sys.purgeable_assets=1 \
    ro.config.max_starting_bg=24

# Sin iorapd: en un equipo de 3 GB el coste no compensa
PRODUCT_PROPERTY_OVERRIDES += \
    ro.iorapd.enable=false
