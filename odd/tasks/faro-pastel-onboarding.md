# Faro Pastel · Onboarding (inspirado en `referencias/video/onboardign.mp4`)

Rediseño del **Onboarding** (`lib/features/onboarding/**`) dentro del sistema **Faro Pastel** (`DESIGN.md` +
`design/system.md`), tomando **sí o sí** inspiración del video `referencias/video/onboardign.mp4` (15 s,
590×1280, 30 fps, 450 frames) para el lenguaje de animación. El usuario eligió la dirección **Faro Pastel claro**:
base crema Faro como el resto de la app; el video aporta el movimiento (constelación de tarjetas que entran
volando y orbitan, pill central que brilla, zoom-through entre escenas, chips de auto-etiquetas que hacen pop, nube
de tarjetas y barra que escribe/filtra), no el fondo oscuro. La implementación en Flutter es la tanda siguiente y
no arranca sin aprobación del mockup.

Contexto de tokens: hoy `onboarding_screen.dart` (aprox. 1150 líneas) usa **100 %** la API legacy (`AppColors`,
`AppTypography`, `AppSpacing`, `AppRadii`, `AppShadows`, `AppGlass`, `AppMotion` de `lib/shared/ui/tokens.dart`) más
`GlassSurface`, `PressScale`, `AppAlert`, `AppButton`, `AppTextField`, `AppSnackBar`; cero `FaroColors`/`FaroMotion`
y cero hex hardcodeados.

## Análisis del video (obligatorio, L3)

- **Layout**: círculo de volver arriba a la izquierda, escena animada en el centro (~55 % de la altura), bloque de
  título (blanco bold ~28 px) + subtítulo (~17 px, 2 líneas) abajo, pill `Continue` full-width con borde claro.
  Fondo degradado azul noche → violeta → rosa → naranja. Tres escenas con el mismo layout y `Continue`.
- **Escena 1 — constelación**: ~30 tarjetas-imagen (rectángulos redondeados con sombra) entran volando desde
  posiciones dispersas y se ensamblan en una constelación orbital alrededor de una pill central `Analysing` que
  brilla con halo rosa; luego un zoom-through: las tarjetas escalan hacia la cámara y llenan la pantalla.
- **Escena 2 — tarjeta héroe con auto-etiquetas**: una tarjeta grande centrada; tres chips de vidrio oscuro
  (`Yellow`, `Eyecandy`, `Editorial`) hacen pop alrededor con retardo escalonado; micro-etiquetas de esquina.
- **Escena 3 — nube y búsqueda**: la card se disuelve en una nube de tarjetas; una barra de búsqueda escribe
  (`Typography` → `Illustration` → `Editorial`) y las tarjetas se re-filtran y reacomodan en cada consulta.
- **Traducción a Sam**: las tarjetas son **ilustraciones náuticas/del producto** (SVG inline con tokens Faro:
  faro, velero, bitácora, monedas, tarjeta, brújula, agenda, ánimo, mapa, metas, sesiones de enfoque); el fondo es
  crema Faro con washes radiales pastel; la pill que brilla dice copy real del feature; las auto-etiquetas son los
  datos reales del paso (nombre, edad, cumpleaños / categorías base); la búsqueda que escribe/filtra se usa para la
  revisión del paso 3 (los datos se filtran/etiquetan alrededor de la card resumen).

## Specs

- **S1 — Slug nuevo.** Los artboards viven en `design/sam-onboarding-faro/` con `design.json`; no pisa
  `design/sam-ajustes-faro/` ni los otros `sam-*`. La implementación Flutter queda fuera de esta tanda.
- **S2 — Faro Pastel claro, solo tokens.** Base crema `#FCFEE8` con washes radiales pastel (como
  `_OnboardingWashes` actual, enriquecidos); `paper`, `ink` `#2B2C31`, `muted` `#8A8A7F`, `surfaceContainer*`,
  `purple*`, `lavender*`, `peach`, `orange*`, `pink*`, `rose`, `green`, `mint*`, `butter*`, `apricot*`, `spark`,
  `face-ink`, `paper-warm`/`paper-pill` y sus alfas. Vidrio solo en capas flotantes (pill de escena, footer, chips de
  auto-etiqueta, alertas, snacks); nunca detrás de texto denso. Radios 28–38 tarjetas, 20 squircle, 10–13 chips,
  full pills. Cero `AppColors`/Soft Tock, cero hex nuevos, 0 URLs externas (nada de fotos: ilustraciones SVG inline).
