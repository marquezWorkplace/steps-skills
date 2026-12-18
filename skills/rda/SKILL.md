---
name: rda
description: "Read-Design-Artifact (RDA): lee el proyecto cuidando el contexto, analiza a escala Macro o Micro, propone 1 o más opciones antes de tocar código, documenta todo en formato Obsidian dentro de `.rda/` y genera prototipos HTML interactivos cuando el cambio involucra UI/UX. Úsala siempre que el usuario escriba `/rda`, pida analizar opciones antes de programar, quiera ver cómo quedaría un cambio de UI/UX antes de implementarlo, pida diseñar una feature/arquitectura/fix sin tocar código todavía, o pida documentar un diseño en la vault del proyecto."
---

# /rda — Read · Design · Artifact

Esta skill existe para resolver dos problemas concretos:
1. **No saltar directo al código:** primero leer, pensar, proponer opciones y mostrar cómo se vería (con prototipo HTML si es UI/UX) antes de editar un solo archivo del proyecto.
2. **No quemar ni perder el contexto:** leer de forma quirúrgica y persistir el mapa del proyecto, los diseños y las decisiones en `.rda/` (Markdown estilo Obsidian, usable con o sin Obsidian instalado).

> **Regla de oro (freno estricto):** durante `/rda` **nunca modifiques código de producción**. Los únicos archivos que podés crear o editar son los de `.rda/` (notas `.md` y prototipos `.html`). Solo se toca código después de que el usuario elija una opción **y** te dé la orden explícita de implementar.

Plantillas obligatorias antes de escribir archivos:
- Notas Obsidian: `references/plantillas.md`
- Prototipos HTML (UI/UX): `references/prototipo-html.md`

---

## 0. Vault `.rda/` y economía de contexto

Antes de leer el repositorio entero, verificá si existe `.rda/` en la raíz del proyecto:

- **Si `.rda/` ya existe:**
  1. Leé primero `.rda/00-Home.md` (y `.rda/01-Analisis-Proyecto.md` si el pedido es Macro).
  2. Usá ese mapa para ir directo a los archivos relevantes, en lugar de escanear todo el repo.
- **Si `.rda/` NO existe:**
  Verificá primero si el proyecto ya tiene otra vault Obsidian (p. ej. `.obsidian/` o `docs/vault/`). Si la hay, preguntá si reutilizar esa ruta o crear `.rda/`. Si no hay ninguna, preguntá al usuario (con la herramienta de preguntas interactivas si tu entorno la ofrece, o en 2 líneas directas) antes de crear nada:
  1. **Inicializar `.rda/` con análisis general del proyecto** (`00-Home.md` + `01-Analisis-Proyecto.md`) y luego hacer el diseño pedido. *(Recomendado si es la primera vez en el repo.)*
  2. **Crear solo `.rda/00-Home.md` mínimo** y pasar directo al diseño actual (sin enlace a `01-Analisis-Proyecto`).
  *(Recordale en una línea que puede agregar `.rda/` a `.gitignore` si no quiere versionarla.)*

**Reglas para cuidar la ventana de contexto:**
- No leas archivos completos que no necesites; usá búsquedas dirigidas y rangos de líneas.
- En escala **Micro**, leé solo el módulo/componente afectado y sus vecinos inmediatos (estilos, tipos, tests del área).
- En escala **Macro**, si el repo es grande, delegá la exploración de carpetas a subagentes de solo lectura (si tu entorno los soporta) pidiendo resúmenes con rutas y líneas, para no llenar tu contexto con código crudo.
- En el chat, **no pegues el contenido entero de las notas `.md` ni del HTML**: dejá el detalle en `.rda/` y mostrale al usuario un resumen ejecutivo claro con enlaces a los archivos.

---

## 1. Read — Clasificar escala y leer lo justo

1. **Clasificá el pedido** y hacelo explícito al usuario:
   - **Escala Macro:** proyecto nuevo, rediseño de arquitectura, módulo completo, cambio transversal entre capas.
   - **Escala Micro:** bug puntual, fallo de UI/layout, refactor acotado, componente o pantalla concreta.
   - **Bandera UI/UX:** ¿involucra interfaz visual, layout, interacción, flujo de pantalla o componentes visibles? Si **sí**, el paso 3 **debe** incluir prototipo HTML.
2. **Leé según la escala:**
   - *Macro:* estructura de carpetas, stack/dependencias, puntos de entrada, contratos/modelos principales y restricciones existentes.
   - *Micro:* archivo(s) del problema, estilos/tema visual actual (colores, tipografía, tokens CSS/Tailwind para que el prototipo respete la estética real del proyecto), y punto exacto donde ocurre el fallo o mejora.
