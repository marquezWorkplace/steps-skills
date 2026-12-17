# Plantillas Obsidian para /rda

Todas las notas viven dentro de `.rda/` en la raíz del proyecto. Usan Markdown compatible con Obsidian (frontmatter YAML, `[[wikilinks]]`, callouts `> [!info]`), pero se leen igual en cualquier editor sin tener Obsidian instalado.

Mantenerlas **concisas**: su función principal es ahorrar contexto a futuras sesiones.

---

## 1. `.rda/00-Home.md` (Índice / MOC)

```markdown
---
tags: [rda, home]
proyecto: <nombre-del-proyecto>
actualizado: <YYYY-MM-DD>
---

# <Nombre del proyecto> — Vault RDA

> [!info] Punto de entrada
> Leé esta nota primero antes de explorar el repositorio. *(Solo si existe: Mapa general: [[01-Analisis-Proyecto]].)*

## Estado actual
- **Stack:** <resumen en 1 línea>
- **Foco actual:** <qué se está construyendo o resolviendo>
- **Restricciones clave:** <1–3 reglas importantes del proyecto>

## Diseños activos
| Fecha | Diseño | Escala | UI/UX | Estado | Decisión |
| --- | --- | --- | --- | --- | --- |
| <YYYY-MM-DD> | [[YYYY-MM-DD-<slug>]] | macro / micro | sí / no | propuesta | pendiente |

## Decisiones recientes (últimas ~10; historial completo en `.rda/disenos/`)
- `<YYYY-MM-DD>` · [[YYYY-MM-DD-<slug>]] — **<Opción elegida>**: <resumen en 1 línea del porqué>.
```

---

## 2. `.rda/01-Analisis-Proyecto.md` (Análisis general inicial)

Se crea cuando el usuario elige inicializar la vault con un análisis general del proyecto.

```markdown
---
tags: [rda, arquitectura, analisis]
proyecto: <nombre-del-proyecto>
creado: <YYYY-MM-DD>
actualizado: <YYYY-MM-DD>
---

# Análisis general — <Nombre del proyecto>

> [!info] Índice
> Volver a [[00-Home]]. Este documento evita releer todo el repo en sesiones nuevas.

## 1. Propósito y stack
- **Qué hace:** <2–3 líneas>
- **Lenguajes / Frameworks:** <…>
- **Herramientas / Build / Tests:** <comandos reales>

## 2. Estructura del repositorio
| Carpeta / Archivo | Responsabilidad |
| --- | --- |
| `src/...` | <…> |

## 3. Flujo principal y datos
<diagrama corto en texto o Mermaid con las piezas clave>

## 4. Sistema visual / UI (si aplica)
- **Paleta / Tema:** <colores o archivo de tokens>
- **Tipografía y componentes:** <librería UI, CSS, Tailwind, etc.>

## 5. Deuda técnica y riesgos detectados
- <punto concreto con ruta de archivo>
```

---

## 3. `.rda/disenos/YYYY-MM-DD-<slug>.md` — Escala Macro

Usar para proyectos nuevos, arquitectura, módulos grandes o cambios transversales.

```markdown
---
tags: [rda, diseno, macro]
escala: macro
ui_ux: <true | false>
estado: propuesta
creado: <YYYY-MM-DD>
decision: pendiente
---

# <Título del diseño>

> [!info] Contexto
> Volver a [[00-Home]] *(si existe: · Mapa del proyecto: [[01-Analisis-Proyecto]])*
> Prototipo HTML (si aplica): [Abrir prototipo](../prototipos/YYYY-MM-DD-<slug>.html)

## Problema / Objetivo
<qué se quiere lograr, qué está mal hoy y qué restricciones importan>

## Contexto leído
- `ruta/archivo.ext` — <qué se encontró de relevante>

## Opciones evaluadas

### Opción A — <Nombre corto> *(Recomendada)*
- **Enfoque:** <2–3 líneas>
- **Arquitectura / Flujo:**
  <diagrama corto en texto o Mermaid>
- **Pros:** <…>
- **Contras:** <…>
- **Alcance técnico:** <módulos/archivos que crearía o tocaría>
- **Riesgo / Esfuerzo:** bajo / medio / alto

### Opción B — <Nombre corto>
- **Enfoque:** <…>
- **Arquitectura / Flujo:** <…>
- **Pros:** <…>
- **Contras:** <…>
- **Alcance técnico:** <…>
- **Riesgo / Esfuerzo:** bajo / medio / alto

## Comparativa rápida
| Criterio | Opción A | Opción B |
| --- | --- | --- |
| Complejidad | | |
| Mantenibilidad | | |
| Impacto en código actual | | |

## Recomendación
> [!tip] Recomendación: Opción <X>
> <por qué conviene esta opción sobre las demás en 2–3 líneas>

## Decisión tomada
- **Estado:** pendiente
- **Opción elegida:** —
- **Fecha:** —
- **Motivo / Ajustes del usuario:** —
- **Próximo paso acordado:** — *(implementar ahora / solo documentar / pasar a `/dev`)*
```

---

## 4. `.rda/disenos/YYYY-MM-DD-<slug>.md` — Escala Micro

Usar para bugs de UI, ajustes puntuales, componentes o refactors acotados. Más corta y directa.

```markdown
---
tags: [rda, diseno, micro]
escala: micro
ui_ux: <true | false>
estado: propuesta
creado: <YYYY-MM-DD>
decision: pendiente
---

# <Título corto del cambio o fix>

> [!info] Contexto
> Volver a [[00-Home]] · Archivo(s) afectado(s): `ruta/archivo.ext#L10-L40`
> Prototipo HTML (si aplica): [Abrir prototipo](../prototipos/YYYY-MM-DD-<slug>.html)

## Qué pasa hoy
<descripción concreta del fallo o mejora buscada>

## Opciones

### Opción A — <Nombre corto> *(Recomendada)*
- **Cómo queda:** <descripción visual o técnica en 2–3 líneas>
- **Pros / Contras:** <…>
- **Archivos a tocar:** `ruta/archivo.ext`

### Opción B — <Nombre corto>
- **Cómo queda:** <…>
- **Pros / Contras:** <…>
- **Archivos a tocar:** `ruta/archivo.ext`

## Decisión tomada
- **Estado:** pendiente
- **Opción elegida:** —
- **Fecha:** —
- **Motivo / Ajustes del usuario:** —
- **Prototipo elegido (si aplica):** —
- **Próximo paso acordado:** — *(implementar ahora / solo documentar / pasar a `/dev`)*
```
