# Como se flashea

## Antes de tocar nada

1. Bateria por encima del 60 %.
2. Copia de seguridad de `/data` (TWRP -> Backup -> Data), o al menos de fotos y
   contactos. Cambiar de ROM no exige borrar datos, pero si el framework nuevo
   no los entiende, el telefono se queda en el logo hasta que se formatea.
3. El firmware original a mano para volver: `A207MUBS4CWF1` (AP+BL+CP+CSC).
4. Verificar las imagenes en la PC:

```bash
bash tools/verificar-imagenes.sh system.img vendor.img boot.img
```

Tiene que decir `RESULTADO: todo listo para flashear`. Si dice otra cosa, no sigas.

## Que se flashea y donde

| Imagen | Particion | Tamano de la particion |
|---|---|---|
| `system.img` | system | 4.026.531.840 B (3.75 GiB) |
| `vendor.img` | vendor | 1.006.632.960 B (0.94 GiB) |
| `boot.img` | boot | 67.108.864 B (64 MiB) |

No se toca `vbmeta`, ni `dtbo`, ni `modem`, ni `persist`, ni `efs`.

## Por TWRP (recomendado)

```
TWRP -> Install -> Install Image
  elegir system.img  -> particion: System
  elegir vendor.img  -> particion: Vendor
  elegir boot.img    -> particion: Boot
```

Despues, solo la primera vez:

```
TWRP -> Wipe -> Format Data -> escribir "yes"
```

El formato de data es necesario porque el framework cambia y las apps
preexistentes quedan con datos de otro sistema.

Si tu TWRP no acepta imagenes sparse (las que empiezan con `3A FF 26 ED`):

```
adb shell simg2img /sdcard/system.img /sdcard/system.raw.img
```

## Por consola de TWRP (si la interfaz falla)

```
adb shell
dd if=/sdcard/system.img of=/dev/block/bootdevice/by-name/system
dd if=/sdcard/vendor.img of=/dev/block/bootdevice/by-name/vendor
dd if=/sdcard/boot.img   of=/dev/block/bootdevice/by-name/boot
sync
```

## Por Odin (AP)

```
bash tools/empaquetar-rom.sh system.img vendor.img boot.img ROM --odin
```

Genera `A20S_ROM.tar` (con `boot.img`, `system.img.ext4`, `vendor.img.ext4`) y su
`A20S_ROM.tar.md5`. En Odin va en **AP**, con el telefono en Download Mode.

Cuidado: Odin en un telefono con gestor de arranque desbloqueado puede dar
`SW REV CHECK FAIL` si el firmware que subis tiene un binario mayor que el
permitido. Con imagenes propias no aplica el chequeo de Samsung, pero si aparece
ese error, volve al firmware original.

## Lo que NO hay que hacer

- No flashear `vendor.img` en la particion `system` (no entra, y si entra, no arranca).
- No flashear `system.img` con `--disable-verity` sin necesidad.
- No apagar el telefono durante el primer arranque.

## Primer arranque: es lento y es normal

La imagen se compila con `WITH_DEXPREOPT=false`, o sea que las apps se compilan
en el telefono la primera vez. Esperar entre 5 y 15 minutos en el logo, con el
telefono caliente. No es un bootloop si la pantalla se queda en el logo: miralo
por adb:

```bash
adb logcat | grep -E "Boot|ActivityManager|dex2oat"
adb shell getprop sys.boot_completed
```

Cuando `sys.boot_completed` vale `1`, termino.

## Si no arranca

1. Volver al firmware original por Odin: AP + BL + CP + CSC + HOME_CSC si
   queres conservar datos.
2. Antes de reintentar, sacar el log:

```bash
adb shell dmesg > dmesg.txt
adb logcat -b all > logcat.txt
```

3. Mirar los dos primeros errores de `dmesg`, no el ultimo.

## Si arranca: que revisar primero

```bash
adb shell getprop ro.build.version.release     # 11
adb shell getprop ro.treble.enabled            # true
adb shell getprop gsm.sim.state                # READY si hay SIM
adb shell dumpsys telephony.registry | grep -i reg
adb shell dumpsys wifi | head -20
adb shell dumpsys audio | head -30
```

Y el estado del vendor, que es lo que mas se puede romper:

```bash
adb shell dumpsys android.hardware.thermal@1.0::IThermal/default
adb shell lshal | wc -l          # cuantos HALs registro el sistema
```

En el stock el vendor declara 99 interfaces; si `lshal` muestra la mayoria,
la comunicacion sistema<->vendor esta sana.

## Volver atras sin Odin

Si conservaste el `vendor.img` y el `boot.img` originales extraidos del AP:

```
dd if=/sdcard/vendor_original.img of=/dev/block/bootdevice/by-name/vendor
dd if=/sdcard/boot_original.img   of=/dev/block/bootdevice/by-name/boot
```

Y el `system.img` original del AP, mas lento pero valido. Todo lo que se flashea
se puede volver a flashear: la unica particion que no se toca nunca es `efs`.
