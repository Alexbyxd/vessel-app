# Faro Pastel · Splash (pantalla de espera + faro animado + marea + motion)

Rediseño del **Splash** (`lib/features/splash/**`) dentro del sistema **Faro Pastel** (`DESIGN.md` +
`design/system.md`): la pantalla de espera de Sam con el faro (`CustomLoader` de anillo 270° + haz ±17° +
lámpara), el squircle `mgc_lighthouse_line`, `Vessel`, hairline degradado, eyebrow `BITÁCORA & CONTROL DE
NAVEGACIÓN`, subtítulo `Tu tesorería, tu diario y tu agenda, en puerto seguro.`, barra de progreso con
`Preparando tu puerto…`, footer de vidrio `100% Local-First` + `Rumbo sereno · 34° 36′ S, 58° 22′ W`, las olas
`SplashSeaPainter` y toda la capa de animación (entrada escalonada 1300 ms, arco, haz, lámpara, olas 18 s, barra
1800 ms, salida a `/onboarding` o `/home` tras 2800 ms). La implementación en Flutter es la tanda siguiente y no
arranca sin aprobación del mockup.

Contexto de tokens: hoy `splash_screen.dart` (561 líneas) y `lib/shared/ui/custom_loader.dart` usan **100 %** la
API legacy (`AppColors`, `AppTypography`, `AppRadii.standard`, `AppGlass.standard`, `AppShadows.standard`,
`AppSystemUi` de `lib/shared/ui/tokens.dart` / `app_system_ui.dart`); **cero** `FaroColors`/`FaroText`/`FaroMotion`
y cero hex hardcodeados. `custom_loader.dart` es compartido (podría usarse fuera de splash) y la implementación
solo lo toca si hace falta para Faro, sin romper su API/semantics.

## Specs

- **S1 — Slug nuevo.** Los artboards viven en `design/sam-splash-faro/` con `design.json`; no pisa ningún otro
  `sam-*`. La implementación Flutter queda fuera de esta tanda.
- **S2 — Faro Pastel, solo tokens.** Solo valores de `design/system.md`: crema `#FCFEE8`, `paper`, `ink`, `muted`,
  `surfaceContainer*`, `purple*`, `lavender*`, `peach`, `orange*`, `pink*`, `rose`, `green`, `mint*`, `butter*`,
  `apricot*`, `spark`, `face-ink`, `paper-warm`/`paper-pill` y sus alfas. Vidrio solo en capas flotantes (pill del
  footer); cero `AppColors`/Soft Tock, cero hex nuevos, 0 URLs externas (SVG/CSS inline).
- **S3 — Inventario completo del feature.** El mockup cubre TODO `lib/features/splash/**` y su `CustomLoader`:
  fondo con washes radiales, olas inferiores de 3 capas (`SplashSeaPainter`), loader de 232 px (anillo 270° con
  arco degradado, haz del faro ±17°, lámpara con núcleo), squircle 152 px con `mgc_lighthouse_line` 86, título
  `Vessel` (`displayScore`), hairline degradado 184×2, eyebrow, subtítulo, grupo de progreso (barra 156×4 con
  segmento deslizante + `Preparando tu puerto…`), pill de vidrio del footer con lock + `100% Local-First`,
  coordenadas `Rumbo sereno · 34° 36′ S, 58° 22′ W`.
- **S4 — Copy literal.** Textos exactos de `lib/features/splash/**` y `custom_loader.dart`: `Vessel` (header),
  `BITÁCORA & CONTROL DE NAVEGACIÓN`, `Tu tesorería, tu diario y tu agenda, en puerto seguro.`,
  `Preparando tu puerto…`, `100% Local-First`, `Rumbo sereno · 34° 36′ S, 58° 22′ W`; semánticas
  `Cargando tu bitácora` (barra) y `Cargando` (loader).
