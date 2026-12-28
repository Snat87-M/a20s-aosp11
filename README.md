# AOSP 11 para Galaxy A20s (SM-A207M) — compilado desde cero

ROM **AOSP 11 (android-11.0.0_r48)** compilada de fuente, sin One UI, sin Samsung
y sin Google. Target `aosp_arm64_ab` (formato que el A20s puede arrancar porque usa
particiones dinamicas + vendor cerrado de Samsung).

## Por que este formato y no un "device tree"

El A20s no tiene device tree de ROM publico (los de `yiesko` y `shashankx86` son de
recovery). Un device tree tradicional exigiria reimplementar las HALs cerradas de
Samsung. La via real desde cero es compilar AOSP con target generico y aplicar los
parches de compatibilidad Treble (`patches/`, 162 parches de Phh, GPL/estables).

## Contenido

- `patches/` — 162 parches en 20 proyectos (frameworks_base, frameworks_av, system_core,
  external_selinux, bionic, ...). Son diferencias de codigo, NO una imagen.
- `tools/apply-patches.sh` — los aplica con `git am --3way`, tolerante a fallos.
- `tools/apply-tweaks.sh` — recorta apps y mete props del A20s.
- `tweaks/a20s_tweaks.mk` — props de rendimiento y ligereza.
- `.github/workflows/build.yml` — build completo en GitHub Actions.

## Apps finales (lo que pidio el usuario)

Telefono (Dialer), Mensajes (Messaging), Contactos (Contacts), Camara (Camera2),
Galeria, navegador ligero, Ajustes, Launcher3QuickStep, SystemUI, DocumentsUI.

AOSP 11 **no trae** galeria ni navegador (se quitaron en Android 10), asi que hay que
anadir dos apps: pendiente decidir si se compilan desde fuente (recomendado:
Lightning para navegador, Fossify/Simple Gallery para galeria) o se incluyen como
prebuilt con SHA256 fijado.

## Pesos esperados

| Build | system.img |
|---|---|
| `userdebug` sin recortes | ~2.0-2.4 GB |
| `user` + recortes | ~1.0-1.3 GB |
| GSI de Phh (referencia) | 1.01 GB |

## Como se compila

1. Repo publico en GitHub (Actions gratis para repos publicos).
2. Actions -> "AOSP11 A20s" -> Run workflow -> variant `user`.
3. Tarda 3-5 h. Entrega `system.img.xz` como artifact.

## Instalacion en el telefono

1. `system.img` a la particion system (TWRP/fastbootd o dd al bloque mapper).
2. Kernel: `A20S_KERNEL_FINAL_2016.img` (o 2208) ya compilado y probado.
3. Limpiar dalvik-cache despues de flashear (leccion aprendida: un dalvik corrupto
   imita un fallo de OC).

## Estado

- [x] Entorno de trabajo y toolchain de imagenes (lz4, e2fsprogs, sparse.py)
- [x] Set de parches descargado y mapeado a rutas de AOSP 11
- [x] Workflow de compilacion escrito y validado
- [ ] Primera compilacion real (necesita repo en GitHub)
- [ ] Galeria + navegador (decidir fuente vs prebuilt)
- [ ] Prueba en dispositivo
