# Analisis del vendor stock (A207MUBS4CWF1)

Extraido del firmware real, no del listado de texto de la nube.

```
AP_A207MUBS4CWF1_...tar.md5   4.572.221.646 B
vendor.img.ext4.lz4             349.594.909 B  -> sparse 674.054.460 -> raw 1.006.632.960
sistema de archivos             ext4, UUID 9b3bb1f2-13e8-53f7-9406-a131f3243431
ocupado                          627 MB (537 MB son librerias)
```

VNDK y sepolicy:

```
/vendor/etc/selinux/plat_sepolicy_vers.txt  30.0
ro.product.first_api_level                  28
/vendor/lib{,64}/vndk                       presente (VNDK 30)
```

VNDK 30 es exactamente el de AOSP 11. **El vendor no esta fuera de version**: la base
Treble es correcta y por eso la GSI arranca.

## Lo que ya habla el idioma estandar de AOSP

Este es el dato que cambia todo el plan. El vendor declara las interfaces estandar, no
solo las de Samsung:

| Funcion | Interfaz declarada | Consecuencia |
|---|---|---|
| Telefonia | `android.hardware.radio` **1.4**, `IRadio/slot1` y `slot2` | RIL estandar y **dual SIM**, sin glue |
| SAP (SIM access) | `android.hardware.radio 1.2` `ISap/slot1`, `slot2` | idem |
| Audio | `android.hardware.audio` **6.0** `IDevicesFactory/default` | el HAL estandar de AOSP 11 |
| Efectos de audio | `android.hardware.audio.effect 6.0` | idem |
| WiFi | `android.hardware.wifi` **1.4**, `supplicant 1.3`, `hostapd 1.2` | WiFi estandar |
| Huella | `android.hardware.biometrics.fingerprint` **2.1** | huella estandar |
| GNSS | `android.hardware.gnss` 1.1 **y** 2.1 | GPS estandar |
| Camara | `android.hardware.camera.provider` **2.4** `legacy/0` | camara estandar |
| Graficos | `allocator 2.0`, `composer 2.1`, `mapper 2.0` | pantalla estandar |
| Sensores | `android.hardware.sensors` 1.0 | idem |
| Termico | `android.hardware.thermal` **1.0 y 2.0** | idem |
| Salud | `android.hardware.health` 2.0 y 2.1 | bateria/estado |

Sobre el audio en llamadas: `/vendor/etc/audio_policy_configuration.xml` declara los
dispositivos `Earpiece`, `Speaker`, `Voice Call Mic`, `Built-in Mic`, `Bt Sco All`.
El ruteo de voz esta en el XML del vendor, y el XML lo lee el `audioserver` del
sistema. O sea: **el audio en llamada no deberia necesitar parche**, el HAL 6.0 y su
politica ya vienen del vendor.

## Lo que es solo de Samsung (extension, no requisito)

| Interfaz | Instancia | Hace falta para |
|---|---|---|
| `vendor.samsung.hardware.radio` 2.1 | `ISehRadio/slot1` | extras del RIL (no llamadas ni datos) |
| `vendor.samsung.hardware.radio.bridge` 2.0 | `ISehBridge/slot1` | idem |
| `vendor.samsung.hardware.radio.channel` 2.0 | `ISehChannel/epdgd` | idem |
| `vendor.samsung.hardware.audio` 1.0 | `ISehDevicesFactory/default` | extras de audio Samsung |
| `vendor.samsung.hardware.gnss` 2.0 | `ISehGnss/default` | extras de GPS |
| `vendor.samsung.hardware.sysinput` 1.1 | `ISehSysInputDev/default` | teclado tactil (menu/back) |
| `vendor.samsung.hardware.vibrator` 2.2 | `ISehVibrator/default` | intensidad de vibracion |
| `vendor.samsung.hardware.thermal` 1.0 | `ISehThermal/default` | **throttling real** |
| `vendor.samsung.hardware.wifi` 2.1 | `ISehWifi/default` | wrapper de Samsung |
| `vendor.samsung.hardware.miscpower` 2.0 | `ISehMiscPower/default` | ya cubierto por el parche 0042 |
| `vendor.egistec.hardware.fingerprint` 4.0 | `IBiometricsFingerprintRbs/default` | huella extendida (egis) |
| `wosface.hardware.biometrics.face` 1.0 | `IBiometricsFace/default` | desbloqueo facial |
| `vendor.fpsensor.hardware.fpsensorhidlsvc` 2.0 | `IFpsensorHidlSvc/default` | sensor de huella por HIDL |

Ninguna de estas bloquea el arranque. Las que el framework de Samsung usa (radio,
audio, gnss, sysinput) solo agregan funciones extra; el camino estandar funciona sin
ellas.

## Lo que el vendor EXIGE del sistema

`/vendor/etc/vintf/compatibility_matrix.xml`:

