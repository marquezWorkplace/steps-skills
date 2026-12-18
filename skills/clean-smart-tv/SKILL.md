---
name: clean-smart-tv
description: "Limpia un Smart TV Android (Android TV, Google TV) por ADB: inventario del software, detección de bloatware/adware/telemetría OEM, instalación del launcher FLauncher (FOSS) con la configuración probada en un Daewoo AI Smart TV (Skyworth ODM, Android 14), y lista de candidatos de limpieza esperando autorización del usuario antes de ejecutar. Usala siempre que el usuario escriba /CleanSmartTV o /clean-smart-tv, o pida limpiar/sanear/optimizar/«debloatear» cualquier televisor inteligente, cambiar el launcher a FLauncher, bajar el consumo de RAM de un TV, sacarle el adware o la telemetría a un TV Android, o pida auditar las apps de un TV conectado por red. No es para teclas lentas o un TV que no responde (eso es soporte de hardware), ni para TVs que no corren Android (Tizen, webOS, Roku)."
---

# /CleanSmartTV — limpieza y launcher nuevo en un Smart TV Android

Esta skill cubre el flujo completo que se usó para dejar operativo un Daewoo AI Smart TV (modelo `SW14_Daewoo`, ODM Skyworth, Android 14, 1 GB RAM) y lo generaliza para cualquier Android TV / Google TV accesible por red local.

El TV Daewoo YA está limpio. Esta skill es para **otros** TVs. Si el usuario pide limpiar "el TV de siempre", "el Daewoo" o `172.16.10.122`, contestar que ya está hecho y preguntar cuál TV es el nuevo.

El flujo es, en este orden exacto:

1. **ADB** — confirmar conexión al TV, autorizar si hace falta.
2. **Inventario y selección de apps** — listar paquetes, servicios, RAM, red; identificar marca / ODM / Android; mostrar al usuario las apps instaladas en el TV y preguntar **cuáles dejar y cuáles borrar**.
3. **FLauncher** — instalar + fijar como home + aplicar la config base (sin reposo/salvapantallas, categorías y fondo de pantalla desde Google Drive), **sin pedir permiso para cada paso**: estos cambios son seguros y reversibles.
4. **Candidatos de limpieza** — clasificar y presentar la lista. **Detenerse acá y esperar autorización explícita antes de desinstalar nada.**
5. **Ejecución** — con la lista aprobada, desinstalar/desactivar y medir RAM antes/después.

## Antes de empezar

Lo único que necesita el usuario:
- El TV encendido y conectado al mismo Wi-Fi que esta PC.
- Que haya activado una vez **Depuración por ADB en red** en Ajustes del desarrollador (requiere activar opciones del desarrollador tocando varias veces la versión de Android en Ajustes).
- La IP del TV (se ve en Ajustes → Red → Estado), o que el usuario la averigüe si no la sabe.

`adb.exe` normalmente está en `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe`. Si no está, decirle al usuario que instale Android Platform Tools de Google (o pedir permiso para hacerlo via `winget install Google.PlatformTools`).

## Fase 1 — ADB

Pedir la IP del TV si el usuario no la dio. Luego:

```powershell
$ADB = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $ADB connect <TV_IP>:5555
& $ADB devices -l
```

Si el TV aparece como `unauthorized`, **avisar al usuario que mire la pantalla del TV y acepte el popup "¿Permitir depuración USB desde este equipo?"**. Es un popup de una vez; una vez aceptado con "Permitir siempre", no vuelve a aparecer.

Confirmar que la conexión funciona con un comando trivial:
```powershell
& $ADB -s <TV_IP>:5555 shell "getprop ro.product.brand; getprop ro.product.model; getprop ro.build.version.release"
```

Si el TV se cae de la red durante el proceso (dispositivo `offline`), revisar la «Sección de red» de `references/safety-rules.md`. Casi siempre es un soft-reboot inofensivo del `system_server` por haber tocado algo del sistema; el Wi-Fi vuelve solo o con reconexión manual del usuario.

