# Guía de Prototipos HTML para /rda (UI/UX)

Cuando un diseño RDA tiene `ui_ux: true`, se genera **un solo archivo HTML autocontenido** en `.rda/prototipos/YYYY-MM-DD-<slug>.html`.

## Reglas obligatorias

1. **Autocontenido al 100%:** sin build, sin bundler, sin dependencias externas obligatorias (HTML + CSS + JS vanilla). Debe abrirse directo con doble clic en el navegador.
2. **Barra superior de comparación:**
   - Pestañas para cada opción (**Opción A**, **Opción B**, **Opción C**…).
   - Badge visual en la opción recomendada.
   - Botón toggle **Desktop / Mobile (390px)** para inspeccionar responsive. **Importante:** escribí las reglas responsive del prototipo con `@container (max-width: 480px)` (no `@media`), porque `.rda-viewport` usa `container-type: inline-size` y así el toggle Mobile dispara el layout móvil real sin depender del ancho de la ventana.
   - Botón opcional para mostrar/ocultar una barra de notas con los **pros/contras** de la opción activa.
3. **Estética fiel al proyecto:** extraer colores, tipografía, bordes y espaciados del proyecto real leído en la fase Read (usar variables CSS en `:root`). Solo inventar sistema visual si es un proyecto nuevo desde cero.
4. **Contenido realista + interactividad básica:** usar textos/datos reales del dominio (no «Lorem ipsum») y permitir probar las interacciones clave del diseño (abrir modal, cambiar filtro, hover, estados vacíos/error).

## Esqueleto base

Adaptá las variables `:root` al tema real del proyecto y reemplazá el contenido de cada `<section class="option-panel">`.

```html
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>RDA Prototipo — <Título del diseño></title>
  <style>
    :root {
      /* Shell del prototipador RDA */
      --rda-bar-bg: #111827;
      --rda-bar-fg: #f9fafb;
      --rda-bar-border: #374151;
      --rda-accent: #3b82f6;
      --rda-canvas-bg: #e5e7eb;

      /* Tokens del proyecto real (reemplazar según lo leído en Read) */
      --app-bg: #ffffff;
      --app-fg: #111827;
      --app-muted: #6b7280;
      --app-primary: #2563eb;
      --app-radius: 8px;
    }

    * { box-sizing: border-box; }
    body {
      margin: 0;
      font-family: system-ui, -apple-system, Segoe UI, Roboto, sans-serif;
      background: var(--rda-canvas-bg);
      color: var(--app-fg);
    }

    /* Barra superior fija */
    .rda-toolbar {
      position: sticky;
      top: 0;
      z-index: 1000;
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      padding: 10px 16px;
      background: var(--rda-bar-bg);
      color: var(--rda-bar-fg);
      border-bottom: 1px solid var(--rda-bar-border);
    }
    .rda-title { font-size: 14px; font-weight: 600; opacity: 0.9; }
    .rda-tabs, .rda-controls { display: flex; gap: 6px; flex-wrap: wrap; }
    .rda-btn {
      appearance: none;
      border: 1px solid var(--rda-bar-border);
      background: transparent;
      color: var(--rda-bar-fg);
      padding: 6px 12px;
      border-radius: 6px;
      font-size: 13px;
      cursor: pointer;
    }
    .rda-btn:hover { background: rgba(255,255,255,0.08); }
    .rda-btn.active {
      background: var(--rda-accent);
      border-color: var(--rda-accent);
      font-weight: 600;
    }
    .rda-badge {
      font-size: 11px;
      background: rgba(255,255,255,0.2);
      padding: 1px 6px;
      border-radius: 999px;
      margin-left: 6px;
    }

    /* Nota breve de la opción activa */
    .rda-summary {
      background: #1f2937;
      color: #e5e7eb;
      padding: 10px 16px;
      font-size: 13px;
      border-bottom: 1px solid var(--rda-bar-border);
    }
    .rda-summary.hidden { display: none; }

    /* Escenario Desktop / Mobile */
    .rda-stage {
      padding: 24px 16px;
      display: flex;
      justify-content: center;
    }
    .rda-viewport {
      container-type: inline-size;
      width: 100%;
      max-width: 1200px;
      min-height: 75vh;
      background: var(--app-bg);
      border-radius: 10px;
      box-shadow: 0 10px 30px rgba(0,0,0,0.12);
      overflow: hidden;
      transition: max-width 0.2s ease;
    }
    .rda-viewport.mobile {
      max-width: 390px;
      border: 8px solid #111827;
      border-radius: 28px;
    }

    .option-panel { display: none; padding: 24px; }
    .option-panel.active { display: block; }
  </style>
</head>
<body>
  <header class="rda-toolbar">
    <div class="rda-title">RDA · <Título del diseño></div>

    <nav class="rda-tabs" aria-label="Opciones de diseño">
      <button class="rda-btn active" data-option="a">
        Opción A <span class="rda-badge">Recomendada</span>
      </button>
      <button class="rda-btn" data-option="b">Opción B</button>
    </nav>

    <div class="rda-controls">
      <button class="rda-btn active" data-view="desktop">Desktop</button>
      <button class="rda-btn" data-view="mobile">Mobile (390px)</button>
      <button class="rda-btn active" id="toggle-notes">Notas</button>
    </div>
  </header>

  <div class="rda-summary" id="rda-summary"></div>

  <main class="rda-stage">
    <div class="rda-viewport" id="rda-viewport">
      <section class="option-panel active" data-panel="a"
        data-summary="Opción A (Recomendada): Pros — … | Contras — …">
        <!-- Prototipo interactivo de la Opción A -->
      </section>

      <section class="option-panel" data-panel="b"
        data-summary="Opción B: Pros — … | Contras — …">
        <!-- Prototipo interactivo de la Opción B -->
      </section>
    </div>
  </main>

  <script>
    const tabs = document.querySelectorAll('[data-option]');
    const panels = document.querySelectorAll('[data-panel]');
    const views = document.querySelectorAll('[data-view]');
    const viewport = document.getElementById('rda-viewport');
    const summary = document.getElementById('rda-summary');
    const toggleNotes = document.getElementById('toggle-notes');

    function selectOption(id) {
      tabs.forEach(t => t.classList.toggle('active', t.dataset.option === id));
      panels.forEach(p => {
        const isActive = p.dataset.panel === id;
        p.classList.toggle('active', isActive);
        if (isActive) summary.textContent = p.dataset.summary || '';
      });
    }

    tabs.forEach(t => t.addEventListener('click', () => selectOption(t.dataset.option)));
    views.forEach(v => v.addEventListener('click', () => {
      views.forEach(b => b.classList.toggle('active', b === v));
      viewport.classList.toggle('mobile', v.dataset.view === 'mobile');
    }));
    toggleNotes.addEventListener('click', () => {
      const hidden = summary.classList.toggle('hidden');
      toggleNotes.classList.toggle('active', !hidden);
    });

    if (tabs[0]) selectOption(tabs[0].dataset.option);
  </script>
</body>
</html>
```
