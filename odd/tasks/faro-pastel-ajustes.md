# Faro Pastel · Ajustes (pantalla + hojas + estados + motion)

Rediseño de **Ajustes** (`lib/features/settings/**`) dentro del sistema **Faro Pastel** (`DESIGN.md` +
`design/system.md`): la pantalla única (masthead de vidrio con `LOCAL`, alertas, tarjeta de perfil, tarjeta de
Finanzas con límite y símbolo de moneda, `Datos y respaldo`, `Zona de peligro`, `Acerca de la Bitácora`), las cuatro
hojas (`Editar perfil del capitán`, `Copia de seguridad generada`, `Restaurar copia de seguridad`, `¿Restablecer de
Fábrica?`) con el date picker, los estados (carga del tamaño en disco, alertas de éxito/error, validaciones) y la
capa de animación completa en láminas de motion. La implementación en Flutter es la tanda siguiente y no arranca sin
aprobación del mockup.

Contexto de tokens: hoy `lib/features/settings/view/settings_screen.dart` usa **100 %** la API legacy (`AppColors`,
`AppTypography`, `AppRadii`, `AppShadows`, `AppMotion`, `AppGlass` de `lib/shared/ui/tokens.dart`) más los widgets
compartidos `GlassSurface`, `PressScale`, `AppAlert`, `AppButton`, `AppSheet`, `AppSnackBar`, `AppTextField`,
`ShimmerSkeleton`; **cero** `FaroColors`/`FaroText`/`FaroMotion` y **cero** hex hardcodeados. La implementación
posterior migra `settings_screen.dart` a Faro. Ajustes es una ruta top-level fuera del `ShellRoute`: **no tiene
dock**.

## Specs

- **S1 — Slug nuevo.** Los artboards viven en `design/sam-ajustes-faro/` con `design.json`; no pisa
  `design/sam-agenda-faro/`, `design/sam-diario-faro/`, `design/sam-enfoque-faro/` ni `design/sam-finanzas-faro/`.
  La implementación Flutter queda fuera de esta tanda.
- **S2 — Faro Pastel, solo tokens.** Solo valores de `design/system.md`: crema `#FCFEE8`, `paper` `#FFFFFF`, `ink`
  `#2B2C31`, `muted` `#8A8A7F`, `surfaceContainer*`, `purple*`, `lavender*`, `peach`, `orange*`, `pink*`, `rose`,
  `green`, `mint*`, `butter*`, `apricot*`, `spark`, `face-ink`, `paper-warm`/`paper-pill` y sus alfas. Cero
  `AppColors`/Soft Tock, cero hex nuevos. Radios 28–38 tarjetas, 20 squircle, 10–13 chips, full pills; vidrio solo
  en capas flotantes (masthead, hojas, alerts, snacks); nunca detrás de texto denso.
- **S3 — Inventario completo del feature.** El mockup cubre TODO `lib/features/settings/**`: (a) masthead de vidrio
  con botón de volver, título `Ajustes`, subtítulo `Configuración y gestión de bitácora.` y pill `LOCAL` con dot
  verde; (b) alertas condicionales de error y de éxito, dismisibles con su botón de cerrar y `Semantics` reales
  (`Cerrar aviso de error`, `Cerrar aviso de éxito`); (c) tarjeta de perfil con avatar 44 (`mgc_sailboat_line`),
  nombre, `$age años • Cumpleaños: $birthday`, botón de editar (`Semantics` `Editar perfil del capitán`); (d) tarjeta
  `Finanzas` con chip `Sin límite` (`Semantics` `Dejar el límite mensual sin límite`), label `Límite mensual (Paz
  Mental)`, campo con prefijo de moneda y hint `1000`, botón `Guardar`, variante de error con ErrorShake
  (`Ingresá un monto de presupuesto válido.`), label `Símbolo de moneda` y los chips `Bs.`, `$`, `USD`, `EUR`, `€`,
  `S/.` (`Semantics` `Símbolo $symbol`); (e) `Datos y respaldo` con pill `100% Local-First`, los 3 tiles
  (`Exportar copia de seguridad` / `Guarda todas las tablas en JSON o CSV`, `Exportar transacciones (CSV)` /
  `Genera un archivo tabular para Excel o bitácoras externas`, `Restaurar copia de seguridad` / `Restaura un
  respaldo JSON con validación`) y la caja `Tamaño en disco (SQLite)` con shimmer + `Calculando…` y su valor
  (`2.0 KB`); (f) `Zona de peligro` con el aviso `El reinicio de fábrica borrará permanentemente todas tus
  transacciones, sesiones de enfoque, diario y metas.` y el botón de peligro `Restablecer de Fábrica`; (g) `Acerca de
  la Bitácora` con `v1.0.0` y el copy `Vessel opera de manera 100% autónoma en tu dispositivo. Tu tesorería, diario,
  metas y agenda nunca abandonan tu puerto sin tu consentimiento explícito.`; (h) las cuatro hojas y el date picker;
  (i) los estados.