## Fase 2 — Inventario y clasificación

**Qué extraer** (ver `references/inventory-commands.md` para el set completo de comandos):
- Lista de paquetes (`pm list packages -f`), desactivados (`-d`), de usuario (`-3`).
- RAM total/libre (`/proc/meminfo`), top PSS por proceso (`dumpsys meminfo`).
- Servicios en background (`dumpsys activity services`).
- Launcher actual (`cmd package resolve-activity -c android.intent.category.HOME`).
- Build fingerprint y OEM (`ro.product.brand`, `ro.product.manufacturer`, `ro.oem.key1`, `ro.hardware`).
- Conexiones de red salientes (`ss -tnp`) — útil para detectar telemetría activa.

**Guardar el inventario** en `<scratchpad>/clean-smart-tv-<fecha>/inventory.txt` (crear esta carpeta al inicio de la Fase 2 y reutilizarla en Fases 3 y 5); servirá de evidencia de "estado antes" y de referencia para ver qué reinstalar si algo se rompe.

**Clasificar** los paquetes contra los patrones de `references/classification-patterns.md`. Grosso modo salen 5 cajones:

| Cajón | Qué contiene | Default |
|---|---|---|
| **Core sistema** | APEX, overlays, framework, Google GMS, keyboards, WebView, Bluetooth, mdnsoffload, drivers de chipset | **Nunca tocar** |
| **HDMI / inputs** | `com.droidlogic.tvinput`, `com.google.android.tv.inputplayer`, `com.*.inputsource` | Mantener (si usa HDMI) |
| **Antena DVB/ISDB** | `com.droidlogic.android.tv`, `com.droidlogic.dtvkit.*`, `com.cltv.*`, `com.mirakulo.*` (Ginga) | Depende de si usa antena — preguntar |
| **Streaming preinstalado** | Netflix, Prime, YouTube, Disney+, Pluto, Rakuten, Tubi, Xumo | Depende del uso — preguntar |
| **OEM bloat / adware / telemetría** | ver `classification-patterns.md` por OEM (Skyworth/Coocaa/CLTV/MediaTek demo/PlayAutoInstallStub/fabricante local) | Candidatos a quitar |

**Listar apps instaladas y preguntar cuáles dejar y cuáles borrar:**
Antes de pasar a la Fase 3, combinar `pm list packages -3` con los launchers (`LEANBACK_LAUNCHER` y `CATEGORY_LAUNCHER`, ver `references/inventory-commands.md`) para mostrar al usuario una lista completa de las apps instaladas en el televisor (apps de usuario, sideloaded como Super o CamWay, streaming como Netflix, Prime, YouTube, Disney+, etc. — omitiendo los paquetes internos de *Core sistema*) y preguntarle explícitamente:
- **¿Qué apps querés dejar instaladas?** (se protegen y se excluyen de la limpieza en Fase 4/5).
- **¿Qué apps querés borrar?** (pasan directamente a la lista de candidatos de Fase 4).

**Detenerse acá y esperar la respuesta del usuario antes de pasar a la Fase 3.**

El usuario también puede tener **apps propias protegidas** (en el Daewoo fue CamWay, su sistema de cámaras). **Siempre preguntar antes de tocar** cualquier app con prefijo de dominio ajeno a Google/Android/OEM detectado: suele ser software del usuario.

## Fase 3 — FLauncher (instalación + configuración)

Ver `references/flauncher-setup.md` para URLs oficiales, comandos de instalación y configuración paso a paso.

Resumen de lo que hace esta fase, en orden:

