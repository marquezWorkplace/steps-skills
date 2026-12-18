---
name: wifi-analyzer-24
description: >-
  Analiza el espectro Wi-Fi 2.4 GHz en Windows (wlanapi.dll / netsh) y Linux (iw / nmcli / iwlist),
  o desde reportes JSON/CSV exportados de NetworkWay: evalúa saturación en canales 1, 6 y 11,
  detecta APs en 40 MHz, canales intermedios y sobrecarga QBSS, recomienda el mejor canal fijo en
  20 MHz con pasos de remediación y opcionalmente abre el dashboard visual en el navegador.
  Usala siempre que el usuario escriba /wifi-analyzer-24 o pida escanear el Wi-Fi, ver qué canal
  2.4 GHz está menos saturado, diagnosticar interferencia/microcortes/lentitud en 2.4 GHz,
  abrir el analizador de espectro Wi-Fi o analizar un reporte JSON/CSV de NetworkWay.
---

# /wifi-analyzer-24 — Analizador y diagnóstico Wi-Fi 2.4 GHz (Windows & Linux)

Skill de diagnóstico de campo para redes **Wi-Fi 2.4 GHz** (canales 1–14), 100% local y sin dependencias externas. Soporta **Windows**, **Linux** y análisis de **reportes JSON/CSV remotos** exportados desde NetworkWay.

## 1. Elegir modo de entrada

1. **Si el usuario pasó un archivo `.json` o `.csv` exportado de NetworkWay:** lee ese archivo directamente y pasa a la sección **3. Criterios de diagnóstico** (no hace falta escanear la PC local).
2. **Si el usuario quiere diagnóstico rápido en chat (por defecto):** ejecuta el scanner en modo *una sola captura* según el SO.
3. **Si el usuario pide abrir el dashboard visual / gráfica de espectro:** ejecuta el servidor local (sección **4. Dashboard visual**).

## 2. Ejecutar el scanner local

Los scripts viven junto a esta skill en `./scripts/`. Usa la ruta absoluta del directorio donde reside este `SKILL.md`.