- **S3 — Inspiración obligatoria del video.** Cada artboard de paso muestra la escena del video traducida a Faro
  claro: constelación orbital de tarjetas náuticas con pill central que brilla (paso 1), zoom-through hacia la card
  héroe con chips de auto-etiquetas que hacen pop (paso 2), y nube de tarjetas con barra de revisión que
  escribe/filtra y reacomoda (paso 3). `05-escenas-constelacion.html` documenta las tres escenas del video y su
  traducción; las láminas `06`–`10` son el contrato de animación.
- **S4 — Inventario completo del feature.** El mockup cubre TODO `lib/features/onboarding/**`: masthead (`Vessel`,
  `PASO ${step+1} DE 3`) + `OnboardingProgressPills` (`Perfil`, `Tesorería`, `Bitácora` con `Semantics` `Paso N de
  3: $label`); paso 0 `Perfil del Capitán` con subtítulo, tarjeta `Tus Datos Personales`, campos `NOMBRE COMPLETO`
  (`Ej. Alejandro Valdés`), `EDAD (AÑOS)` (`Ej. 26`), `FECHA DE NACIMIENTO` (`Seleccionar fecha`, `dd/mm/yyyy`);
  paso 1 `Tesorería Inicial` con `Fondos de Apertura`, `Efectivo en Mano` / `Billetes y monedas físicas`,
  `Cuentas y Tarjetas` / `Bancos, débito y billeteras`, prefijo `Bs.`, hint `0.00`, aviso `Podrás actualizar tus
  saldos y registrar movimientos en cualquier momento desde la Bitácora.`, `SE CREAN TUS CATEGORÍAS BASE` con los 7
  chips; paso 2 `Bitácora de Registro` con `CREDENCIALES DE A BORDO`, filas `NOMBRE`, `EDAD`, `CUMPLEAÑOS`,
  `SALDO EFECTIVO`, `SALDO TARJETA`, `TOTAL INICIAL`; footer `Atrás` · `Continuar`/`Finalizar`/`Guardando...`;
  alerta inline de error y snack de bienvenida.
- **S5 — Copy literal.** Textos exactos de `lib/features/onboarding/**`, en voseo y sin traducir:
  `Vessel`, `PASO ${state.step + 1} DE 3`, `Perfil`, `Tesorería`, `Bitácora`, `Paso ${n} de 3: $label`;
  `Perfil del Capitán`, `Comencemos configurando tus credenciales de navegación.`, `Tus Datos Personales`, `Ingresá
  tu nombre y fecha de nacimiento para configurar tu bitácora.`, `NOMBRE COMPLETO`, `Ej. Alejandro Valdés`,
  `Nombre completo`, `EDAD (AÑOS)`, `Ej. 26`, `Edad en años`, `FECHA DE NACIMIENTO`, `Seleccionar fecha`,
  `Seleccionar fecha de nacimiento`; `Tesorería Inicial`, `Ingresá tus saldos iniciales para calibrar la tesorería.`,
  `Fondos de Apertura`, `Definí los saldos iniciales de tesorería para tus registros diarios.`, `Efectivo en Mano`,
  `Billetes y monedas físicas`, `Efectivo en mano en bolívares`, `Cuentas y Tarjetas`, `Bancos, débito y
  billeteras`, `Cuentas y tarjetas en bolívares`, `0.00`, `Bs.`, `Podrás actualizar tus saldos y registrar
  movimientos en cualquier momento desde la Bitácora.`, `SE CREAN TUS CATEGORÍAS BASE`, `Comida`, `Transporte`,
  `Entretenimiento`, `Servicios`, `Salud`, `Salario`, `Freelance`; `Bitácora de Registro`, `Confirmá tus datos
  antes de zarpar en tu viaje.`, `CREDENCIALES DE A BORDO`, `Revisá la información antes de guardar tu perfil
  definitivo.`, `LISTO`, `NOMBRE`, `Sin nombre`, `EDAD`, `${age} años`, `No especificada`, `CUMPLEAÑOS`, `SALDO
  EFECTIVO`, `SALDO TARJETA`, `TOTAL INICIAL`, `$x Bs.`; `Atrás`, `Continuar`, `Finalizar`, `Guardando...`;
  errores `El nombre no puede estar vacío.`, `La edad es obligatoria.`, `La edad no puede ser negativa.`, `La
  fecha de nacimiento es obligatoria.`, `Error al guardar el perfil`, éxito `¡Bienvenido a bordo, $name! ⛵`.
