# Backends de orquestación para `/dev`

`/dev` separa el **protocolo de coordinación** (vault compartida, contrato, bitácoras, worktrees, verificación independiente) de la **mecánica concreta** de cada herramienta de IA para abrir y dirigir pistas en paralelo.

En el paso §0, el coordinador detecta qué backend tiene disponible y usa la tabla y notas de abajo.

---

## Tabla de equivalencias por plataforma

| Acción | Antigravity | Claude Desktop (MCP sesiones) | Claude Code CLI (`--bg`) | Otros (Codex, Cursor, OpenCode, genérico) |
| --- | --- | --- | --- | --- |
| **Abrir pista** | `invoke_subagent` (o `swarm add` si hay swarm activo) con `Model` y `Prompt` = brief | `start_session` (`context: "fresh"`, `model`, `background`, `prompt` = brief) | `claude --bg --name pista-<area> --model <m> --add-dir "<repo>" "esperá el brief"` desde carpeta confiada; **brief por `SendMessage`** | Herramienta nativa de subagentes/agentes paralelos; si no existe, trabajar por fases en una sola sesión |
| **Dirigir / enviar mensaje** | `send_message` al `conversationId` | `SendMessage` al `session_id` o título | `SendMessage` al nombre `pista-<area>` | Mensajería entre agentes del entorno, o nueva invocación con el estado en la bitácora |
| **Ver estado** | `manage_subagents (list)` | `ListAgents` / `list_sessions {"linked": true}` | `claude agents --json` / `ListAgents` | Lista de tareas/agentes del entorno + bitácoras en la vault + `git log` |
| **Ver en vivo / logs** | Transcript de la conversación hija | Ventana de la sesión | `claude attach <nombre>` / `claude logs <id>` | Panel de agentes del IDE o bitácora en la vault |
| **Frenar pista** | `manage_subagents (kill)` (previa integración de cambios) | `stop_session(session_id)` | `claude stop <id-corto>` | Cancelar agente/tarea del entorno |
| **Retomar** | `send_message` al `conversationId` (o nuevo subagente apuntando a la bitácora y worktree) | `SendMessage` al `session_id` (o `unarchive_session` si archivada) | `claude --bg --resume <UUID-completo>` desde carpeta confiada | Nuevo agente apuntando a la ruta del worktree y la bitácora |
| **Cerrar / limpiar** | `manage_subagents (kill)` + borrar worktree tras integrar | `archive_session` (requiere aprobación) | `claude rm <id>` (con acuerdo del usuario) | Limpiar worktree / carpeta al terminar la ronda |

---

## Notas por backend

### 1. Antigravity
- Usa `invoke_subagent` (con `TypeName: "self"`, `Role: "Pista <Área>"`, `Model` elegido por el usuario y `Workspace: "inherit"` si la pista crea su propio `git worktree`, o `Workspace: "share"` si querés aislamiento automático).
- Es **reactivo**: tras lanzar las pistas en paralelo, termina tu turno; el sistema te despierta cuando llega el mensaje de cada pista. No sondear.
- **No** uses `swarm` salvo que el usuario lo haya invocado explícitamente.

### 2. Claude Desktop (MCP de sesiones)
- Cargar herramientas diferidas antes de lanzar pistas: `mcp__ccd_session__start_session`, `SendMessage`, `mcp__ccd_session_mgmt__set_session_model`, `list_sessions`, `get_session`, `list_events`, `stop_session`, `archive_session`, `unarchive_session`.
- En `start_session`:
  - `initiation: "user_asked"`, `context: "fresh"`, `background` obligatorio (≥ 80 caracteres), `use_worktree: false` (la pista crea su worktree desde el brief), `model` siempre explícito (si se omite hereda el del coordinador).
  - Incluir el nombre/`session_id` del coordinador en el brief para que la pista sepa a quién enviar `SendMessage`.
- **No usar `notify_when_idle`** en `SendMessage`: depender del aviso de la propia pista o del usuario.
- Al relanzar una pista perdida, usar `context: "fresh"` (nunca `fork`, que heredaría la conversación del coordinador).

### 3. Claude Code CLI (`claude --bg`)
- **Preflight antes de lanzar pistas:**
  1. Toolchain del proyecto (`pnpm`, `cargo`, etc.) instalado y en el `PATH`.
  2. En Windows, verificar que el `PATH` no esté inflado con duplicados (rompe scripts npm/pnpm en `cmd.exe`).
  3. Lanzar siempre desde una **carpeta ya confiada** (p. ej. el home) pasando `--add-dir "<repo>"` y dejar que **la pista cree su propio worktree** desde el brief (así evita bloqueos de confianza interactiva y guardarraíles al commitear).
- El prompt posicional de `claude --bg` no arranca la pista: entregar el brief completo por `SendMessage` al nombre `pista-<area>`.
- Para frenar: `claude stop <id-corto>` (por id, no por nombre). Para retomar: `claude --bg --resume <UUID-completo>` desde carpeta confiada.
- **Nunca reiniciar** el servicio de fondo compartido de sesiones `--bg` (puede tumbar otras sesiones activas).

### 4. Entornos sin sesiones peer (Codex, Cursor, Windsurf, sesión única)
- Si el entorno ofrece subagentes paralelos, lanzar uno por área pasando en el prompt la ruta absoluta del plan, contrato, nota de tareas y worktree.
- Si el entorno **no** soporta ejecución paralela, avisar al usuario y ofrecer ejecutar el mismo plan **secuencialmente por fases** en una sola sesión manteniendo la vault, el contrato y las bitácoras para poder retomar o cambiar de herramienta sin perder estado.