### En Windows (PowerShell)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<SKILL_DIR>\scripts\scanner.ps1" -Once
```

- **Motor principal:** `wlanapi.dll` (P/Invoke). Extrae RSSI real (dBm), canal, ancho (`20 MHz`, `40 MHz (+)`, `40 MHz (-)` desde IE 61 HT Operation), uso del AP (`qbss` % y `stations` desde IE 11 QBSS Load) y PHY.
- **Respaldo automático:** `netsh wlan show networks mode=bssid` (Windows ES/EN).
- **Si devuelve `error` con código `5`:** en Windows 11 el usuario debe activar *Configuración → Privacidad y seguridad → Ubicación* (Servicios de ubicación y permitir acceso a apps de escritorio).
- **Si devuelve error por sandbox:** reintenta con permisos elevados / fuera del sandbox si el entorno restringe `wlanapi.dll`.

### En Linux (Python 3 stdlib)

```bash
python3 "<SKILL_DIR>/scripts/scanner_linux.py" --once
```

- **Orden de motores automático:**
  1. `iw dev <iface> scan` (o `scan dump` si no hay permisos para disparar escaneo activo): extrae RSSI (dBm), ancho 40 MHz (`+`/`-`) y **BSS Load (`qbss` % y `stations`)**.
  2. `nmcli` (sin necesidad de `sudo`, disponible en la mayoría de distros con NetworkManager).
  3. `iwlist` (respaldo legacy).
- Si `iw` falla por permisos y `nmcli` no está disponible, sugiere al usuario ejecutar `sudo iw dev <iface> scan` o darle `CAP_NET_ADMIN`.

### Contrato JSON común (Windows y Linux)

Ambos scripts devuelven exactamente la misma estructura:

```json
{
  "timestamp": "2026-01-01 12:00:00",
  "hostname": "PC-CAMPO",
  "engine": "wlanapi.dll | netsh (respaldo) | iw | iw (dump) | nmcli | iwlist",
  "iface": "Intel(R) Wi-Fi 6 / wlan0",
  "error": "",
  "ignored5Ghz": 4,
  "networks": [
    {
      "ssid": "MI_RED",
      "bssid": "AA:BB:CC:DD:EE:FF",
      "rssi": -54,
      "linkQuality": 88,
      "channel": 6,
      "freqMhz": 2437,
      "width": 20,
      "widthDetail": "20 MHz",
      "qbss": 42,
      "stations": 7,
      "phy": "Wi-Fi 4 (n)",
      "band": "2.4 GHz"
    }
  ]
}
```

## 3. Criterios de diagnóstico y reporte

Con la lista de `networks`, calcula y presenta un reporte claro y accionable:

### A. Evaluación de canales no solapados (1, 6 y 11)

Para cada canal objetivo `targetCh` en `[1, 6, 11]` (rango `[targetCh - 2, targetCh + 2]`):
- **Rango ocupado por cada red `n`:**
  - `20 MHz`: `[ch - 2.1, ch + 2.1]`
  - `40 MHz (+)`: `[ch - 2.1, ch + 6.1]`
  - `40 MHz (-)`: `[ch - 6.1, ch + 2.1]`
  - `40 MHz` sin dirección: `[ch - 4.1, ch + 4.1]`
- **Solapamiento:** `overlap = min(targetRight, nRight) - max(targetLeft, nLeft)`. Si `overlap > 0.2`:
  - `strength = clamp((rssi + 95) / 55, 0.05, 1.0)`
  - Co-canal (`n.channel == targetCh`): suma `strength * 38` (y si además es `40 MHz`, penaliza también su solapamiento).
  - Adyacente (`n.channel != targetCh`): suma `strength * min(1, overlap / 4) * 44` (el solapamiento adyacente es más destructivo que el co-canal limpio).
- **Clasificación del porcentaje (0–100%):**
  - `0–35%`: **Limpio**
  - `36–65%`: **Moderado**
  - `66–100%`: **Saturado**

### B. Alertas clave a señalar

- **Redes en 40 MHz en 2.4 GHz:** siempre marcarlas como problema crítico (destruyen al menos dos de los tres canales principales).
- **Canales intermedios** (2–5, 7–10, 12–13): generan interferencia adyacente sin CSMA/CA limpio.
- **QBSS > 50–60%:** canal colapsado por tiempo aire aunque el RSSI sea fuerte (ej. `-50 dBm`).
- **Radios 802.11b activos:** degradan toda la celda por transmisiones a baja tasa.
- **Saturación general (1, 6 y 11 todos > 65%):** además de recomendar el menos malo en 20 MHz, recomendar bajar potencia TX en despliegues multi-AP, eliminar repetidores inalámbricos, cablear equipos fijos y separar fallas Wi-Fi vs ISP (`ping -t <gateway>` vs `ping -t 8.8.8.8`).

### C. Formato de salida en chat

Entrega siempre en este orden:
1. **Resumen ejecutivo (3–4 líneas):** adaptador/motor usado, total de redes 2.4 GHz (y 5/6 GHz ignoradas), y **canal recomendado (1, 6 u 11 en 20 MHz)**.
2. **Tabla comparativa de canales 1 / 6 / 11:** saturación %, estado, redes co-canal, solapamiento adyacente y si le pega algún AP en 40 MHz.
3. **Top infractores / alertas:** lista breve de redes en 40 MHz, canales intermedios con señal fuerte (`>= -75 dBm`) o QBSS alto (`>= 50%`).
4. **Acciones concretas:** pasos breves para corregir el problema detectado (solo los relevantes al escenario encontrado).

## 4. Dashboard visual interactivo (opcional)

Solo si el usuario pide ver el gráfico de espectro en el navegador:

- **Windows:**
  ```powershell
  powershell -NoProfile -ExecutionPolicy Bypass -File "<SKILL_DIR>\scripts\scanner.ps1" -Port 18424
  ```
- **Linux:**
  ```bash
  python3 "<SKILL_DIR>/scripts/scanner_linux.py" --serve --port 18424
  ```

Ambos sirven `./scripts/index.html` en `http://127.0.0.1:18424/`. En Windows dentro de entornos sandboxed, avisa al usuario si el servidor debe lanzarse fuera del sandbox para ser accesible desde su navegador.