- **S6 — Datos reales del dominio.** `OnboardingState` (`step=0`, `name`, `age`, `birthday`, `cashBalance=0.0`,
  `cardBalance=0.0`, `isSaving`, `errorMessage`); 3 pasos; se persiste `UserProfile` (nombre, edad, cumpleaños),
  `Balance` (efectivo, tarjeta, `stormLimit` 1000) y se siembran 7 categorías si no hay. Muestra real y coherente
  con el resto de la app (ancla **domingo 20 de diciembre de 2026**): `Alejandro Valdés`, `26`, cumpleaños
  `15/06/2000`, efectivo `2500.00 Bs.`, tarjeta `12000.00 Bs.`, total `14500.00 Bs.`; paso 1 vacío con `0.00`.
  Nada de lorem ipsum.
- **S7 — Iconografía generosa.** MingCute real del feature, inline SVG con trazo del sistema: `mgc_sailboat_fill`,
  `mgc_user_3_line`, `mgc_wallet_line`, `mgc_coin_line`, `mgc_bank_card_line`, `mgc_shield_line`,
  `mgc_certificate_line`, `mgc_time_line`, `mgc_cake_line`, `mgc_arrow_left_line`, `mgc_arrow_right_line`,
  `mgc_check_circle_fill`, `mgc_calendar_line`. Cada campo, pill, chip, fila, botón y estado lleva su icono dentro de
  un squircle tonal.
- **S8 — Acento por paso.** Paso 0 `lavender`/`purple`/`purple-ink`; paso 1 `mint`/`orange`/`mint-ink` (tesorería);
  paso 2 `butter`/`pink`/`pink-ink` (revisión). Pill de progreso activa en `purple` con check `bounce`; éxito en
  `mint`; error en `pink-soft`/`pink-ink`; chips de ingreso (`Salario`, `Freelance`) en `mint` y de gasto (`Comida`,
  `Transporte`, `Entretenimiento`, `Servicios`, `Salud`) en sus pasteles con contraste AA.
- **S9 — A11y y estados.** Landmarks (`header`/`main`/`footer`), `role="dialog"` + `aria-modal` + `aria-labelledby`
  en el date picker, `aria-label` en la pill de volver (`Atrás`/`Volver`), en las pills de progreso
  (`Paso N de 3: $label`), en los campos (`Nombre completo`, `Edad en años`, `Seleccionar fecha de nacimiento`) y
  en los saldos (`Efectivo en mano en bolívares`, `Cuentas y tarjetas en bolívares`); `aria-live` en la alerta de
  error y el snack; `aria-invalid` + error visible; `:focus-visible`; targets ≥ 44 px; contraste AA.
- **S10 — Capa de animación completa (video → Faro).** Cada gesto documentado y demostrado en las láminas `06`–`10`
  y en la tabla «Motion · Onboarding» de `design/system.md`: entrada/fly-in y órbita de la constelación, pill
  central que brilla, zoom-through entre pasos, pop de chips de auto-etiquetas, nube + barra que escribe/filtra y
  reacomoda, pills de progreso, reveal de campos, press, validación con ErrorShake, `Guardando...`, date picker,
  snack de bienvenida, swipe/arrastre y reduced motion con pose estática ensamblada.
- **S11 — Recetas del sistema, no animaciones inventadas.** Solo tokens de `design/system.md` (`press` 140 ms,
  `state` 180 ms, `page` 420 ms, `stagger` 60 ms, `bounce` 420 ms, `sheet` 420 ms, `sheet-close` 260 ms, `spring`
  520 ms, `bars`/`ring` 700 ms, shimmer 1400 ms, sheen 1500 ms, latido 1000 ms, ErrorShake 420 ms; los bucles lentos
  de órbita se expresan en segundos `s` y no se auditan como `ms`) y su tabla nueva «Motion · Onboarding».
  `design/motion_audit.py` suma `sam-onboarding-faro` a sus directorios.
- **S12 — Verificación del mockup.** Capturas headless de los 10 artboards a su medida declarada, auditoría de
  tokens contra `design/system.md` (0 hex faltantes), `design/motion_audit.py` en verde, cada lámina de motion
  430×932 con botón `Reproducir`, `spec-row`, `prefers-reduced-motion: reduce` y `:focus-visible`, 0 URLs externas.
  Resultado registrado en el Log.