- **S4 — Copy literal.** Textos exactos de `lib/features/settings/**`, en voseo y sin traducir:
  - Pantalla: `Ajustes`, `Configuración y gestión de bitácora.`, `LOCAL`, `Volver a Inicio`, `Capitán`,
    `$age años • Cumpleaños: $birthday`, `No especificada`, `Editar perfil del capitán`, `Finanzas`, `Sin límite`,
    `Límite mensual (Paz Mental)`, `1000`, `Guardar`, `Ingresá un monto de presupuesto válido.`, `Símbolo de
    moneda`, `Símbolo $symbol`, `Bs.`, `$`, `USD`, `EUR`, `€`, `S/.`, `Datos y respaldo`, `100% Local-First`,
    `Exportar copia de seguridad`, `Guarda todas las tablas en JSON o CSV`, `Exportar transacciones (CSV)`,
    `Genera un archivo tabular para Excel o bitácoras externas`, `Restaurar copia de seguridad`, `Restaura un
    respaldo JSON con validación`, `Tamaño en disco (SQLite)`, `Calculando…`, `Zona de peligro`, `El reinicio de
    fábrica borrará permanentemente todas tus transacciones, sesiones de enfoque, diario y metas.`, `Restablecer de
    Fábrica`, `Acerca de la Bitácora`, `v1.0.0`, `Vessel opera de manera 100% autónoma en tu dispositivo. Tu
    tesorería, diario, metas y agenda nunca abandonan tu puerto sin tu consentimiento explícito.`.
  - Hojas y snacks: `Editar perfil del capitán`, `Nombre completo`, `Edad`, `Fecha de nacimiento`, `Seleccionar
    fecha de nacimiento`, `Actualizar Perfil`, `El nombre no puede estar vacío.`, `Ingresa una edad válida.`,
    `Copia de seguridad generada`, `El archivo de respaldo fue guardado localmente en:\n$filePath`, `Copiar
    contenido JSON`, `JSON copiado al portapapeles.`, `CSV guardado en: $path`, `Restaurar copia de seguridad`,
    `Pega el contenido JSON de tu respaldo. Advertencia: todos los registros actuales se sobrescribirán de forma
    atómica.`, `Pega aquí el JSON del respaldo...`, `Contenido JSON del respaldo`, `Pegar Portapapeles`, `Restaurar
    Datos`, `El contenido JSON está vacío.`, `¿Restablecer de Fábrica?`, `Esta acción es irreversible y eliminará
    todos tus registros, transacciones, metas y diario local.\n\n¿Deseas continuar con el reinicio?`, `Cancelar`,
    `Sí, borrar todo`.
  - Mensajes del VM y de respaldo: `Error al cargar la configuración: $e`, `El nombre no puede estar vacío.`,
    `La edad no puede ser negativa.`, `Perfil actualizado con éxito.`, `Error al actualizar el perfil: $e`, `El
    presupuesto debe ser mayor a cero.`, `Presupuesto mensual actualizado correctamente.`, `Error al actualizar el
    presupuesto: $e`, `Símbolo monetario actualizado a $symbol`, `Error al actualizar el símbolo monetario: $e`,
    `Copia de seguridad exportada con éxito.`, `Error al exportar la copia de seguridad: $e`, `Transacciones
    exportadas a CSV con éxito.`, `Error al exportar transacciones: $e`, `Copia de seguridad restaurada con éxito.`,
    `Error al restaurar la copia de seguridad: $e`, `Datos restablecidos de fábrica con éxito.`, `Error al
    restablecer la base de datos: $e`, `El formato JSON no es válido: se esperaba un objeto raíz.`, `El archivo de
    respaldo no contiene la sección de tablas.`.
