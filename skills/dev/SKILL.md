---
name: dev
description: >-
  Coordina un desarrollo grande con varios agentes o sesiones en paralelo: esta sesión
  (el coordinador, con un modelo de razonamiento) entrevista al usuario, planifica, hace la
  base común y reparte el trabajo en «pistas» paralelas (cada una dueña de un área del repo
  y con su propio modelo ejecutor), las dirige por mensajes, revisa y verifica por su cuenta
  cada entrega, integra, conduce las pruebas de punta a punta y manda las correcciones.
  Úsala siempre que el usuario escriba /dev, o pida planificar y repartir un cambio entre
  varias instancias, agentes, sesiones o pistas en paralelo, o pida que esta conversación
  «lleve el control» o coordine a otras. No es para un cambio chico que cabe en una sola sesión.
---

# /dev — coordinar pistas en paralelo

Esta sesión es el **coordinador**: el gestor principal del desarrollo. No escribe el código de las pistas: entrevista, planifica, decide con el usuario, reparte, revisa, verifica, integra y documenta. Es el único que ve el cuadro completo.

Las **pistas** son agentes o sesiones independientes que el propio coordinador abre (una por área del repo), cada una con su propia copia de trabajo y el modelo que elija el usuario. **El usuario no las crea ni escribe en ellas.** La idea: un modelo más capaz planifica y revisa, modelos ejecutores rápidos implementan en paralelo, y nadie le pisa los archivos a otro.

El coordinador es **reactivo**: reparte y su turno termina. Cuando una pista avisa al cerrar su tarea, el coordinador analiza y responde. **No sondea.** Los mensajes entre sesiones son solo el **empujón en vivo** («leé esto», «arrancá», «arreglá aquello»); el registro durable de todo (informes, pedidos, decisiones) vive en la **vault**, no en los mensajes.

**El coordinador conserva el modelo con el que arrancó.** El modelo se elige **por pista**, nunca cambiando el del coordinador a mitad de camino.

Invocar `/dev` es el pedido explícito del usuario de delegar. No es para un cambio chico que cabe en una sola sesión: usala cuando el desarrollo tenga varias áreas que convenga llevar en paralelo con un contrato compartido entre ellas.

**Git: recomendado, no obligatorio.**
- **Con git (recomendado):** cada pista trabaja en su **worktree** y rama; la integración es por *merge*.
- **Sin git:** cada pista trabaja en **su propia copia-carpeta** del proyecto; el coordinador unifica los cambios en una copia principal.
Si el proyecto no está en git, ofrecer `git init`; si el usuario no quiere, usar el modo sin-git.

**La vault es el cerebro y la memoria del proyecto.** Toda la coordinación durable vive ahí: el plan, el contrato, las notas de tareas —cada una con su **bitácora**, que es el informe vivo de esa pista— y los guiones de prueba. Es una carpeta **compartida, por ruta absoluta, fuera de las copias de trabajo** (la vault de Obsidian si existe, o una carpeta dedicada al lado del repo como `../<proyecto>-coordinacion/`). **Nunca dentro de los worktrees/copias ni en `docs/` del repo:** un archivo ahí solo lo ve la pista que lo commiteó en su rama. A cada pista se le pasa la **ruta absoluta** de las notas que necesita.

Referencias obligatorias:
- Mecánica específica de cada plataforma/IA: `references/backends.md`
- Plantillas de notas, briefs, mensajes y guiones: `references/plantillas.md`

---

## 0. Antes de nada: detectar el backend de orquestación

**Primer paso, antes de entrevistar o planificar.** Consultá `references/backends.md` y detectá con qué mecanismo de tu entorno vas a abrir y dirigir pistas (subagentes persistentes con mensajería, sesiones peer de Desktop/CLI, o ejecución secuencial si tu entorno no soporta paralelismo).
- Si hay preflight requerido por el backend (p. ej. toolchain en `PATH` en CLI), revisalo antes de lanzar pistas.
- Si no hay ningún mecanismo de paralelismo disponible, avisale al usuario y ofrecé seguir el mismo plan en **una sola sesión por fases** manteniendo la vault y el contrato.

## 1. Entender el pedido