- **S13 — Gate.** `flutter analyze` sin issues y `flutter test --concurrency=1` verde (los 326 tests
  actuales; `test/features/onboarding/onboarding_screen_test.dart` migra a Faro sus expectativas atadas a widgets
  legacy — `AppColors.tertiaryFixed`/`primary`/`surfaceContainerLowest`, `GlassSurface`, `AppAlert.semanticsKey`,
  `AppButton` — sin cambiar lo que cada test afirma sobre comportamiento).
- **S14 — Migración de tokens.** `lib/features/onboarding/view/onboarding_screen.dart` sin `AppColors`,
  `AppTypography`, `AppSpacing`, `AppRadii`, `AppShadows`, `AppGlass`, `AppMotion` ni imports de
  `lib/shared/ui/tokens.dart`; solo `FaroColors`, `FaroText`, `FaroRadii`, `FaroSpacing`, `FaroGlass`,
  `FaroMotion`, `FaroShadows` (alfas con `withValues(alpha:)`), cero hex nuevos en la pantalla. Primitivas locales
  nuevas (escena, tarjetas náuticas, reveal, pill que brilla, chips, campo, alerta, snack, press, shimmer, date
  picker) en `lib/features/onboarding/view/widgets/faro_onboarding_primitives.dart`. `viewmodel/onboarding_vm.dart`
  no se toca (solo guarda los colores ARGB de las categorías semilla, datos y no tokens de UI), igual que
  `lib/shared/ui/**`.
- **S15 — Copy y comportamiento intactos.** Todo literal de S5 sigue presente; `OnboardingVm` (validaciones
  `nextStep`/`previousStep`/`completeOnboarding`), el guardado en Drift (UserProfile, Balance, 7 categorías base),
  el date picker (locale `es` con `ACEPTAR` o su equivalente mantenido para los tests), el snackbar
  `¡Bienvenido a bordo, $name! ⛵`, la navegación a `/home` y el guard de ruta conservan su comportamiento.
- **S16 — Fidelidad al mockup aprobado.** `design/sam-onboarding-faro/01-onboarding-perfil.html` (constelación
  alrededor de la pill `Perfil`, `Tus Datos Personales`), `02-onboarding-tesoreria.html` (card héroe con las 7
  auto-etiquetas de categorías), `03-onboarding-revision.html` (nube + barra de revisión `CREDENCIALES DE A BORDO`,
  filas con `TOTAL INICIAL`), `04-estados-modales.html` (validaciones, date picker, `Guardando...`, snack) y
  `05-escenas-constelacion.html` (storyboard) son el contrato visual, en **Faro Pastel claro**.
- **S17 — Motion (inspirado en el video).** Implementar con `FaroMotion` las filas de «Motion · Onboarding» en
  `design/system.md`: FadeThrough de paso (`state` 180 ms + `page` 420 ms), fly-in de la constelación (`page` 420
  ms + `stagger` 60 ms), órbita/flote lentos (bucles en segundos, p.ej. 14 s/9 s) con pill central que brilla
  (sheen 1500 ms + latido 1000 ms), pop de auto-etiquetas (`spring` 520 ms + `stagger` 60 ms + `bounce` 420 ms del
  icono), nube + barra de revisión que filtra (`state` 180 ms + `stagger` 60 ms), pills de progreso
  (`AnimatedContainer` `state` 180 ms + check `bounce` 420 ms), reveal de campos (`page` + `stagger`), press `.96`/
  `.985`, ErrorShake 420 ms (8 px → 0) + alerta `aria-live`, hojas/date picker `sheet` 420 ms / `sheet-close` 260
  ms, `Guardando...` con dots 1000 ms, snack `sheet` 420 ms + `bounce`. Respetar `MediaQuery.disableAnimations`:
  pose ensamblada estática, sin animaciones infinitas activas, nada en opacidad 0 inicial.
- **S18 — A11y.** Conservar `Semantics` reales (`Paso N de 3: $label`, `Nombre completo`, `Edad en años`,
  `Seleccionar fecha de nacimiento`, `Efectivo en mano en bolívares`, `Cuentas y tarjetas en bolívares`, `Atrás`,
  `Continuar`, `Finalizar`), live region de `AppAlert` equivalente Faro, diálogos con título, targets ≥ 44 px.

## Tasks

