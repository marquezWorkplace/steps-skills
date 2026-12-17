# FLauncher: instalación y configuración probada

**FLauncher** (`me.efesser.flauncher`, licencia GPLv3) es un launcher alternativo FOSS para Android TV / Google TV sin anuncios, sin recomendaciones y sin funciones tras paywall: permite **grilla de solo apps**, **categorías reordenables/personalizables** y **wallpaper con imagen propia gratis** (trae su propio motor de fondo, ideal para TVs sin `WallpaperManager` como los Daewoo/Skyworth).

## APKs

Siempre desde fuentes oficiales del developer (GitLab / GitHub / F-Droid) o Google Play Store. Verificar SHA256 al descargar.

### FLauncher (FOSS, GPLv3)
- Repositorio oficial: `https://gitlab.com/etienn01/flauncher`
- Releases page: `https://gitlab.com/etienn01/flauncher/-/releases`
- Releases API (GitLab): `https://gitlab.com/api/v4/projects/etienn01%2Fflauncher/releases`
- Pattern: `flauncher-*.apk` (también disponible en Google Play Store buscando **FLauncher**)
- Paquete: `me.efesser.flauncher`
- Activity HOME: `me.efesser.flauncher/.MainActivity`

### TV Bro (navegador D-pad friendly)
- Release API: `https://api.github.com/repos/truefedex/tv-bro/releases/latest`
- **Usar la variante `geckoExcluded`** (~6.5 MB) — usa WebView del sistema. La `geckoIncluded` pesa ~150 MB (trae Gecko entero) y es overkill para un TV de 1 GB.
- Paquete: `com.phlox.tvwebbrowser`

### Material Files (file manager)
- F-Droid info: `https://f-droid.org/api/v1/packages/me.zhanghai.android.files`
- APK URL: `https://f-droid.org/repo/me.zhanghai.android.files_<versionCode>.apk` (el `versionCode` sale del JSON de la API)
- ~5–11 MB
- Paquete: `me.zhanghai.android.files`
- **Útil también para FLauncher:** permite seleccionar imágenes locales (p. ej. `/sdcard/Pictures/...`) al configurar un fondo de pantalla personalizado en FLauncher.

### Consultas de release desde la skill
```
WebFetch("https://gitlab.com/api/v4/projects/etienn01%2Fflauncher/releases", "return tag_name and APK asset direct_asset_url / url")
WebFetch("https://api.github.com/repos/truefedex/tv-bro/releases/latest", "return tag_name, assets[].name + browser_download_url")
WebFetch("https://f-droid.org/api/v1/packages/me.zhanghai.android.files", "return suggestedVersionCode")
```

## Instalación

```powershell
$dir = "<scratchpad>\apks"
New-Item -ItemType Directory -Force -Path $dir | Out-Null

# Descargar los 3 APKs
Invoke-WebRequest -Uri "<URL FLauncher>" -OutFile "$dir\flauncher.apk" -UseBasicParsing
Invoke-WebRequest -Uri "<URL TV Bro geckoExcluded>" -OutFile "$dir\tvbro.apk" -UseBasicParsing
Invoke-WebRequest -Uri "https://f-droid.org/repo/me.zhanghai.android.files_<code>.apk" -OutFile "$dir\materialfiles.apk" -UseBasicParsing

# Loguear hashes
Get-FileHash "$dir\*.apk" -Algorithm SHA256

# Instalar — SIN -g (falla en Android 14 por permisos runtime). Usar solo -r.
& $ADB -s $d install -r "$dir\flauncher.apk"
& $ADB -s $d install -r "$dir\tvbro.apk"
& $ADB -s $d install -r "$dir\materialfiles.apk"
```

Si una instalación falla silenciosamente, re-intentar sin `-g`. Si sigue fallando, verificar:
- `df -h /data` (espacio)
- `getprop ro.product.cpu.abilist` (ABI compatible con el APK — ej. `armeabi-v7a` en TVs 32-bit)
- `getprop ro.build.version.sdk` (minSDK del APK)

## Fijar FLauncher como home

Dos pasos críticos: primero asignar el rol/actividad HOME, después deshabilitar el launcher viejo (y `setupwraith` en ROMs Skyworth/Android 14).