```
android.frameworks.schedulerservice        1.0   AOSP lo trae
android.frameworks.sensorservice           1.0   AOSP lo trae
android.hidl.allocator                     1.0   AOSP lo trae
android.hidl.manager                       1.0   AOSP lo trae
android.hidl.memory                        1.0   AOSP lo trae
android.hidl.token                         1.0   AOSP lo trae
android.system.wifi.keystore               1.0   AOSP lo trae
vendor.qti.hardware.qccsyshal              1.0   NO lo tenemos
vendor.qti.hardware.sigma_miracast         1.0   NO lo tenemos
vendor.samsung.frameworks.codecsolution          NO lo tenemos
vendor.samsung.frameworks.security.dsms    1.0   NO lo tenemos
```

Las cuatro ultimas las aporta el framework de Samsung. Con AOSP puro se cumple 7 de 11.
La consecuencia es un aviso de VINTF en el arranque, **no** un fallo de arranque: son
interfaces de extras (seleccion de codecs de Samsung, Miracast, seguridad DSMS).

## Donde vive el throttling de verdad

`/vendor/etc/thermal-engine.conf` son **8 lineas** y solo tratan la carga de bateria:

```
[BATTERY_CHARGE_MANAGEMENT]
sensor xo-therm-adc
thresholds 39000 45000 48000
actions battery battery battery
```

El throttling de CPU y GPU no esta ahi: lo hace
`/vendor/bin/hw/vendor.samsung.hardware.thermal@1.0-service` (servicio `sec-thermal-1-0`,
`class hal`) junto con el kernel. Por eso "editar thermal-engine.conf" no baja la
temperatura: hay que tocar el HAL o los limites del kernel.

Lo que si se puede hacer en una ROM: **no arrancar** `sec-thermal-1-0` (menos procesos),
y ajustar los limites del kernel en el `boot.img` (eso ya lo tenemos con el kernel propio).

## Contenido del vendor y que se puede quitar

```
lib64   216 MB      lib  321 MB      etc  36 MB
bin      25 MB      app   27 MB      firmware 2 MB
```

Apps del vendor, con tamano:

| Ruta | Tamano | Que es | Quitar |
|---|---|---|---|
| `/vendor/app/anc_face_unlock` | 19 MB | desbloqueo facial | si (no lo usamos) |
| `/vendor/app/ConnectionSecurityService` | 6.6 MB | seguridad de conexiones Samsung | mejor no (WiFi EAP) |
| `/vendor/app/SSGTelemetryService` | 960 KB | **telemetria** | si, sin dudar |
| `/vendor/app/FingerprintExtensionService` | 28 KB | extension de huella | dejar |
| `/vendor/app/CneApp`, `TimeService`, `mcRegistry` | 20-24 KB | red / DRM | dejar |

Librerias mas grandes:

| Libreria | Tamano | Nota |
|---|---|---|
| `lib64/libllvm-qcom.so` | 29 MB | compilador OpenCL de Adreno |
| `lib64/libOpenCv.camera.samsung.so` | 16 MB | vision de la camara Samsung |
| `lib64/libllvm-glnext.so` | 14 MB | shaders GL |
| `lib64/libwa_megface.so` | 11 MB | reconocimiento facial |
| `lib64/libulk_ancbase.so`, `libwa_rtdof.so` | 9.9 MB | idem |
| `lib64/libsec-ril.so` | 5.2 MB | **RIL de Samsung, no se toca** |

## WiFi: ya viene afinado para bateria

`/vendor/etc/wifi/WCNSS_qcom_cfg.ini`:

```
gEnableImps=1            power save de idle: activo
gEnableBmps=1            power save de beacon: activo
gEnableSuspend=3         wowlan con patrones: activo
gEnableModulatedDTIM=3   DTIM modulado: activo
gDataInactivityTimeout=200
```

No hay mucho que rascar: Qualcomm ya entrega el ahorro encendido. El consumo de WiFi
en reposo viene de las apps que despiertan (escaneo permanente, sync), no del ini.

## Servicios del vendor que arrancan solos

92 servicios declarados en `/vendor/etc/init/*.rc` (74 archivos). Los relevantes:

```
ril-daemon, ril-daemon1        telefonia (los dos slots)
netmgrd, qmuxd                 red
gnss_service                   GPS
hostapd                        punto de acceso
macloader                      MAC del WiFi
perf-hal-2-2                   QTI perf (frecuencias)
sec-thermal-1-0                throttling Samsung
sec-sysinput-1-1               teclado tactil
sec-vibrator-2-2               vibracion
sec-miscpower-2-0              cubierto por parche 0042
qseecom-service, keymaster-4-0 TEE
fstman, sim_config, muxreport  modem
```

De estos, `sec-thermal-1-0` y `perf-hal-2-2` son los que se pelean con el overclock.

## Conclusion operativa

| Decision | Motivo |
|---|---|
| El vendor se queda como esta, en su particion | VNDK 30 correcto, HALs estandar presentes |
| Se puede reempaquetar el vendor para quitar telemetria | se hace con `debugfs -w` sobre la misma imagen, conservando SELinux |
| El audio en llamada probablemente funcione sin parche | la politica de audio del vendor declara Earpiece y Voice Call Mic |
| El RIL estandar 1.4 con dos slots | no hace falta el bridge de Samsung |
| El throttling no se arregla en `thermal-engine.conf` | lo hace el HAL `sec-thermal-1-0` y el kernel |
| El ahorro de WiFi no esta en el ini | ya viene activo; el gasto son las apps |