- **S5 — Datos reales del dominio.** Bootstrap real: `_startNavigationTimer()` espera **2800 ms** y luego lee
  `dbProvider.userProfileDao.getUserProfile()` → `context.go('/onboarding')` si es null o `context.go('/home')`
  si hay perfil; `initialLocation: '/splash'`; sin view model. Muestra anclada en **domingo 20 de diciembre de
  2026**: `Vessel`, coordenadas `34° 36′ S, 58° 22′ W`, `34°` de rumbo sereno; la espera es de 2.8 s (la barra
  avanza en loop de 1800 ms). Nada de lorem ipsum.
- **S6 — Iconografía generosa.** MingCute real del feature: `mgc_lighthouse_line` (86 en el squircle del hero) y
  el candado del footer (`lock`), más estrellas `spark`, gaviotas/olas y la rosa de los vientos como ornamento
  inline en tokens. Cada texto de estado lleva su icono/indicador dentro de un squircle o pill tonal.
- **S7 — Acento y color.** Acento `purple`/`purple-deep`/`lavender-deep` en el faro (squircle degradado y haz), mar
  inferior en `lavender`/`mint`/`purple-tint`, washes `lavender`/`peach`/`butter`; `spark` en destellos; pill de
  vidrio del footer clara; contraste AA en todos los textos.
- **S8 — A11y y estados.** Landmarks (`header`/`main`/`footer`), **un solo** `Semantics(header: true)` en
  `Vessel`, barra de progreso con `role="progressbar"` + `aria-valuetext` `Cargando tu bitácora`, loader con
  `aria-label="Cargando"`, `aria-live` en `Preparando tu puerto…`, `:focus-visible`, targets ≥ 44 px (la pantalla
  no tiene controles táctiles: es espera), `prefers-reduced-motion: reduce` con pose estática (arco 62 %, haz 0°,
  entradas completas, olas quietas, barra al 62 %).
- **S9 — Aprobación antes de implementar.** Abrir el canvas con `gentle_design` y reportar la URL; iterar los
  comentarios del usuario hasta aprobación. Recién entonces se toca `lib/features/splash/view/splash_screen.dart`
  (y `lib/shared/ui/custom_loader.dart` solo si corresponde) y sus tests.
- **S10 — Capa de animación completa.** Cada gesto del feature documentado y demostrado en las láminas de motion:
  entrada escalonada de 4 bloques (`_FadeInUp` 1300 ms con intervalos de 180 ms y `pageCurve`), hairline con
  barrido, arco del loader 1400 ms, haz ±17° 2800 ms (idasa y vuelta), lámpara latiendo, squircle con flote, olas
  de 18 s en 3 capas, destellos, barra de progreso 1800 ms (ida y vuelta) con segmento deslizante, `Preparando tu
  puerto…` con puntos, salida a `/onboarding` o `/home` tras 2800 ms, pausa/reanudación de ciclo de vida y
  reduced motion.
- **S11 — Recetas del sistema, no animaciones inventadas.** Solo tokens de `design/system.md` (`press` 140 ms,
  `state` 180 ms, `page` 420 ms, `sheet` 420 ms, `sheet-close` 260 ms, `bounce` 420 ms, `spring` 520 ms, shimmer
  1400 ms, sheen 1500 ms, latido 1000 ms, `bars`/`ring` 700 ms; totales de coreografía 1600/1800/2400 ms) y los
  bucles largos en segundos (`s`: haz 2.8 s, olas 18 s, arco/flote). Su tabla nueva «Motion · Splash» en
  `design/system.md` y `design/motion_audit.py` suma `sam-splash-faro` a sus directorios.
- **S12 — Verificación del mockup.** Capturas headless de los artboards a su medida declarada, auditoría de tokens
  contra `design/system.md` (0 hex faltantes), `design/motion_audit.py` en verde, cada lámina de motion 430×932 con
  botón `Reproducir`, `spec-row`, `prefers-reduced-motion: reduce` y `:focus-visible`, 0 URLs externas. Resultado
  registrado en el Log.