```powershell
# 1. Asignar HOME a FLauncher
& $ADB -s $d shell "cmd package set-home-activity me.efesser.flauncher/.MainActivity"
& $ADB -s $d shell "cmd role add-role-holder android.app.role.HOME me.efesser.flauncher --user 0"

# 2. Verificar rol
& $ADB -s $d shell "cmd role get-role-holders android.app.role.HOME --user 0"
# Debe retornar: me.efesser.flauncher

# 3. Deshabilitar el Google TV Launcher (si está). Sin esto el botón HOME del control sigue yendo al launcher viejo.
& $ADB -s $d shell "pm disable-user --user 0 com.google.android.apps.tv.launcherx"

# 4. CRÍTICO en ROMs Skyworth/Daewoo (Android 14): deshabilitar setupwraith
# Su .RecoveryActivity tiene intent priority=1 (mayor que FLauncher=0) y si queda activa
# intercepta el botón HOME y congela/bloquea la transición del launcher.
& $ADB -s $d shell "pm disable-user --user 0 com.google.android.tungsten.setupwraith"

# 5. Confirmar que HOME resuelve a FLauncher
& $ADB -s $d shell "cmd package resolve-activity -c android.intent.category.HOME --brief"
```

**Notas importantes:**
- En algunos Google TV / Android TV el launcher stock es `com.google.android.tvlauncher` en vez de `com.google.android.apps.tv.launcherx`. Buscar con:
  ```
  pm list packages | grep -iE 'launcherx|tvlauncher'
  ```
- Al deshabilitar `com.google.android.tungsten.setupwraith` en TVs Skyworth, ADB puede desconectarse brevemente (`error: closed` / `device offline`) por un reinicio rápido del servicio; esperar unos segundos y reconectar con `adb connect`.

### Si el usuario necesita volver atrás
```powershell
& $ADB -s $d shell "pm enable com.google.android.apps.tv.launcherx"
& $ADB -s $d shell "pm enable com.google.android.tungsten.setupwraith"
& $ADB -s $d shell "cmd package set-home-activity com.google.android.apps.tv.launcherx/com.google.android.apps.tv.launcherx.home.HomeActivity"
```

## Primer arranque y configuración de FLauncher

A diferencia de otros launchers, **FLauncher no tiene wizard de onboarding bloqueante** ni pide permisos de accesibilidad/notificaciones: al lanzarlo (`am start -n me.efesser.flauncher/.MainActivity` o presionando HOME) abre directamente la grilla de aplicaciones.

### 1. Desactivar salvapantallas y reposo por inactividad (puro ADB)

Evita que el TV se suspenda, bloquee o corte el Wi-Fi tras 10 minutos de inactividad (ideal para TVs en uso continuo / monitoreo):

```powershell
& $ADB -s $d shell "settings put global stay_on_while_plugged_in 7; settings put global low_power_standby_enabled 0; settings put system screen_off_timeout 2147483647; settings put secure sleep_timeout -1; settings put secure attentive_timeout -1; settings put secure screensaver_enabled 0; settings put secure screensaver_activate_on_sleep 0; settings put secure screensaver_activate_on_dock 0"
& $ADB -s $d shell "am force-stop com.google.android.apps.tv.dreamx"
```

Libera ~36 MB PSS (dreamx) y mantiene el equipo despierto.

### 2. Ajustes en la UI de FLauncher

Desde la pantalla principal de FLauncher, subir hasta el icono de engranaje **⚙** (arriba a la derecha) con el control remoto (o vía DPAD):

- **Categories:** crear, renombrar, reordenar (subir/bajar filas) y elegir vista **Grid** o **Row**, además de la altura/tamaño de las tarjetas y columnas.
- **Applications:** ocultar apps del sistema que no se pudieron deshabilitar por `SecurityException` (manteniendo presionado OK sobre una app o desde *Settings → Applications → Hide*).
- **Wallpaper (instalar una vez que FLauncher esté listo):** FLauncher soporta **Custom** (imagen propia **gratis**). Descargar y aplicar el fondo desde Google Drive:
  - **URL en Google Drive:** `https://drive.google.com/file/d/1FxzHR_gugBLeos4039SQP5-RXude8wOW/view?usp=sharing` (ID `1FxzHR_gugBLeos4039SQP5-RXude8wOW`)
  - **Pasos:**
    1. Descargar desde Drive: `gdrive readonly download 1FxzHR_gugBLeos4039SQP5-RXude8wOW --out "$dir\wallpaper.jpg"`
    2. Subir al TV: `adb -s $d push "$dir\wallpaper.jpg" /sdcard/Pictures/wallpaper.jpg`
    3. Refrescar MediaStore: `adb -s $d shell "am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Pictures/wallpaper.jpg"`
    4. En FLauncher → ⚙ → **Wallpaper → Custom** → elegir `Pictures/wallpaper.jpg` usando **Material Files** (ya instalado).
    5. Tomar screenshot (`screencap`) para confirmar que el fondo quedó aplicado.