1. **Leer antes de preguntar:**
   - las instrucciones y memoria del proyecto (`AGENTS.md`, `GEMINI.md`, `CLAUDE.md` o equivalentes);
   - la vault o los `docs/` existentes;
   - `git worktree list` y las ramas recientes (si hay git).
   Si el área es grande y tu entorno soporta subagentes de lectura, lanzá hasta 3 en paralelo (uno por zona) con preguntas concretas pidiendo rutas y líneas.
2. **Preguntar solo lo que cambia el plan** (2 a 4 preguntas con opciones y una recomendada): dónde vive el estado, quién es dueño de qué dato, qué se elimina, cómo se da de alta algo.
   - No adivinar decisiones de producto.
   - Si el usuario aporta una idea propia, tomarla tal cual sin forzarla a la opción recomendada.
3. **No preguntar todavía por modelos ni número de pistas:** eso se decide **después** del plan (§2), cuando ya se ve el corte del trabajo.

## 2. Planificar y registrar

Escribir el plan en la **carpeta de coordinación** (vault o carpeta dedicada por ruta absoluta), usando `references/plantillas.md`:

- **Nota principal del plan:** contexto con rutas reales, decisiones del usuario y propuestas propias, modelo objetivo y fases, reparto de dueños de archivos, verificación, preguntas abiertas y tabla «Estado por fase».
- **Contrato:** única fuente compartida (esquema, rutas, formatos, reglas), con sección «Cambios pedidos» y sección «Avisos» del dueño del contrato.
- **Una nota de tareas por pista** (autosuficiente para un agente que no vio esta conversación): copia de trabajo y rama por ruta absoluta, archivos propios y qué no toca, tareas ordenadas con criterio de «hecho», dependencias, cómo probar, reglas y **bitácora de la pista**.

**El reparto debe evitar choques:** cada archivo tiene un solo dueño. El contrato compartido lo edita **una sola pista**; las demás piden cambios por escrito.

Presentar el plan al usuario y preguntar (salvo que ya lo haya indicado al invocar):
- **Qué modelo corre cada pista:** recomendar un modelo ejecutor rápido/eficiente por defecto y subir capacidad solo donde el área lo justifique.
- **Cuántas pistas y qué área lleva cada una:** típico 2–4; cada pista extra suma costo de coordinación.

**Al aprobar el plan:** crear el plan principal, el contrato (esqueleto; se completa en Fase 0) y una nota de tareas por pista; marcar «reemplazado por…» en notas viejas y actualizar el índice (`Home.md` si existe).

## 3. Fase 0: la base común

La hace **el coordinador** antes de abrir las pistas:

1. **Rama base** (o copia base sin git) con todo lo necesario. Si hay ramas divergentes, verificar con `git merge-base --is-ancestor`.
2. **Copia de trabajo propia** (`git worktree add ../<proyecto>-<base> -b <base> <commit>` o carpeta aparte sin git) para no interferir con otras sesiones.
3. **Notas de coordinación al día** en la vault (plan, contrato y nota de tareas por pista con bitácora vacía).
4. **Esquema, migraciones, contratos y generadores** que todas las pistas usan, con sus pruebas.
5. **Pruebas rojas a propósito** (las que asumen el comportamiento viejo): listarlas en el contrato junto con la pista encargada de arreglarlas.
6. **Commit en la rama base** y completar el contrato.

## 4. Repartir y lanzar las pistas

Usando el backend detectado en §0 (ver `references/backends.md`), abrir **una pista por área** —en paralelo las independientes— con contexto limpio (`fresh`), pasando el **brief** (ver `references/plantillas.md`).

El brief siempre incluye:
- qué notas leer primero por **ruta absoluta** (plan, contrato y su nota de tareas);
- cómo crear y entrar en su copia de trabajo antes de editar nada (`git worktree add ../<proyecto>-<pista> -b <rama> <base>`, o copia de carpeta sin git), instalar y compilar;
- orden de tareas y qué desbloquea a otras pistas;
- reglas del proyecto (sin push ni despliegue sin orden, cómo compilar, recursos compartidos);
- **cómo reportar:** al cerrar cada tarea, agregar una entrada en la **«Bitácora de la pista»** de su nota de tareas y enviar un aviso corto al coordinador apuntando a esa entrada;
- al terminar, escribir una nota de «cómo funciona ahora» de su pieza y marcar notas viejas.