- **S13 — Gate.** `flutter analyze` sin issues y `flutter test --concurrency=1` verde (los 326 tests
  actuales; `test/features/splash/splash_screen_test.dart` migra sus expectativas al Splash Faro;
  `test/features/splash/custom_loader_test.dart` sigue verde sin tocar `lib/shared/ui/custom_loader.dart`).
- **S14 — Migración de tokens.** `lib/features/splash/**` sin `AppColors`, `AppTypography`, `AppRadii`,
  `AppShadows`, `AppGlass`, `AppMotion` ni imports de `lib/shared/ui/tokens.dart`; solo `FaroColors`, `FaroText`,
  `FaroRadii`, `FaroSpacing`, `FaroGlass`, `FaroMotion`, `FaroShadows` (alfas con `withValues(alpha:)`) y cero hex
  en la pantalla. Primitivas locales nuevas en `lib/features/splash/view/widgets/faro_splash_primitives.dart`
  (porthole 248 con escena marina, barra de marea 188×16, olas Faro, washes, pill de vidrio). `lib/shared/ui/**`
  no se toca (`custom_loader.dart` queda como está; ya no es el héroe del Splash).
- **S15 — Copy y comportamiento intactos.** Todo literal de S4 sigue presente; `_startNavigationTimer()` con
  `Future.delayed(2800 ms)` y la lectura de `userProfileDao.getUserProfile()` → `context.go('/onboarding')` o
  `context.go('/home')`; `AppSystemUi`/status bar transparente; sin controles táctiles.
- **S16 — Fidelidad al mockup aprobado (ronda 1 + ronda 2).** `design/sam-splash-faro/01-splash-principal.html`
  (porthole 248 con marco bronce y escena marina, `Vessel`, hairline, eyebrow, subtítulo, **barra de marea
  188×16**, `Preparando tu puerto…`, olas de 3 capas, pill `100% Local-First`, coordenadas),
  `02-splash-faro-y-marea.html` (anatomía), `03-estados-navegacion.html` (pose reduced, espera 2800 ms, salida) y
  las láminas `04`–`08` son el contrato visual.
- **S17 — Motion.** Implementar con `FaroMotion` las filas de «Motion · Splash» en `design/system.md`: entrada
  escalonada (4 bloques, intervalos 180 ms, coreografía 1600 ms), sheen 1500 ms del hairline y `Vessel`, porthole
  con haz barriendo 360° (16 s en segundos), marea 7 s, velero 2500 ms, linterna 1000 ms, arco de progreso 270° en
  1400 ms (62 % en reduced motion), flote del emblema, destellos, olas 18 s, barra de marea con reflujo 1800 ms,
  puntos de `Preparando tu puerto…` 1000 ms, pill del footer, salida a 2800 ms (porthole 1 → 1.18 + fade `page`
  420 ms), pausa/reanudación con el ciclo de vida sin salto. Todo respeta `MediaQuery.disableAnimations` con la
  pose estática (haz 0°, marea en su nivel, arco/barra 62 %, olas quietas, entradas completas), nada en opacidad 0.
- **S18 — A11y.** Un único `Semantics(header: true)` en `Vessel`; loader con `role="img"`/`aria-label="Cargando"`;
  barra con `role="progressbar"` + `Cargando tu bitácora`; `Preparando tu puerto…` en `aria-live`; la pantalla no
  tiene controles táctiles.

## Tasks

- T1 — Inventariar Splash (pantalla, `CustomLoader`, `SplashSeaPainter`, router, animaciones, tokens, tests). —
  hecho (gentle-ai-explore)
- T2 — `design/sam-splash-faro/01-splash-principal.html` (pantalla final 430×932). — hecho
- T3 — `design/sam-splash-faro/02-splash-faro-y-marea.html` (anatomía del faro, olas, hairline y footer, 430×932). — hecho
- T4 — `design/sam-splash-faro/03-estados-navegacion.html` (reduced motion, salida a `/onboarding` y a `/home`,
  1354×964, 3 frames 430×932). — hecho
