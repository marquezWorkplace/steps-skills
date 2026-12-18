# dev

Skill agnóstica de IA para coordinar un desarrollo grande con **varias sesiones o agentes en paralelo**.

Esta sesión (el **coordinador**, corriendo en un modelo de razonamiento) entrevista, planifica, hace la base común y reparte el trabajo en **pistas** —agentes o sesiones independientes que el coordinador abre, cada una dueña de un área del repo y ejecutando con un modelo rápido/eficiente—. El coordinador las dirige por mensajes, revisa y verifica por su cuenta cada entrega, integra, conduce las pruebas de punta a punta y manda las correcciones.

La idea: un modelo capaz piensa y revisa, modelos ejecutores implementan en paralelo, y nadie le pisa los archivos a otro.

No es para un cambio chico que cabe en una sola sesión. Usala cuando el desarrollo tenga **varias áreas** que convenga llevar en paralelo con un contrato compartido entre ellas.

## Compatibilidad (multi-IA)

Funciona con cualquier agente que siga el estándar **Agent Skills** y soporte subagentes o sesiones paralelas (ver `references/backends.md`):
- **Antigravity** (`invoke_subagent` / `send_message` / `manage_subagents`)
- **Claude Desktop** (MCP de sesiones `start_session` / `SendMessage`)
- **Claude Code CLI** (`claude --bg` / `SendMessage`)
- **Codex, Cursor, OpenCode y otros:** usa el mecanismo nativo de subagentes o cae de forma ordenada a ejecución por fases en una sola sesión manteniendo la vault y el contrato.

## Prerrequisitos

- Una **vault de Obsidian** o carpeta de coordinación fuera del repo (`../<proyecto>-coordinacion/`): guarda el plan, el contrato, las notas de tareas con sus bitácoras y los guiones de prueba.
- **Git con worktrees** recomendado (incluye modo sin-git de primera clase).

## Cómo usarla

1. Arrancá con un modelo capaz como coordinador y escribí `/dev` (o pedí planificar y repartir el desarrollo en pistas en paralelo).
2. Respondé las preguntas clave de producto y revisá el plan + reparto de archivos.
3. Elegí cuántas pistas abrir (típico 2–4) y qué modelo corre cada una.
4. El coordinador arma la base común (Fase 0), abre las pistas y las dirige. Vos hablás solo con el coordinador.
5. El coordinador verifica cada entrega por su cuenta, integra, corre pruebas de punta a punta y te propone el cierre. **Nada se sube ni se despliega sin tu orden explícita.**

## Qué trae

- `SKILL.md` — protocolo completo en 8 fases (agnóstico de plataforma).
- `references/backends.md` — adaptadores concretos por herramienta (Antigravity, Claude Desktop, Claude CLI y genérico).
- `references/plantillas.md` — esqueletos de notas, contrato, briefs, mensajes, bitácoras y guiones.