1. **Descargar** los 3 APKs desde fuentes oficiales (GitLab oficial para FLauncher, GitHub para TV Bro `geckoExcluded`, F-Droid para Material Files). Guardar SHA256 para log.
2. **Instalar** con `adb install -r` (sin `-g` — falla en Android 14 por permisos runtime).
3. **Fijar FLauncher como home** (y deshabilitar launchers/interceptores de mayor prioridad):
   ```
   cmd package set-home-activity me.efesser.flauncher/.MainActivity
   cmd role add-role-holder android.app.role.HOME me.efesser.flauncher --user 0
   pm disable-user --user 0 com.google.android.apps.tv.launcherx
   pm disable-user --user 0 com.google.android.tungsten.setupwraith
   ```
   *(En ROMs Skyworth/Daewoo Android 14, `setupwraith/.RecoveryActivity` tiene prioridad 1 e intercepta el botón HOME si no se deshabilita. Al deshabilitarlo, ADB puede desconectarse unos segundos; reconectar con `adb connect`.)*
4. **Aplicar config de sistema por ADB**:
   - Deshabilitar screensaver y bloqueo/reposo por inactividad:
     `settings put global stay_on_while_plugged_in 7; settings put global low_power_standby_enabled 0; settings put system screen_off_timeout 2147483647; settings put secure sleep_timeout -1; settings put secure attentive_timeout -1; settings put secure screensaver_enabled 0; settings put secure screensaver_activate_on_sleep 0; settings put secure screensaver_activate_on_dock 0`
5. **Configurar FLauncher e instalar fondo de pantalla** (desde el engranaje ⚙ arriba a la derecha de FLauncher):
   - **Wallpaper (obligatorio una vez instalado FLauncher):** descargar el fondo desde Google Drive (`https://drive.google.com/file/d/1FxzHR_gugBLeos4039SQP5-RXude8wOW/view?usp=sharing`, ID `1FxzHR_gugBLeos4039SQP5-RXude8wOW`), subirlo al TV en `/sdcard/Pictures/wallpaper.jpg`, refrescar MediaStore y aplicarlo en FLauncher → ⚙ → **Wallpaper → Custom** vía Material Files (ver comandos exactos en `references/flauncher-setup.md`).
   - **Categories**: ordenar categorías (p. ej. poner las apps arriba), elegir vista Grid/Row y tamaño de tarjetas.
   - **Applications**: ocultar apps del sistema que no se pudieron deshabilitar por `SecurityException`.