3. **Si hay ambigüedad que cambia el diseño:** hacé **2 a 3 preguntas concretas** con opción recomendada antes de diseñar. Si el pedido ya está claro, pasá directo a Design.

---

## 2. Design — Proponer opciones antes de actuar

Diseñá **1 a 3 opciones concretas** (o más si el problema realmente lo amerita; nunca inventes opciones de relleno):

- **En escala Micro** puede bastar **1 opción** si el fix es obvio y único, o **2–3 opciones** cuando hay distintos enfoques visuales o técnicos (ej. modal vs drawer vs inline).
- **En escala Macro** proponé al menos **2 opciones** con tradeoffs reales (ej. enfoque simple/directo vs enfoque modular/extensible), salvo que el usuario ya haya fijado la arquitectura.

Para cada opción definí:
- **Enfoque:** en qué consiste en 2–3 líneas.
- **Cómo se ve / cómo funciona:** flujo concreto (diagrama ASCII/Mermaid si ayuda; prototipo HTML si es UI/UX).
- **Pros y contras:** tradeoffs honestos (complejidad, mantenimiento, rendimiento, UX).
- **Alcance técnico:** qué archivos/módulos tocaría (sin tocarlos aún).
- **Recomendación:** indicá claramente cuál recomendás y por qué.

---

## 3. Artifact — Documentar en `.rda/` y prototipar

### 3.1 Nota de diseño (siempre)
Leé `references/plantillas.md` y creá `.rda/disenos/YYYY-MM-DD-<slug>.md` en formato Obsidian:
- Frontmatter YAML (`tags`, `escala: macro|micro`, `ui_ux: true|false`, `estado: propuesta`, `creado`, `decision: pendiente`).
- `[[wikilinks]]` a `[[00-Home]]`, `[[01-Analisis-Proyecto]]` (si existe) y diseños relacionados.
- Callouts Obsidian (`> [!info]`, `> [!tip]`, `> [!warning]`).
- Secciones acordes a la escala (Macro o Micro), tabla comparativa de opciones y sección final **«Decisión tomada»** en estado pendiente.

### 3.2 Prototipo HTML interactivo (obligatorio cuando `ui_ux: true`)
Leé `references/prototipo-html.md` (única fuente de reglas y esqueleto) y generá **un único archivo HTML autocontenido** en `.rda/prototipos/YYYY-MM-DD-<slug>.html`, enlazado desde la nota `.md` de diseño.

### 3.3 Actualizar el índice
Actualizá `.rda/00-Home.md` agregando el enlace `[[YYYY-MM-DD-<slug>]]` en la tabla de diseños activos (estado `propuesta`). Para que `00-Home.md` siga liviano con el tiempo, mantené allí solo los diseños activos (`propuesta`) y las últimas ~10 decisiones recientes; el historial completo queda en `.rda/disenos/`.

---

## 4. Presentación, registro de decisión y freno estricto

1. **Presentá al usuario un resumen corto:**
   - Escala detectada (`Macro` o `Micro`) y contexto leído.
   - Resumen de cada opción en 2–3 bullets + cuál recomendás.
   - Enlace/ruta a la nota en `.rda/disenos/...` y, si es UI/UX, la ruta al prototipo `.rda/prototipos/...html` para que lo abra en el navegador.
   - Preguntá qué opción elige (o si quiere iterar alguna).

2. **Iteración, descarte o elección:**
   - **Si el usuario pide iterar o ajustar una opción:** actualizá **en sitio** la misma nota `.md` y el mismo archivo `.html` (no crees copias duplicadas del mismo diseño).
   - **Si el usuario descarta la propuesta:** cambiá `estado: descartado` en el frontmatter de la nota y sacala de diseños activos en `.rda/00-Home.md`.
   - **Si el usuario elige una opción:**
     - Actualizá `.rda/disenos/YYYY-MM-DD-<slug>.md`:
       - Cambiá `estado: aprobado` y `decision: <Opción elegida>` en el frontmatter.
       - Completá la sección **«Decisión tomada»** con: opción elegida, fecha, motivo/ajustes del usuario, referencia a la pestaña del prototipo HTML (si aplica) y próximos pasos concretos.
     - Actualizá `.rda/00-Home.md`: sacá el diseño de activos (o pasalo a `aprobado`) y agregá una línea en «Decisiones recientes» (manteniendo las últimas ~10) para que futuras sesiones tengan el contexto inmediato.

3. **Freno estricto — preguntá cómo seguir:**
   Nunca empieces a programar por inercia tras registrar la decisión. Preguntá explícitamente:
   - **¿Implemento ahora esta opción?**
   - **¿Lo dejamos solo documentado en `.rda/` por ahora?**
   - **¿Lo pasamos a `/dev` para repartirlo en pistas en paralelo?** (especialmente útil en diseños Macro)
