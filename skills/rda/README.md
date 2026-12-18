# rda — Read · Design · Artifact

Skill para **pensar, diseñar y ver antes de escribir código**, manteniendo el contexto liviano y documentado en formato Obsidian dentro del propio proyecto.

## Problema que resuelve

- Evita que el agente modifique código directamente sin mostrarte primero qué opciones existen y cómo se vería cada una.
- Evita perder contexto cuando la conversación crece: persiste el mapa del proyecto, los diseños y las decisiones tomadas en `.rda/` (Markdown compatible con Obsidian, funcione o no tengas Obsidian instalado).
- En cambios de **UI/UX**, genera un **prototipo HTML interactivo autocontenido** con pestañas por opción y vista Desktop/Mobile para que elijas viendo, no imaginando.

## Cómo funciona

1. **Read (Lectura con economía de contexto):**
   - Busca `.rda/` en la raíz del proyecto. Si existe, lee primero `00-Home.md` para recuperar contexto sin releer todo el repo.
   - Si no existe, pregunta si querés inicializar la vault con un análisis general del proyecto.
   - Clasifica el pedido en escala **Macro** (proyecto nuevo, arquitectura, módulo grande) o **Micro** (bug de UI, componente, ajuste puntual).
2. **Design (Opciones antes de tocar código):**
   - **Nunca edita código de producción durante RDA.**
   - Presenta 1 o más opciones concretas con tradeoffs, archivos afectados, riesgo y recomendación.
3. **Artifact (Vault Obsidian + Prototipo HTML):**
   - Crea o actualiza la nota de diseño en `.rda/disenos/`.
   - Si involucra **UI/UX**, genera un HTML interactivo en `.rda/prototipos/<slug>.html` con pestañas por opción (A/B/C) y toggle Desktop/Mobile.
   - Cuando elegís una opción, **registra la decisión en la vault** y te pregunta si querés **implementar ahora**, **dejarlo documentado** o **pasarlo a `/dev`**.

## Uso

```
/rda <qué querés diseñar, mejorar o resolver>
```

Ejemplos:
- `/rda diseñar la arquitectura del módulo de facturación` (escala Macro)
- `/rda el modal de filtros se corta en móvil y es confuso` (escala Micro + UI/UX → genera prototipo HTML)
- `/rda inicializar análisis general del proyecto`

## Estructura que genera en tu proyecto

```text
.rda/
├── 00-Home.md                  # Índice (MOC), estado actual y decisiones recientes
├── 01-Analisis-Proyecto.md     # Mapa general del repo (si elegiste inicializar la vault)
├── disenos/
│   └── YYYY-MM-DD-<slug>.md    # Notas de diseño con opciones y decisión tomada
└── prototipos/
    └── YYYY-MM-DD-<slug>.html  # Prototipos HTML interactivos (solo para UI/UX)
```

> Tip: si no querés versionar `.rda/`, podés agregar `.rda/` a tu `.gitignore` (o commitearla si querés compartir el historial de decisiones con el equipo).

## Qué trae

- `skills/rda/SKILL.md` — flujo completo Read → Design → Artifact y reglas de economía de contexto.
- `skills/rda/references/plantillas.md` — plantillas Obsidian (`00-Home`, análisis general, diseño Macro, diseño Micro, bloque de decisión).
- `skills/rda/references/prototipo-html.md` — estructura estándar del prototipo HTML interactivo (pestañas A/B/C + vista Desktop/Mobile).
