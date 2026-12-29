# Energia: bateria, procesos y wakelocks

## La regla de oro

Ningun ajuste de bateria se hace a ciegas. Primero se mide, despues se toca, y se
vuelve a medir. En un telefono con GSI los wakelocks vienen de tres sitios
distintos y cada uno se arregla de forma diferente:

| Origen | Ejemplo | Se arregla en |
|---|---|---|
| Kernel / driver | `qcom_rx_wakelock`, `wlan`, `ipa_ws`, `bluesleep` | config del driver, `wakeup_sources`, firm del WCNSS |
| HAL de vendor | `HalWlan...`, `sensors`, `qcril` | vendor (no lo tocamos) o servicios que lo piden |
| Framework / apps | alarmas, jobs, sync, sensores | props, `device_config`, `settings`, freezer |

## Que ya trae la ROM

En `tweaks/a20s_power.mk`:

| Prop | Efecto |
|---|---|
| `ro.lmk.*` | lmkd por presion (PSI) en vez de niveles de memoria: mata lo justo, cuando hace falta |
| `ro.lmk.kill_heaviest_task=true` | mata la tarea mas pesada primero, no la que llego antes |
| `ro.lmk.thrashing_limit=100` | no mata por thrashing si no hay swap |
| `persist.sys.purgeable_assets=1` | libera assets de apps en segundo plano |
| `ro.config.max_starting_bg=24` | limita arranques en segundo plano |

Sin zram (`persist.sys.zram_enabled=0`), el presupuesto de memoria son los 3 GB
reales. Por eso lmkd tiene que ser preciso: con swap, un kill de mas se disimula
compensando; sin swap, se nota.

## Que hace el script de auditoria

```bash
bash tools/wakelocks.sh            # solo reporte
bash tools/wakelocks.sh --aplicar  # aplica los ajustes conservadores
```

Reporta:

1. Estado de pantalla y doze (`dumpsys power`, `dumpsys deviceidle`)
2. Wakelocks activos en ese momento (`dumpsys power`)
3. Top de fuentes de despertar del kernel (`/sys/kernel/debug/wakeup_sources`)
4. Alarmas programadas (`dumpsys alarm`)
5. Consumo acumulado por app (`dumpsys batterystats`)

Con `--aplicar` toca solo lo reversible y de bajo riesgo:

```
settings put global wifi_scan_always_enabled 0     escaneo wifi permanente
settings put global use_freezer 1                  congela apps en cache
device_config put activity_manager device_idle_constants ...   doze mas agresivo
```

Imprime al final el comando para revertir cada cosa.

## Como se mide de verdad

```bash
adb shell dumpsys batterystats --reset
# dejar el telefono quieto y sin cargar 8 horas
adb shell dumpsys batterystats > antes.txt
```

Se comparan dos noches: una con el ajuste y otra sin. Mirar
`Estimated power use (mAh)` por `UID` y las lineas de `Wake lock`.

## Lo que no se puede prometer

- **Cero wakelocks no existe.** El modem, el sensor de proximidad y el WiFi
  despiertan la CPU por diseño. Lo que se busca es que ninguno se quede colgado.
- Los wakelocks que crea el **HAL del vendor** no se pueden quitar desde el
  system: el vendor los pide y el kernel los concede. Se pueden mitigar apagando
  el servicio que los usa (eso si se puede).
- `thermal-engine` apagado ahorra bateria porque evita subir frecuencia, pero
  calienta mas. Es un intercambio, no una mejora gratis.