- T5 — `design/sam-splash-faro/04-motion-entrada.html` + `05-motion-faro.html`. — hecho
- T6 — `design/sam-splash-faro/06-motion-marea-progreso.html` + `07-motion-salida.html`. — hecho
- T7 — `design/sam-splash-faro/08-motion-reduced-vida.html`. — hecho
- T8 — `design/sam-splash-faro/design.json` + tabla «Motion · Splash» en `design/system.md` +
  `design/motion_audit.py` con `sam-splash-faro`. (padre) — hecho
- T9 — Verificar los artboards (capturas headless, tokens, reduced motion, focus-visible) y abrir el canvas con
  `gentle_design`. (padre) — hecho
- T10 — Implementar `lib/features/splash/view/splash_screen.dart` +
  `lib/features/splash/view/widgets/faro_splash_primitives.dart` + migrar
  `test/features/splash/splash_screen_test.dart`. (S13–S18) — hecho (`2d9c19b`)
- T11 — Gate completo (`flutter analyze`, `flutter test --concurrency=1`) y verificación de tokens/legacy. (padre) — hecho: `flutter analyze` → No issues found! (2.7 s); `flutter test --concurrency=1` → 326 tests verdes; 0 tokens legacy, 0 `Color(0x` y 0 import de `shared/ui/tokens.dart` en `lib/features/splash/view/**`.

## Log

- **L1 (pedido, literal).** «si» (a la propuesta de arrancar Splash con el mismo proceso: inventario → ODD →
  artboards → canvas y comentarios → implementación → PR).