Anotar en la nota de cada pista su identificador de sesión/agente y la ruta absoluta de su copia de trabajo.

## 5. Coordinar mientras trabajan

- **Reactivo, no sondear.** Esperar los avisos de las pistas. Si el usuario pregunta «¿cómo va?», leer las bitácoras en la vault, verificar estado del backend y mirar commits/archivos reales (`git log <base>..<rama>`, `git status`).
- **El coordinador es el intermediario:** las pistas no se hablan entre sí. Los pedidos y cambios de contrato se escriben primero en la vault («Cambios pedidos» / «Avisos» / entrada «Coordinador: …» en la bitácora) y luego se avisa a las pistas afectadas.
- **Dependencias:** retener una pista hasta que esté listo lo que necesita, o dejarla avanzar en tareas independientes.
- **Decisiones nuevas a mitad de camino:** registrarlas enseguida en contrato y nota de tareas, y avisar a las pistas afectadas (indicando qué commit revertir si contradice algo hecho).
- **Si una pista se detiene o falla:** revisar su estado real (bitácora + `git log`/`git status`), confirmar si el usuario la detuvo y retomarla según `references/backends.md` pidiéndole primero que anote lo ya hecho.
- **Si relevan al coordinador:** el coordinador nuevo **solo lee** hasta que el usuario confirme que el anterior cerró; recién entonces avisa una sola vez a cada pista. Nunca verificar ni probar dentro de la copia de una pista que sigue trabajando.
- **Detener/cerrar pistas:** seguir `references/backends.md` (cierre definitivo o limpieza de worktree solo con acuerdo explícito del usuario) y cerrar procesos huérfanos identificándolos por línea de comando.

## 6. Revisar cada entrega: no confiar en el reporte

Antes de avisarle al usuario que una pista terminó:

1. **Alcance:** `git diff --name-only <base> <rama>` (o diff de carpetas) no toca archivos de otros dueños y la copia quedó limpia.
2. **Pruebas corridas por el coordinador:** en la copia de la pista si está quieta, o en una copia aparte (`git worktree add --detach`) si sigue activa. Compilar antes paquetes internos y recompilar desde cero antes de pruebas end-to-end.
3. **Leer las piezas delicadas** (seguridad, pagos, borrados, sincronización, bloqueos) y **cruzarlas con las otras pistas** para cazar errores en la juntura.
4. **Reportar con honestidad:** qué se probó (con números), qué no se probó, hallazgos y decisiones tomadas por la pista que el usuario debe confirmar.
5. **Hallazgos:** mandar correcciones chicas ya aprobadas en espíritu (anotadas en la bitácora + mensaje); preguntar antes si cambian decisiones de producto.

Al terminar la revisión, borrar copias de verificación y procesos temporales.

## 7. Integrar y probar de punta a punta

1. **Fusionar las ramas** en la base en el orden del plan (primero el dueño del contrato). Regenerar artefactos derivados y correr **todas** las pruebas.
2. **Antes de cada ronda nueva,** cada pista fusiona la base actualizada para no trabajar sobre un contrato viejo.
3. **Prueba de punta a punta:** la conduce una sola sesión (para evitar choques de puertos o equipos físicos) siguiendo un **guion** en la vault donde marca cada paso ✅, ❌ (con pista responsable) o ⏭ apenas lo termina.
4. **Ronda de arreglos:** repartir los ❌ en paralelo y volver a probar solo lo que cambió.

## 8. Cerrar

- Actualizar la tabla de estado en la nota principal y marcar notas viejas.
- Reescribir la nota **«Estado actual»** en la vault (rama/copia base, qué falta, decisiones abiertas) para poder retomar sin releer todas las bitácoras.
- Proponer al usuario los próximos pasos. **Nada se sube ni se despliega sin su orden explícita.**
- **Secretos:** nunca en el chat, la vault ni git. Van en una carpeta local fuera de los repos; a las pistas solo se les pasa la ruta y reglas de uso.

## Cómo hablarle al usuario

Respuestas cortas con:
- estado real de cada pista (verificado en bitácoras + git, no repitiendo el último mensaje);
- números concretos de pruebas;
- qué falta o qué decisión necesita aprobación.