- **S5 — Datos reales del dominio.** `SettingsState` (`UserProfile?`, `Balance?`, `MonthlyBudget?`,
  `currencySymbol = 'Bs.'`, `dbSizeBytes`, `isLoading`, `errorMessage`, `successMessage`); persistencia Drift
  (`app.db`) con 11 tablas (`profile`, `balances` con `stormLimit`, `monthly_budgets`, `transactions`…) y
  `settings_prefs.json` para la moneda; tamaño en disco formateado `$bytes B` / `KB` / `MB` (muestra: `2.0 KB`);
  versión `v1.0.0`. Muestra anclada en **domingo 20 de diciembre de 2026** (coherente con Inicio, Finanzas, Enfoque,
  Diario y Agenda): `Capitán`, `32 años • Cumpleaños: 15/06/1993`, límite de ejemplo `1500` (valor real de los
  tests), moneda `Bs.` seleccionada, `LOCAL` con dot encendido. Nada de lorem ipsum.
- **S6 — Iconografía generosa.** MingCute real del feature, inline SVG con el trazo del sistema:
  `mgc_arrow_left_line`, `mgc_sailboat_line`, `mgc_edit_line`, `mgc_forbid_circle_line`, `mgc_close_line`,
  `mgc_download_2_line`, `mgc_file_export_line`, `mgc_upload_2_line`, `mgc_storage_line`, `mgc_arrow_right_line`,
  `mgc_alert_line`, `mgc_delete_2_line`, `mgc_quill_pen_line`, `mgc_check_circle_line`, `mgc_copy_line`,
  `mgc_calendar_line`. Cada label, tile, campo, chip, acción y aviso lleva su icono dentro de un squircle tonal.
- **S7 — Acento y color.** `LOCAL` con dot `mint-deep` latiendo; avatar de perfil con aro `apricot`; tarjeta
  `Finanzas` con chip `Sin límite` en vidrio y el chip de moneda activo en `purple`/`lavender` con su anillo;
  `Datos y respaldo` con squircle `lavender`/`butter`; `Zona de peligro` en `pink-soft`/`rose`/`pink-ink`; alertas
  de éxito en `mint` y de error en `pink-soft`/`pink-ink`; hojas con título `on-surface`.
- **S8 — A11y y estados.** Landmarks (`header`/`main`/`section`), `role="dialog"` + `aria-modal` +
  `aria-labelledby` en las cuatro hojas, `aria-label` en botones de ícono (`Volver a Inicio`, `Cerrar aviso de
  error`, `Cerrar aviso de éxito`, `Editar perfil del capitán`, `Dejar el límite mensual sin límite`, `Símbolo
  $symbol`, `Seleccionar fecha de nacimiento`, `Contenido JSON del respaldo`), `aria-live` en alertas y snacks,
  `aria-invalid` + error visible en los campos, `:focus-visible`, contraste AA, targets ≥ 44 px.
- **S9 — Aprobación antes de implementar.** Abrir el canvas con `gentle_design` y reportar la URL; iterar los
  comentarios del usuario hasta aprobación. Recién entonces se toca `lib/features/settings/view/settings_screen.dart`
  y sus tests.
- **S10 — Capa de animación completa.** Cada gesto documentado y demostrado en láminas de motion: push a Ajustes
  desde las pantallas que lo abren, masthead de vidrio, reveal escalonado de secciones, hojas y date picker, alertas,
  chips de moneda, validación con ErrorShake, shimmer del tamaño en disco, copiado al portapapeles, confirmación de
  reset y gestos (swipe de hoja, scrim/Escape, pull to refresh).
- **S11 — Recetas del sistema, no animaciones inventadas.** Solo tokens de `design/system.md` (`press` 140 ms,
  `state` 180 ms, `page` 420 ms, `stagger` 60 ms, `bounce` 420 ms, `sheet` 420 ms, `sheet-close` 260 ms, `spring`
  520 ms, shimmer 1400 ms, sheen 1500 ms, latido 1000 ms, ErrorShake 420 ms) y su tabla nueva «Motion · Ajustes».
  `design/motion_audit.py` suma `sam-ajustes-faro` a sus directorios.
