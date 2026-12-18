# wifi-analyzer-24

Skill multiplataforma (**Windows + Linux**) para diagnosticar saturación, solapamiento de canales y malas configuraciones en redes **Wi-Fi 2.4 GHz**, basada en **NetworkWay**.

## Qué hace

1. **Escaneo local automático** según el sistema operativo:
   - **Windows:** ejecuta `scripts/scanner.ps1 -Once` usando `wlanapi.dll` nativo (lee IE 11 **QBSS Load** + clientes y IE 61 **HT Operation** 20/40 MHz `+`/`-`) con respaldo automático en `netsh` (ES/EN).
   - **Linux:** ejecuta `scripts/scanner_linux.py --once` (Python 3 stdlib, cero dependencias) intentando `iw dev <iface> scan` / `scan dump` (extrae QBSS y 40 MHz `+`/`-`), con respaldo automático sin root en `nmcli` y `iwlist`.
2. **Análisis de reportes remotos:** si un técnico corrió `Instalar_NetworkWay.bat` en otra PC y compartió el archivo `.json` o `.csv` exportado, la skill analiza ese archivo con los mismos criterios.
3. **Diagnóstico accionable:** calcula saturación ponderada para los canales no solapados **1, 6 y 11**, identifica infractores (APs en 40 MHz, canales intermedios, QBSS > 50–60%) y entrega recomendación clara para configurar el router.
4. **Dashboard visual opcional:** levanta el servidor local (`127.0.0.1:18424`) con `scripts/index.html` si el usuario quiere ver la gráfica de espectro en vivo en su navegador.

## Prerrequisitos

- **Windows:** PowerShell 5.1+ (incluido). En Windows 11, tener activos los *Servicios de ubicación* si `wlanapi.dll` devuelve error `5`.
- **Linux:** Python 3 (incluido en casi todas las distros) y al menos una utilidad Wi-Fi: `iw` (recomendado, con `sudo` o `CAP_NET_ADMIN` para escaneo activo), `nmcli` (sin root) o `iwlist`.

## Cómo usarla

- `/wifi-analyzer-24`
- "escanea el Wi-Fi 2.4 GHz y dime qué canal usar"
- "analiza por qué está lento el Wi-Fi aquí"
- "revisa este JSON/CSV de NetworkWay"
- "abre el dashboard del analizador Wi-Fi"