- T1 — Inventariar Onboarding (3 pasos, copy, VM, date picker, chips, tests) y analizar el video con ffmpeg
  (frames 2 fps, hojas de contacto y 2 frames a resolución completa). — hecho
- T2 — `design/sam-onboarding-faro/01-onboarding-perfil.html` (paso 0, escena constelación, 430×932). — hecho
- T3 — `design/sam-onboarding-faro/02-onboarding-tesoreria.html` (paso 1, card héroe con auto-etiquetas, 430×932). — hecho
- T4 — `design/sam-onboarding-faro/03-onboarding-revision.html` (paso 2, nube + barra que escribe/filtra, 430×932). — hecho
- T5 — `design/sam-onboarding-faro/04-estados-modales.html` (validaciones, date picker, `Guardando...`, snack) +
  `05-escenas-constelacion.html` (storyboard de las 3 escenas del video traducidas a Faro claro). — hecho (1354×964)
- T6 — `design/sam-onboarding-faro/06-motion-transiciones.html` + `07-motion-escena-constelacion.html`. — hecho (430×932)
- T7 — `design/sam-onboarding-faro/08-motion-listas.html` + `09-motion-carga-guardado.html` +
  `10-motion-gestos.html`. — hecho (430×932)
- T8 — `design/sam-onboarding-faro/design.json` + tabla «Motion · Onboarding» en `design/system.md` +
  `design/motion_audit.py` con `sam-onboarding-faro`. (padre) — hecho
- T9 — Verificar los 10 artboards (capturas headless, tokens, reduced motion, focus-visible) y abrir el canvas con
  `gentle_design`. (padre) — hecho
- T10 — Implementar `lib/features/onboarding/view/onboarding_screen.dart` +
  `lib/features/onboarding/view/widgets/faro_onboarding_primitives.dart` + migrar
  `test/features/onboarding/onboarding_screen_test.dart`. (S13–S18) — hecho (`b6db182`)
- T11 — Gate completo (`flutter analyze`, `flutter test --concurrency=1`) y verificación de tokens/legacy. (padre) — hecho: `flutter analyze` → No issues found! (2.8 s); `flutter test --concurrency=1` → 326 tests verdes; 0 tokens legacy, 0 `Color(0x` y 0 import de `shared/ui/tokens.dart` en `lib/features/onboarding/**` (los hex de `onboarding_vm.dart` son colores ARGB de categorías semilla, sin tocar).

## Log

- **L1 (pedido, literal).** «vale para el onboardign vamos a hacer algo primero toma si o si inspiracion del video
  que esta en @referencias/video/onboardign.mp4 , quiero que uses ffmpeg para sacar las imagenes y analizarlo,
  luegpo hacerme la propuesta en mockups pero teniendo en cuenta mucho las aninmaciones. Aguna pregunta ?»