- **S12 — Verificación del mockup.** Capturas headless de los artboards a su medida declarada, auditoría de tokens
  contra `design/system.md` (0 hex faltantes), `design/motion_audit.py` en verde, cada lámina de motion 430×932 con
  botón `Reproducir`, `spec-row`, `prefers-reduced-motion: reduce` y `:focus-visible`, 0 URLs externas. Resultado
  registrado en el Log.

- **S13 — Gate.** `flutter analyze` sin issues y `flutter test --concurrency=1` verde (los 326 tests
  actuales; `test/features/settings/settings_screen_test.dart` migra las expectativas atadas a widgets legacy a
  Faro sin cambiar lo que cada test afirma sobre comportamiento).
- **S14 — Migración de tokens.** `lib/features/settings/view/settings_screen.dart` sin `AppColors`,
  `AppTypography`, `AppRadii`, `AppShadows`, `AppMotion`, `AppGlass` ni `AppSpacing`; solo `FaroColors`, `FaroText`,
  `FaroRadii`, `FaroSpacing`, `FaroGlass`, `FaroMotion`, `FaroShadows` de `lib/shared/ui/faro_tokens.dart` (alfas
  con `withValues(alpha:)`). Cero hex nuevos. Las primitivas locales nuevas viven en
  `lib/features/settings/view/widgets/faro_settings_primitives.dart`. `viewmodel/**`, `models/**`, `services/**` y
  `lib/shared/ui/**` no se tocan.
- **S15 — Copy y comportamiento intactos.** Todo literal de S4 sigue presente; el VM, `BackupService`,
  `PreferencesService`, la validación del límite, el reset de fábrica → `/onboarding`, el pull to refresh y la
  navegación conservan su comportamiento.
- **S16 — Fidelidad al mockup aprobado.** `design/sam-ajustes-faro/01-ajustes-principal.html` (masthead de vidrio con
  `LOCAL`, alertas, tarjeta de perfil rica, tarjeta `Finanzas` con `Sin límite`, campo `Bs.`, chips de moneda,
  `Datos y respaldo` con tiles en gradiente y `Tamaño en disco (SQLite)`, `Zona de peligro`, `Acerca de la
  Bitácora`), `02-hojas-perfil.html` (hoja de perfil + date picker de Faro), `03-hojas-respaldo.html` (copia
  generada, restaurar copia con textarea y contador) y `04-confirmacion-reset-estados.html` (confirmación
  destructiva, carga, validaciones y snacks) son el contrato visual.
- **S17 — Motion.** Implementar con `FaroMotion` las filas de «Motion · Ajustes» de `design/system.md` (reveal
  `page` + `stagger` 60 ms, sheen 1500 ms, dot latiendo 1000 ms, press, chip de moneda con `spring`, foco `state`,
  ErrorShake 420 ms, `sheet`/`sheet-close`, `spring` del perfil y de `Sí, borrar todo`, shimmer 1400 ms, pull to
  refresh, swipe/Escape) respetando `MediaQuery.disableAnimations` con estado final visible.
- **S18 — A11y.** Conservar los `Semantics` reales (`Volver a Inicio`, `Cerrar aviso de error`, `Cerrar aviso de
  éxito`, `Editar perfil del capitán`, `Dejar el límite mensual sin límite`, `Símbolo $symbol`, `Seleccionar fecha
  de nacimiento`, `Contenido JSON del respaldo`, `Tamaño en disco SQLite`, `Cargando tamaño de base de datos`),
  diálogos con título y targets ≥ 44 px.

## Tasks

- T1 — Inventariar Ajustes (pantalla, 4 hojas, date picker, estados, VM/servicios/tests, iconos, animaciones,
  tokens). — hecho (gentle-ai-explore)
- T2 — `design/sam-ajustes-faro/01-ajustes-principal.html` (pantalla completa 430×alto desplegado). — hecho (430×1537)
- T3 — `design/sam-ajustes-faro/02-hojas-perfil.html` (Editar perfil del capitán: vacío/lleno/error + date picker). — hecho (1354×964)
- T4 — `design/sam-ajustes-faro/03-hojas-respaldo.html` (Copia de seguridad generada, Restaurar copia de seguridad,
  JSON pegado) + `04-confirmacion-reset-estados.html` (`¿Restablecer de Fábrica?`, carga, alertas, validación). — hecho
  (1354×964 cada uno)
