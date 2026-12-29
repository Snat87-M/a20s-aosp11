# A20s (SM-A207M) - A-only, system-as-root, sin particiones dinamicas
# Valores medidos del firmware A207MUBS4CWF1 con tools/analyze-fw.py

DEVICE_PATH := device/samsung/a20s

TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_VARIANT := cortex-a53
TARGET_CPU_VARIANT_RUNTIME := cortex-a53

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := cortex-a53
TARGET_2ND_CPU_VARIANT_RUNTIME := cortex-a53

TARGET_BOARD_PLATFORM := msm8953
TARGET_BOOTLOADER_BOARD_NAME := SDM450
TARGET_NO_BOOTLOADER := true
TARGET_NO_RADIOIMAGE := true
TARGET_USES_64_BIT_BINDER := true

# Particiones reales (bytes exactos del firmware)
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 4026531840
BOARD_VENDORIMAGE_PARTITION_SIZE := 1006632960
BOARD_BOOTIMAGE_PARTITION_SIZE := 67108864
BOARD_FLASH_BLOCK_SIZE := 131072

# Sin A/B y sin dynamic partitions: el equipo salio con Android 9.
# AB_OTA_UPDATER y PRODUCT_USE_DYNAMIC_PARTITIONS se ponen en el producto:
# en BoardConfig son de solo lectura y rompen el lunch.
BOARD_USES_METADATA_PARTITION := false

# system-as-root, A-only
BOARD_BUILD_SYSTEM_ROOT_IMAGE := true

# El vendor es Android 11 (sdk 30): VNDK 30
BOARD_VNDK_VERSION := current
BOARD_PROPERTY_OVERRIDES_SPLIT_ENABLED := true

# El vendor trae su propia AVB; el system se flashea sin verity
BOARD_AVB_ENABLE := false

# Imagenes
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := ext4
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_COPY_OUT_VENDOR := vendor

# Manifest del sistema (los HALs del vendor los declara el vendor)
DEVICE_MANIFEST_FILE := device/samsung/a20s/vintf/manifest.xml