- **L2 (contexto).** Repo en `master` (`2db5720`, PR #13 de Ajustes mergeado, 326 tests verdes). Sistema Faro Pastel
  en `design/system.md`; `design/motion_audit.py` valida `sam-enfoque-faro`, `sam-diario-faro`, `sam-agenda-faro` y
  `sam-ajustes-faro`. `lib/features/onboarding/**` sigue 100 % en la API legacy `App*`. Quedan Onboarding y Splash
  del rediseño; avatar pixel-art + gamificación parked en `odd/tasks/avatar-gamificacion.md`.
- **L3 (análisis del video, ffmpeg).** `ffprobe`: 590×1280, h264, 30 fps, 450 frames, 15.0 s. Extraídos 30 frames a
  2 fps en `/tmp/onb/` + 2 hojas de contacto 4×4; sin cortes duros de escena (transiciones continuas). Escena 1
  (0–4 s): constelación de ~30 tarjetas que entran volando y orbitan alrededor de una pill `Analysing` con halo,
  título `Organise Nothing` + subtítulo, pill `Continue`; zoom-through a los 4–5 s. Escena 2 (5–8.5 s): card héroe
  con chips de vidrio `Yellow`, `Eyecandy`, `Editorial` que hacen pop escalonado y micro-etiquetas de esquina.
  Escena 3 (9–15 s): la card se disuelve en nube; barra de búsqueda que escribe `Typography` → `Illustration` →
  `Editorial` y las tarjetas se filtran/reacomodan; título `Recollect everything`.
- **L4 (decisión de dirección).** Ante la pregunta del usuario, eligió la opción **2. Faro Pastel claro**: base
  crema Faro como el resto de la app; el video aporta el lenguaje de movimiento, no el fondo oscuro.
- **L5 (inventario T1).** `onboarding_screen.dart` (~1150 líneas; 3 pasos en un `AnimatedSwitcher` con
  `_FadeInUp` stagger 60 ms, `OnboardingProgressPills` con `AnimatedContainer` 180 ms, `GlassSurface` en el footer,
  `PressScale` 0.985/140 ms, `AppAlert` inline, `showDatePicker` legacy), `onboarding_vm.dart` (estado de 3 pasos,
  validaciones, guardado en Drift + 7 categorías base), `test/features/onboarding/onboarding_screen_test.dart`
  (7 tests: masthead/pills/paso 0, colores de pills `tertiaryFixed`/`primary`/`surfaceContainerLowest`, paso 1 con
  `Bs.` y 7 chips + `Atrás`, validación con `AppAlert.semanticsKey` live region, completado hasta `/home` con
  asserts en DB, reduced motion sin `GlassSurface` con opacidad 1, motion con `GlassSurface` y `AppButton`).
- **L6 (entrega de los 10 artboards).** Escritos en `design/sam-onboarding-faro/`: `01-onboarding-perfil.html`,
  `02-onboarding-tesoreria.html` y `03-onboarding-revision.html` (430×932, una pantalla = un paso como el video, sin
  scroll), `04-estados-modales.html` (1354×964: validaciones con ErrorShake + alerta aria-live, date picker Faro
  `Junio 2000` con 15 en pill, `Guardando...` + snack `¡Bienvenido a bordo, Alejandro! ⛵` y variante de error) y
  `05-escenas-constelacion.html` (1354×964: storyboard de las 3 escenas del video con rótulos VIDEO → SAM), más
  las láminas `06`–`10` (430×932). `design/system.md` suma «Motion · Onboarding» (16 gestos; bucles lentos en `s`);
  `design/motion_audit.py` valida `sam-onboarding-faro` (exit 0, 30 láminas verdes). Verificación global: 10/10
  boards con hex solo del sistema, 0 URLs externas, duraciones permitidas, `lang="es"`, `prefers-reduced-motion` y
  `:focus-visible`, landmarks `header`/`main`; capturas headless a la medida declarada (430×932 / 1354×964) y
  `design.json` con las medidas reales (se corrigió el nombre con tilde de `02-onboarding-tesoreria.html`).
  Desvíos aceptados: el date picker usa `Aceptar` Faro con el literal legacy `ACEPTAR` anotado; el acento del paso 2
  en el artboard quedó `mint`/`butter`/`orange`; escena de 01 al 49.2 % del alto (máximo sin scroll con 3 campos y
  footer); los chips de auto-etiquetas de 02 se repiten en la fila compacta de categorías base.
- **L7 (aprobación + implementación).** El usuario respondió «implementalo» al mockup de Onboarding (L6): queda
  aprobado como contrato visual y arranca T10–T11 (S13–S18) en la rama `feat/faro-pastel-onboarding`.
- **L8 (implementación T10–T11 entregada).** Rama `feat/faro-pastel-onboarding` desde `master` (`2db5720`): `51a33d9`
  docs(design) artboards + tabla + audit; `b6db182` `onboarding_screen.dart` + `faro_onboarding_primitives.dart`
  (4613 líneas nuevas) + `onboarding_screen_test.dart` migrado (7 tests + 3 asserts nuevos). Gate: `flutter analyze`
  sin issues; 326 tests verdes; 0 tokens legacy/hex en `lib/features/onboarding/**`; `viewmodel/**` (salvo los ARGB
  semilla, intactos) y `lib/shared/ui/**` sin tocar. Desvíos aceptados: el date picker conserva `showDatePicker` con
  `datePickerTheme` Faro y locale `es` (`ACEPTAR`) en vez de la receta `sheet`; el zoom-through entre pasos quedó como
  FadeThrough + swipe por umbral (sin arrastre 1:1 con preview); la card héroe del paso 2 muestra los saldos reales
  del estado (`0.00 Bs.` al entrar) y no los de muestra; los tests de motion usan pumps acotados porque la
  constelación corre bucles ambientales (órbita/sheen/latido) según S17.
- **Rodajas de entrega (implementación).** El commit de código suma pantalla + primitivas + test (~7.7k líneas con
  el archivo nuevo de 4613); al publicar conviene partir en (1) docs/design, (2) primitivas, (3) pantalla + test.