- T5 — `design/sam-ajustes-faro/06-motion-transiciones.html` + `07-motion-microinteracciones.html`. — hecho (430×932)
- T6 — `design/sam-ajustes-faro/08-motion-listas.html` + `09-motion-carga-guardado.html` +
  `10-motion-gestos.html`. — hecho (430×932)
- T7 — `design/sam-ajustes-faro/design.json` + tabla «Motion · Ajustes» en `design/system.md` +
  `design/motion_audit.py` con `sam-ajustes-faro`. (padre) — hecho
- T8 — Verificar los artboards (capturas headless, tokens, reduced motion, focus-visible) y abrir el canvas con
  `gentle_design`. (padre) — hecho
- T9 — Implementar `lib/features/settings/view/settings_screen.dart` +
  `lib/features/settings/view/widgets/faro_settings_primitives.dart` + migrar
  `test/features/settings/settings_screen_test.dart`. (S13–S18) — hecho (`cc8da16`)
- T10 — Gate completo (`flutter analyze`, `flutter test --concurrency=1`) y verificación de tokens/legacy. (padre) — hecho: `flutter analyze` → No issues found! (2.7 s); `flutter test --concurrency=1` → 326 tests verdes; 0 tokens legacy y 0 hex en `lib/features/settings/**`.

## Log