6. **Preguntar al usuario por apps corporativas/propias a instalar** (con la herramienta de preguntas interactivas si está disponible, o en texto directo, tras colocar FLauncher y el fondo de pantalla): ofrecer instalar **una de estas dos apps, ambas, o ninguna**:
   - **DrillWayNeo TV Ligera** (`DrillWayNeo_TV-Ligera_0.4.0-rc.96_armv7.apk` · Drive ID `1Zu6he55DWMQWLaD14FEvtxUp1brU3mqa` · [link](https://drive.google.com/file/d/1Zu6he55DWMQWLaD14FEvtxUp1brU3mqa/view?usp=sharing))
   - **CamWayTV** (`CamWayTV-4.4-logo-nuevo-armeabi-v7a.apk` · Drive ID `1_asQ_z3tI0CWdnMb1pWOs-UV389Xxm_w` · [link](https://drive.google.com/file/d/1_asQ_z3tI0CWdnMb1pWOs-UV389Xxm_w/view?usp=sharing))
   Descargar la(s) elegida(s) desde Drive (ver comandos en `references/flauncher-setup.md`), instalar con `adb install -r` (sin `-g`) y agregarlas automáticamente a la lista de **apps protegidas** antes de la Fase 4.

**Importante**: si el TV está en uso real (p. ej. mostrando cámaras), avisar antes de lanzar `me.efesser.flauncher/.MainActivity` o enviar `HOME`, porque roba el primer plano a la app activa. Hacer screenshot después de cambios UI para verificar.

## Fase 4 — Candidatos y autorización

Esta es la fase que requiere **parada obligatoria**. Nunca borrar sin autorización explícita del usuario para cada grupo.

Presentar al usuario en una tabla:

```
| Paquete | Qué es | RAM que libera | Riesgo | Mi recomendación |
```

Agrupar por cajón (OEM bloat / telemetría / streaming no usado / accesorios inservibles en TV).

Hacer **al menos estas 4 preguntas** (con herramienta interactiva o en texto directo) antes de ejecutar:
1. ¿Usa antena TV por aire (DVB/ISDB/ATSC)? → define si mantener LiveTV / DtvKit / cltv.mal / AstroTV.
2. Confirmar la selección de apps de la Fase 2 (streaming como Netflix / Super / Prime / YouTube y apps de usuario) si quedó alguna sin definir, asegurando que todas las marcadas para conservar queden fuera de la lista de eliminación.
3. ¿Mantener "Find my remote" (buzzer del control), TalkBack (lector de pantalla), proveedores Calendar/Contactos?
4. ¿Nivel: `pm uninstall --user 0` (más agresivo, más reversible por `pm install-existing`) o `pm disable-user --user 0` (más conservador)?

Esperar las respuestas. **No ejecutar hasta tenerlas todas.**

## Fase 5 — Ejecución

Reglas duras (ver `references/safety-rules.md` para el detalle y el porqué):

- **Nunca tocar** paquetes `com.*.overlay.*`, `com.google.android.safetycenter.resources`, nada en `/apex/`, `com.android.systemui`, `com.android.vending`, `com.google.android.gms`, `com.google.android.webview`, `com.android.networkstack`, drivers de chipset (`com.droidlogic` base).
- `pm uninstall --user 0` no funciona en apps marcadas `persistent=true` (el proceso sigue vivo hasta el próximo reboot y muchas veces vuelve). Para esas, usar `pm disable-user --user 0`.
- Algunas apps privilegiadas del sistema rechazan `pm disable` con `SecurityException` (shell no puede). Para esas, ocultarlas desde la UI de FLauncher (⚙ → Applications → Hide, o manteniéndolas presionadas con OK).
- **Loguear cada acción** en `scratchpad/clean-smart-tv-<fecha>/uninstalled.txt` con el comando exacto para revertir.
- **Medir RAM antes y después** (`MemAvailable` de `/proc/meminfo`). Reportar el delta al usuario al final.
- **Monitorear Wi-Fi** después de cada tanda de 5-10 cambios (`ping` al TV). Si se cae, parar y esperar a que vuelva; nunca encadenar más cambios sobre un TV offline.

Al terminar:
- Resumen al usuario: cuántos paquetes fuera, RAM liberada, launcher activo, apps nuevas instaladas.
- Decir dónde quedó el log y cómo revertir cualquiera.
- Sugerir reboot para que los procesos persistentes deshabilitados terminen de morir y la RAM baje a su piso real.

## Patrones de interacción con el TV

- **Prefer usar `cmd package` sobre `pm`** cuando ambos funcionen; `cmd package` da errores más claros en Android 14.
- **Tomar screenshot después de cada cambio UI** (`screencap -p /sdcard/s.png` + `adb pull`). Mandarlo con `SendUserFile` cuando el usuario necesite ver lo que pasó; usar `Read` para leerlo nosotros mismos antes de seguir, especialmente si la navegación UI se complica.
- **Si hay que apagar el launcher viejo del sistema (`com.google.android.apps.tv.launcherx` y `com.google.android.tungsten.setupwraith`)**, hacerlo DESPUÉS de instalar FLauncher y fijarlo como home; si no, el TV queda sin launcher y se traba.
- **Nunca** hacer `reboot` del TV sin avisar al usuario; puede cortarle lo que esté haciendo (mirando una app, en una llamada, etc.).

## Sobre el idioma

Responder al usuario en el idioma que el usuario esté usando. El Daewoo original y la interacción original fueron en español; la skill está escrita en español porque el usuario escribe en español. Si un próximo usuario escribe en inglés o portugués, cambiar.