- **Android Settings:** accesible directamente desde ⚙ → **Android Settings** (aunque se oculte el icono de Ajustes en la grilla).

### Patrón recomendado para cambios UI vía ADB
1. Tomar screenshot (`screencap -p /sdcard/s.png` + `adb pull`) antes y después de cada cambio para confirmar foco y resultado.
2. Si el TV está en uso real (p. ej. mostrando cámaras), **coordinar antes de enviar `HOME` o abrir `MainActivity`**, ya que roba el primer plano a la app activa.

## Recordatorios al usuario

Una vez terminada la Fase 3, informarle al usuario:
- FLauncher ya está activo como pantalla de inicio (botón HOME del control remoto).
- Para configurar categorías, ocultar apps, cambiar fondo de pantalla o abrir **Ajustes de Android**, usar el engranaje **⚙** arriba a la derecha de FLauncher.
- Para ocultar o mover una app individual dentro de una categoría, mantener presionado **OK** sobre su tarjeta.
- Si quedó corriendo el salvapantallas de Google TV (`dreamx`) o procesos persistentes deshabilitados, el piso real de RAM se verá tras un reinicio limpio.

## Apps opcionales tras configurar FLauncher y el wallpaper

Una vez que FLauncher esté fijado como home y el fondo de pantalla aplicado, preguntar al usuario (con `AskUserQuestion`) si desea instalar **una de estas apps, ambas, o ninguna**:

| App | Archivo APK | Drive ID / Link público | SHA256 |
| --- | --- | --- | --- |
| **DrillWayNeo TV Ligera** | `DrillWayNeo_TV-Ligera_0.4.0-rc.96_armv7.apk` (11.72 MB) | `1Zu6he55DWMQWLaD14FEvtxUp1brU3mqa` ([Drive](https://drive.google.com/file/d/1Zu6he55DWMQWLaD14FEvtxUp1brU3mqa/view?usp=sharing)) | `07997C011F1DA5B7DCB754B3767B8407D530A6D78754B4AFC47E77C05E723B60` |
| **CamWayTV** | `CamWayTV-4.4-logo-nuevo-armeabi-v7a.apk` (21.13 MB) | `1_asQ_z3tI0CWdnMb1pWOs-UV389Xxm_w` ([Drive](https://drive.google.com/file/d/1_asQ_z3tI0CWdnMb1pWOs-UV389Xxm_w/view?usp=sharing)) | `B33E62E1D2EAF3430C4E69462D35C00BB759B658E56A2778BA7577698B8930F0` |

```powershell
# Descargar la(s) elegida(s) desde Drive e instalar sin -g
gdrive readonly download 1Zu6he55DWMQWLaD14FEvtxUp1brU3mqa --out "$dir\DrillWayNeo_TV-Ligera_0.4.0-rc.96_armv7.apk"
& $ADB -s $d install -r "$dir\DrillWayNeo_TV-Ligera_0.4.0-rc.96_armv7.apk"

gdrive readonly download 1_asQ_z3tI0CWdnMb1pWOs-UV389Xxm_w --out "$dir\CamWayTV-4.4-logo-nuevo-armeabi-v7a.apk"
& $ADB -s $d install -r "$dir\CamWayTV-4.4-logo-nuevo-armeabi-v7a.apk"
```

*(Verificar compatibilidad `armeabi-v7a` con `getprop ro.product.cpu.abilist` si el TV fuera solo 64-bit. Toda app instalada en este paso pasa automáticamente a la lista de apps protegidas.)*

## Apps protegidas del usuario

Antes de empezar la Fase 4, preguntar: "¿Tenés apps propias instaladas en el TV que no quieras que toque?" (ej.: clientes de cámaras, Kodi, Home Assistant, Jellyfin, etc.). Anotarlas y agregarlas a la lista de "nunca borrar" de esta sesión.
