# Ingenieria inversa del firmware A207MUBS4CWF1

## Lo que hay dentro del firmware

| Dato | Valor |
|---|---|
| Paquetes | AP, BL, CP, CSC **OWO** (multi-CSC Latinoamerica) |
| Android | 11 / RP1A.200720.012 / sdk 30 |
| Parche de seguridad | 2023-05-01 |
| first_api_level | 28 (salio con Android 9) |
| Kernel stock | 4.9.227-perf-22853213, clang 10.0.7 |
| Particion system | 4.026.531.840 B = **3.75 GiB** |
| Particion vendor | 1.006.632.960 B = **0.94 GiB** |
| Particiones dinamicas | **no** (sin `super`) |

## Que significa "portar los blobs" en este equipo

Los blobs **no se copian al system**. El vendor de Samsung se queda en su
particion y no se toca. Lo que se porta es la capa que hace que el framework
sepa hablar con esos blobs:

1. **Interfaces** (`vendor.samsung.hardware.*`): las definiciones HIDL que el
   framework necesita para llamar a los servicios del vendor.
2. **Configuracion**: `.rc` de init, permisos, fragmentos VINTF, props.
3. **Glue de framework**: el codigo que usa esas interfaces.

El motivo es tecnico: los servicios HAL corren desde `/vendor`, se registran en
binder y el framework los consume por interfaz. Copiar un `.so` de vendor al
system no sirve: las libs estan compiladas contra el VNDK y el `ld.config` del
vendor.

## Estrategia A (en curso): AOSP 11 minimo + vendor stock

- `system.img` de ~1 GB, sin GApps, sin Samsung.
- Funciona sin tocar nada porque el vendor expone los HAL **estandar**:

| Funcion | HAL estandar presente |
|---|---|
| Camara | `android.hardware.camera.provider@2.4` |
| Audio basico | `android.hardware.audio@6.0` |
| WiFi | `android.hardware.wifi@1.0` |
| GPS | `android.hardware.gnss@2.1` (qti) |
| Huella | `android.hardware.biometrics.fingerprint@2.1` |
| Pantalla | composer 2.1, allocator 2.0, mapper 2.0 |

- Falta glue para las extensiones Samsung:

| Funcion afectada | Extension del vendor |
|---|---|
| Audio en llamadas | `vendor.samsung.hardware.audio@1.0` (ISehDevicesFactory) |
| RIL / dual SIM | `vendor.samsung.hardware.radio@2.1`, bridge 2.0, channel 2.0 |
| WiFi (wrapper) | `vendor.samsung.hardware.wifi@2.0`, supplicant 3.0 |
| Teclado tactil / vibracion | `sysinput@1.1`, `vibrator@2.2` |
| DRM / keyprovision | `security.drk@2.0`, widevine.keyprov 1.0 |
| Huella extendida | `vendor.egistec.hardware.fingerprint@4.0` |

- Ya cubierto por los parches: `vendor.samsung.hardware.miscpower@2.0`
  (parche 0042 de frameworks_base).

## Estrategia B: stock debloateado (100% funcional)

Tomar el `system.img` de Samsung (4.5 GB sin comprimir), quitar apps y servicios
Samsung/Google, ajustar props y reempaquetar. Queda en ~1.5-2 GB.

- Ventaja: **todo funciona** (VoLTE, huella, camara completa, audio en llamadas,
  grabacion de llamadas, Samsung Camera).
- Desventaja: no es AOSP puro; sigue habiendo framework de Samsung.

Para el objetivo "estable y funcional", esta es la opcion con menos riesgo. La
AOSP es la opcion "limpia", pero cada extension Samsung que falta es una funcion
que se pierde.

## Uso de la extraccion

```bash
# con el vendor.img ya extraido del AP
bash tools/port-vendor.sh vendor.img device/samsung/a20s
```

Genera, sin blobs:

```
device/samsung/a20s/vendor/etc/            configuracion del vendor (init, vintf, permisos)
device/samsung/a20s/vendor/build.prop      props del vendor
device/samsung/a20s/vendor/interfaces.txt  HALs declarados + binarios
device/samsung/a20s/vendor/services.txt    servicios de init
device/samsung/a20s/vendor-config.mk       listas para el build
```

## Espacio para juegos (numeros reales)

La particion system mide **3.75 GiB** y la ROM ocupa ~1 GB. Quedan ~2.7 GB
libres **dentro de la particion system**, que Android no usa para nada.

Opciones, de menor a mayor riesgo:

1. **microSD** (ranura dedicada en el A20s): cero riesgo, hasta 512 GB.
2. **Archivo ext4 dentro de system**: montar `/system` rw, crear un archivo de
   2.5 GB, formatearlo ext4, montarlo por loop y enlazarlo a `Android/obb`.
   Funciona, pero es fragil: cualquier actualizacion de system lo borra.
3. **Reparticionar la PIT**: mover espacio de system a userdata. Maximo
   beneficio, riesgo de ladrillo si se corta a mitad.

## Regla que no se rompe

Los blobs de Samsung nunca entran en `system.img`, ni al repo, ni a los
artifacts. El kernel es distinto: se compila desde el arbol GPL de Samsung y ese
si se distribuye.