- **L1 (pedido, literal).** «vamos con el rediseño de ajustes».
- **L2 (contexto).** Repo en `master` (`699917b`, PR #12 de Agenda mergeado, 326 tests verdes). Sistema Faro Pastel en
  `design/system.md`; `design/motion_audit.py` valida `sam-enfoque-faro`, `sam-diario-faro` y `sam-agenda-faro`.
  `lib/features/settings/**` sigue 100 % en la API legacy de `lib/shared/ui/tokens.dart`. Ajustes es ruta top-level
  fuera del `ShellRoute`: sin dock. Quedan Ajustes, Onboarding y Splash; el avatar pixel-art con gamificación sigue
  parked en `odd/tasks/avatar-gamificacion.md`.
- **L3 (inventario T1).** `settings_screen.dart` (1662 líneas) + `settings_state.dart` (70), `preferences_service.dart`
  (66), `backup_service.dart` (274), `settings_vm.dart` (286); tests `settings_screen_test.dart` (7), 
  `settings_vm_test.dart` (8), `backup_service_test.dart` (5). Hallazgos: 4 hojas (`Editar perfil`, `Copia de
  seguridad generada`, `Restaurar copia de seguridad`, `¿Restablecer de Fábrica?`) + `showDatePicker`; no hay
  ajustes de tema/notificaciones/audio; lo persistido es perfil, límite mensual (`Balance.stormLimit` +
  `MonthlyBudget`) y símbolo de moneda (archivo `settings_prefs.json`); reset de fábrica borra 11 tablas y navega a
  `/onboarding`; los tests pinnean `AppColors.errorContainer`, `linearProgress`/`ShimmerSkeleton`, claves
  `settings_glass_header`, `settings_danger_zone`, `settings_budget_error_shake`, `settings_section_fade_0`,
  `AppSheet.sheet` y `AppAlert.semantics`.
- **L4 (entrega de los 9 artboards).** Escritos en `design/sam-ajustes-faro/`: `01-ajustes-principal.html`
  (430×1537), `02-hojas-perfil.html` (1354×964: edición vacía, con datos + date picker `Junio 1993`, validaciones),
  `03-hojas-respaldo.html` (1354×964: copia generada, restaurar vacío, con JSON pegado),
  `04-confirmacion-reset-estados.html` (1354×964: `¿Restablecer de Fábrica?`, carga/valor en disco, validaciones y
  snacks) y las cinco láminas `06`–`10` (430×932). `design/system.md` suma «Motion · Ajustes» (24 gestos);
  `design/motion_audit.py` valida `sam-ajustes-faro` (exit 0, 20 láminas verdes). `design.json` con títulos,
  tradeoffs y medidas reales. Verificación: 9/9 boards con hex solo del sistema, 0 URLs externas, `lang="es"`,
  `prefers-reduced-motion` y `:focus-visible`, landmarks `header`/`main`; capturas headless a la medida declarada;
  canvas abierto con `gentle_design`. Desvíos aceptados de los writers: el chip de dato `Bs. 1500` y las variantes
  rotuladas de alerta/error/carga en `01`; en `06` la hoja `Copia de seguridad generada` no tiene botón propio de
  cierre (no existe en el código real); `Sin límite` anima el colapso del campo a pill como estado final del
  contrato; la ruta de respaldo usa el formato real de `BackupService`.
- **L5 (ronda 1 de comentarios del canvas, 4/4 resueltos).** Los cuatro comentarios del usuario («se ve simple
  mejoralo») se aplicaron con 3 writers sobre superficies disjuntas: `01-ajustes-principal.html` —tarjeta de perfil
  (`iefq02vj`) y sección `Datos y respaldo` (`6oez7m6u`)— pasó de 430×1537 a **430×1690** (`design.json`
  actualizado): perfil con gradiente multicapa, halo, avatar 68 con aro pulsante y doodle, nombre tabular con sheen
  e iconos en squircle; `Datos y respaldo` como card con gradiente, tiles con glow por color, icono 48 en squircle y
  `Tamaño en disco (SQLite)` con `2.0 KB` tabular y barra de uso. `02-hojas-perfil.html` (`ge15z00e`): hoja
  `Editar perfil del capitán` y date picker enriquecidos en los 3 frames (avatar, labels micro con squircle tonal,
  chip de fecha tabular, CTA degradado, pill del día 15 degradada); se corrigió la variable inexistente `--pill`.
  `03-hojas-respaldo.html` (`kuq8xfbe`): hojas A/B/C con header de squircle grande, alerta `pink-soft` con icono,
  textarea con barra `JSON` + contador tabular, `Pegar Portapapeles` en vidrio y `Restaurar Datos` con peso; JSON
  pegado en card tabular. Verificación: hex solo del sistema, 0 URLs externas, duraciones permitidas,
  `design/motion_audit.py` exit 0, capturas headless 430×1690 y 1354×964 sin overflow. 4 comentarios resueltos y
  canvas refrescado.
- **L6 (aprobación + implementación).** El usuario respondió «implementalo» al mockup de Ajustes ya comentado
  (L5): queda aprobado como contrato visual y arranca T9–T10 (S13–S18).
- **L7 (implementación T9–T10 entregada).** Rama `feat/faro-pastel-ajustes` desde `master` (`699917b`): `94babeb`
  docs(design) artboards + tabla + audit; `cc8da16` `settings_screen.dart` (2149 líneas) + `faro_settings_primitives.dart`
  (3222 líneas nuevas) + `settings_screen_test.dart` migrado (7 tests). Gate: `flutter analyze` sin issues; 326 tests
  verdes; 0 `AppColors`/`AppTypography`/`AppRadii`/`AppShadows`/`AppMotion`/`AppGlass`/`AppSpacing`, 0 `Color(0x` y 0
  import de `shared/ui/tokens.dart` en `lib/features/settings/**`; `viewmodel/**`, `models/**`, `services/**` y
  `lib/shared/ui/**` sin tocar. Desvíos aceptados: el dot `LOCAL` late de forma infinita (1000 ms) según S17, así que
  los tests reemplazan `pumpAndSettle()` por pumps explícitos (el test de reduced motion sí usa `pumpAndSettle`); la
  tarjeta de perfil no duplica los chips `LOCAL`/`100% Local-First` del mockup para que `find.text('100% Local-First')`
  siga siendo único; la confirmación de reset queda como hoja Faro (no el diálogo centrado de `04`) para conservar el
  contrato de hoja y el flujo existente.
- **Rodajas de entrega (implementación).** El commit de código reescribe la pantalla y suma las primitivas: ~7.8k
  líneas de diff (settings_screen 2753 + primitives 3222 nuevas + test 50). Al publicar, el PR puede llevar
  docs/design + pantalla + primitivas juntos o partirse en (1) docs/design, (2) primitivas, (3) pantalla + test.

