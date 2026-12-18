# steps-skills

Marketplace propio de plugins para Claude Code.

## Agregarlo

```
/plugin marketplace add marquezWorkplace/steps-skills
```

Después, instalá el que quieras con `/plugin install <nombre>`.

## Plugins

| Plugin | Qué hace |
| --- | --- |
| [delegacion-por-modelo](plugins/delegacion-por-modelo) | Reparte trabajo entre modelos con subagentes: Sonnet ejecuta, Opus planifica y revisa |
| [dev](plugins/dev) | Coordina un desarrollo grande con varias conversaciones de Claude en paralelo: una sesión planifica y reparte en «pistas» (sesiones anidadas que ejecutan con Sonnet), revisa, integra y prueba de punta a punta. Para Claude Desktop |
| [clean-smart-tv](plugins/clean-smart-tv) | Limpia un Smart TV Android por ADB: inventario, FLauncher (FOSS) con config probada, tabla de bloatware/adware/telemetría OEM y ejecución con autorización explícita. Testeado en Daewoo AI Smart TV (Skyworth ODM, Android 14) |
| [rda](plugins/rda) | Read-Design-Artifact: analiza a escala Macro o Micro, propone opciones antes de tocar código, documenta en formato Obsidian en `.rda/` y genera prototipos HTML interactivos para UI/UX |
| [wifi-analyzer-24](plugins/wifi-analyzer-24) | Analizador Wi-Fi 2.4 GHz multiplataforma (Windows `wlanapi.dll`/`netsh` y Linux `iw`/`nmcli`/`iwlist`, o reportes JSON/CSV de NetworkWay): evalúa saturación en canales 1/6/11, detecta 40 MHz y QBSS, recomienda canal fijo en 20 MHz y ofrece dashboard visual |

## Agregar un plugin nuevo

1. Creá `plugins/<nombre>/` con su `.claude-plugin/plugin.json`.
2. Poné adentro lo que corresponda: `agents/`, `commands/`, `skills/`, `hooks/`.
3. Registralo en el array `plugins` de `.claude-plugin/marketplace.json`, con `source` apuntando a `./plugins/<nombre>`.