- **L2 (contexto).** Repo en `master` (`3aa37a5`, PR #14 de Onboarding mergeado, 326 tests verdes). Sistema Faro
  Pastel en `design/system.md`; `design/motion_audit.py` valida `sam-enfoque-faro`, `sam-diario-faro`,
  `sam-agenda-faro`, `sam-ajustes-faro` y `sam-onboarding-faro` (30 láminas). Splash es la **última pantalla** del
  rediseño; después queda el avatar pixel-art + gamificación parked en `odd/tasks/avatar-gamificacion.md`.
- **L3 (inventario T1).** `lib/features/splash/view/splash_screen.dart` (561 líneas): `ConsumerStatefulWidget` con
  `TickerProviderStateMixin`; `_CanvasWashes` (5 radiales), `SplashSeaPainter` (3 olas, alto 132), hero 232
  (`CustomLoader`) + squircle 152 (`mgc_lighthouse_line` 86), `Vessel` (`displayScore` 40), hairline 184×2,
  eyebrow `BITÁCORA & CONTROL DE NAVEGACIÓN`, subtítulo `Tu tesorería, tu diario y tu agenda, en puerto seguro.`,
  barra 156×4 con segmento deslizante (68.64 de 156) + `Preparando tu puerto…`, footer `_GlassPill` (34 de alto,
  blur 26) con lock + `100% Local-First` y `Rumbo sereno · 34° 36′ S, 58° 22′ W`; `_startNavigationTimer()` espera
  **2800 ms** y lee `userProfileDao.getUserProfile()` → `/onboarding` o `/home`; `AppSystemUi` + `Scaffold`
  `extendBody`. Animaciones: `_waveController` 18 s repeat, `_progressController` 1800 ms reverse, `_entrance`
  1300 ms con 4 `_FadeInUp` (intervalos 180 ms, 600 ms por bloque, `pageCurve`); `CustomLoader` con arco 1400 ms
  repeat y haz 2800 ms reverse ±17°. Reduced motion: todo quieto, arco 0.62, haz 0°, barra 62 %. Tokens: 100 %
  legacy `App*`; 0 Faro; 0 hex. Tests: `splash_screen_test.dart` (4: textos/semánticas/header único/loader 232/
  status bar transparente; reduced motion opacidad 1 + arco 0.62 + haz 0; 2800 ms → `/onboarding` sin perfil;
  2800 ms → `/home` con perfil) y `custom_loader_test.dart` (4: semántica `Cargando`; label custom y size 232;
  reduced motion 0.62/0; colores del painter ∈ `AppColors.all.values`).
- **L4 (entrega de los 8 artboards).** Escritos en `design/sam-splash-faro/`: `01-splash-principal.html` (430×932),
  `02-splash-faro-y-marea.html` (430×932, anatomía con call-outs: 232 px, radio 48, arco 270°, haz ±17°, 1400 ms,
  2.8 s, núcleo 1000 ms, olas 132 px, hairline 184×2, barra 68.64 px / 44 %), `03-estados-navegacion.html`
  (1354×964: reduced motion, espera 2800 ms con `/onboarding` y `/home`, salida del faro 1 → 1.18) y las cinco
  láminas `04`–`08` (430×932). `design/system.md` suma «Motion · Splash» (13 gestos); `design/motion_audit.py`
  valida `sam-splash-faro` (exit 0, 35 láminas verdes). `design.json` con títulos, tradeoffs y medidas reales.
  Verificación global: 8/8 boards con hex solo del sistema, 0 URLs externas, duraciones del set permitido, `lang="es"`,
  `prefers-reduced-motion` y `:focus-visible`, landmarks `header`/`main`; capturas headless a la medida declarada
  (430×932 / 1354×964). Desvíos aceptados: `04`/`05` evitan `url(#id)` (degradado del arco con conic-gradient + mask
  CSS) porque el regex del audit rechaza `url(`; los retardos de 600 ms por bloque se calculan con tokens de
  stagger; `01` no muestra la fecha ancla porque el copy original del Splash no la incluye; `02` sí usa `url(#…)`
  internos (no es lámina de motion, no pasa por ese regex).
- **L5 (ronda 1 de comentarios del canvas, 1/1 resuelto).** Comentario `fplryify` sobre el emblema héroe de
  `01-splash-principal.html` («se ve re simple cambialo a otro diseño»). Se reemplazó el `loader-svg` 232 (anillo
  270° + haz ±17° + squircle 152 con `mgc_lighthouse_line`) por una **ventana de puerto (porthole) de 248 px** con
  marco de bronce `apricot`/`orange-deep` y 12 remaches, que enmarca una escena marina SVG inline: cielo en bandas
  `purple-tint`→`lavender`→`pink`→`peach`, luna con halo, 5 estrellas `spark`, 3 gaviotas, rosa de los vientos,
  islote rocoso con faro ilustrado (franjas `butter`/`paper`, linterna `spark`, techo `pink`/`rose`), velero con
  vela `lavender`, y 3 capas de olas (`purple-tint`/`lavStream`/`mint`). Motion del emblema: **haz barriendo 360°**
  (16 s en `s`), **marea** con vaivén (7 s), velero con cabeceo (2500 ms), linterna latiendo (1000 ms), **arco de
  progreso de 270°** en el marco (1400 ms, 62 % en reduced motion) y **placa de bronce** con `mgc_lighthouse_line`
  (18 px). Se conservan `role="img" aria-label="Cargando"`, el resto del artboard, 430×932 sin scroll y el bloque
  reduced motion. Verificación: 0 hex fuera del sistema, 0 `url(` / URLs externas, duraciones del set permitido,
  un único `<h1>Vessel`, landmarks, `:focus-visible`, captura headless 430×932 normal y reduced. Nota para T10: el
  rediseño supera la forma literal de S3/S6/S7 (loader 232/squircle 152); la implementación Flutter debe seguir
  **este** artboard (porthole + escena) y ya no el `CustomLoader` como héroe (el loader compartido queda para otros
  usos). Comentario resuelto y canvas refrescado.
- **L6 (ronda 2 de comentarios del canvas, 3/3 resueltos).** `jlq27qpu` y `v1n7dthk` («en todos los scrren debe
  ir el de 01 el mismo diseño»): el **porthole 248** de `01` pasó a ser el emblema único en los 8 boards — `02`
  ahora descompone el porthole con 8 call-outs (`248 px`, `marco bronce · 12 remaches`, `arco 270° · 1400 ms`,
  `haz 360° · 16 s`, `marea 7 s`, `velero 2500 ms`, `linterna 1000 ms`, `placa MingCute 18 px`); `03` (A/B/C, ghost
  1.18), `04` (4 bloques), `05` (7 demos del porthole), `06`, `07` y `08` muestran el mismo emblema. `su79y536`
  («esto se ve muy simple, en todos cambialo»): la barra plana 156×4 se reemplazó en todos los boards por la
  **«barra de marea» 188×16** — pista pill de vidrio (`paperPill`, sombra interior, borde/specular, ticks de marea),
  relleno degradado `purple` → `lavender-deep` → `spark` con cresta de ola, velerito diminuto cabalgándola
  (cabeceo 2500 ms), destello `spark` y brillo diagonal; reflujo 1800 ms ida y vuelta, quieta al 62 % en reduced
  motion; conserva `role="progressbar"`, `aria-label`/`aria-valuetext="Cargando tu bitácora"` y `Preparando tu
  puerto…`. Además `02` recibió `Vessel` con sheen/glow, hairline con destello y pill/coords como `01`.
  Verificación: 8/8 boards con hex del sistema, 0 URLs externas (0 `url(` en las 5 láminas de motion), duraciones
  permitidas, `porthole` presente y sin restos del loader viejo (`arc-rotor`/`loader-svg`/`squircle`); capturas
  headless 430×932 normal y reduced; `python3 design/motion_audit.py` exit 0 (35 láminas verdes). `design.json`
  actualizado (brief, títulos y tradeoffs). 3 comentarios resueltos y canvas refrescado. **Contrato para T10**: el
  héroe es el porthole 248 (no el `CustomLoader` como emblema) y el progreso usa la barra de marea.
- **L7 (aprobación + implementación).** El usuario respondió «implementalo» al mockup de Splash con las dos rondas de
  comentarios (porthole 248 + barra de marea 188×16): queda aprobado como contrato visual y arranca T10–T11
  (S13–S18) en la rama `feat/faro-pastel-splash`.
- **L8 (implementación T10–T11 entregada).** Rama `feat/faro-pastel-splash` desde `master` (`3aa37a5`): `4456fcf`
  docs(design) artboards + tabla + audit; `2d9c19b` `splash_screen.dart` (300 líneas) + `faro_splash_primitives.dart`
  (2641 líneas nuevas) + `splash_screen_test.dart` migrado. Gate: `flutter analyze` sin issues; 326 tests verdes;
  0 tokens legacy/hex en `lib/features/splash/view/**`; `lib/shared/ui/**` (incluido `custom_loader.dart` y su test)
  sin tocar. Desvíos aceptados: 5 bloques de entrada (`--i:0..4`) con intervalos 180 ms y 600 ms por bloque dentro
  del controller de 1600 ms; subtítulo con medidas de `01` (11.5/700/max 286); `Preparando tu puerto…` en un solo
  `Text.rich` con `toPlainText()` igual al literal y puntos latiendo por alpha; barra de marea con reflujo 44 → 78 %
  (media ≈ 61) y 62 % fijo en reduced; se conservó `Center + SingleChildScrollView` con el padding real para no
  desbordar en superficies chicas (800×600); `AppSystemUi.of(brightness)` conservado para la status bar; no se
  implementó flote del emblema (no está en `01` ni en la tabla).
- **Rodajas de entrega (implementación).** El commit de código suma pantalla + primitivas + test (~3.3k líneas con el
  archivo nuevo de 2641); al publicar conviene partir en (1) docs/design, (2) primitivas, (3) pantalla + test.

