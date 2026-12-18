# steps-skills

Colección de **Agent Skills** agnósticas de IA, siguiendo el estándar abierto (`skills/<nombre>/SKILL.md`), compatibles con **Antigravity, Claude Code, Codex CLI, Cursor, Windsurf, OpenCode** y cualquier agente que soporte Agent Skills.

## Instalación

### Con `skills` CLI (recomendado, multi-agente)

```bash
npx skills add marquezWorkplace/steps-skills
```

O instalando una skill puntual:

```bash
npx skills add marquezWorkplace/steps-skills --skill wifi-analyzer-24
```

### Instalación manual (clonar o copiar)

Copiá la carpeta de la skill desde `skills/<nombre>/` al directorio de skills de tu herramienta:

| Herramienta | Ruta global | Ruta por proyecto |
| --- | --- | --- |
| **Antigravity** | `~/.gemini/config/skills/<nombre>/` | `.agents/skills/<nombre>/` |
| **Claude Code** | `~/.claude/skills/<nombre>/` | `.claude/skills/<nombre>/` |
| **Codex CLI** | `~/.codex/skills/<nombre>/` | `.agents/skills/<nombre>/` |
| **Cursor / OpenCode / estándar** | `~/.agents/skills/<nombre>/` | `.agents/skills/<nombre>/` |

## Skills disponibles

| Skill | Qué hace |
| --- | --- |
| [dev](skills/dev) | Coordina desarrollos grandes con varios agentes o sesiones en paralelo: plan, contrato compartido, bitácoras en vault, worktrees, verificación independiente e integración end-to-end (con adaptadores en `references/backends.md` para Antigravity, Claude Desktop/CLI y otros) |
| [rda](skills/rda) | Read-Design-Artifact: analiza a escala Macro o Micro cuidando el contexto, propone opciones antes de tocar código, documenta en formato Obsidian en `.rda/` y genera prototipos HTML interactivos para UI/UX |
| [clean-smart-tv](skills/clean-smart-tv) | Limpia un Smart TV Android por ADB: inventario, FLauncher (FOSS) con config probada, tabla de bloatware/adware/telemetría OEM y ejecución con autorización explícita |
| [wifi-analyzer-24](skills/wifi-analyzer-24) | Analizador Wi-Fi 2.4 GHz multiplataforma (Windows `wlanapi.dll`/`netsh` y Linux `iw`/`nmcli`/`iwlist`, o reportes JSON/CSV de NetworkWay): evalúa saturación en canales 1/6/11, detecta 40 MHz y QBSS, recomienda canal fijo en 20 MHz y ofrece dashboard visual |

## Agregar una skill nueva

1. Creá `skills/<nombre>/SKILL.md` con frontmatter YAML (`name` y `description`).
2. Agregá opcionalmente `README.md`, `references/`, `scripts/` o `resources/` dentro de `skills/<nombre>/`.
3. Mantené el contenido **agnóstico de IA** (sin acoplar `SKILL.md` a nombres de modelos o herramientas de un solo proveedor; si hace falta, separá los adaptadores por plataforma en `references/`).
4. Sumala a la tabla de arriba en este `README.md`.
