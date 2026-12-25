# Faro Pastel · Agenda (masthead semanal, agenda diaria, formulario, pickers/modales y motion)

Rediseño de **Agenda** (`lib/features/calendar/**`) dentro del sistema **Faro Pastel** (`DESIGN.md` +
`design/system.md`): la pantalla semanal (masthead, semana, progreso de hoy, actividades), la **Agenda Diaria**
(timeline), el formulario **Nueva/Editar Actividad** (campos, carrusel de horas, fecha, alarmas, color, icono),
el **LocationPickerDialog** (mapa, búsqueda, GPS), la hoja de detalle, el modal **Elegir día**, la confirmación
**¿Eliminar actividad?**, los estados de carga/error/vacío y la capa de animación completa en láminas de motion.
La implementación en Flutter es la tanda siguiente y no arranca sin aprobación del mockup.

Contexto de tokens: hoy `lib/features/calendar/{view,widgets}/**` usa la API legacy (`AppColors`,
`AppTypography`, `AppRadii`, `AppShadows`, `AppMotion` de `lib/shared/ui/tokens.dart`) y **cero** `FaroColors` /
`FaroMotion`; el mockup define el destino Faro y la implementación posterior migra los 4 archivos.

## Specs

- **S1 — Slug nuevo.** Los artboards viven en `design/sam-agenda-faro/` con `design.json`; no pisa
  `design/sam-diario-faro/`, `design/sam-enfoque-faro/` ni `design/sam-finanzas-faro/`. La implementación Flutter
  queda fuera de esta tanda.
- **S2 — Faro Pastel, solo tokens.** Solo valores de `design/system.md`: crema `#FCFEE8`, `paper` `#FFFFFF`, `ink`
  `#2B2C31`, `muted` `#8A8A7F`, `container` `#F2F0E0`, `container-high` `#F4F0DC`, `container-highest` `#E7E5CB`,
  `purple*`, `lavender*`, `peach`, `orange*`, `pink*`, `rose`, `green`, `mint*`, `butter*`, `apricot*`, `spark`,
  `face-ink`, `paper-warm` y sus alfas. Cero `AppColors`/Soft Tock, cero hex nuevos. Radios 28–38 tarjetas, 20
  squircle, 10–13 chips, full pills; vidrio solo en capas flotantes (dock, FAB, campana, header de la agenda
  diaria, pills); nunca detrás de texto denso.
- **S3 — Inventario completo del feature.** El mockup cubre TODO `lib/features/calendar/**`: (a) `CalendarScreen`
  con backdrop de olas, `_Masthead` (badge avatar, eyebrow `AGENDA`, título `Agenda`, saludo
  `$greeting, $userName`, subtítulo `Organizá tu día de manera consciente.`, acciones `Elegir fecha` y `Ajustes`),
  `_WeekCard` (`<Mes> <año>`, `SEMANA N`, `Mes anterior`/`Mes siguiente`, 7 días con dot de actividad), `_ProgressCard`
  (`Progreso de Hoy`, `$completed de $total logradas`, `$percent%`, `completado`, pill `Paz Mental · 78%`,
  `$pending pendientes · $total hoy`, barra), `_ActivitiesHeader` (pill `N ACTIVIDAD(ES)`, `Actividades de Hoy`,
  `Ver agenda diaria`), filas de actividad (dismissible, barra de color, hora, squircle de icono, título, ubicación,
  tick de completado), `_EmptyAgenda`, FAB de vidrio `Nueva actividad` y dock con Agenda activo; (b)
  `ActivityTimelineScreen` con header de vidrio (`Volver`, `Agenda Diaria`, fecha, `Mes anterior`/pill de mes/`Mes
  siguiente`), tira horizontal de días con dots, timeline vertical (columna de horas, regla, tarjetas) y vacío;
  (c) `ActivityFormScreen` (`Nueva Actividad`/`Editar Actividad`, campos Nombre/Ubicación/Fijar en mapa/chip de
  coordenadas/Notas, carrusel de medias horas + `Otro horario`, fila de Fecha, sección `Alarmas y Recordatorios`
  con filas de dos dropdowns + `antes` + quitar, `Color de etiqueta` con `Color base` y `Tonos`/`Tonalidades`,
  `Ícono de la actividad` con búsqueda y grilla de 6 columnas, preview del icono elegido y barra fija de guardado);
  (d) `LocationPickerDialog` en modo picker y viewer (mapa, pin náutico, búsqueda con sugerencias, botones
  acercar/alejar/GPS/centrar/quitar punto, resumen de coordenadas, acciones); (e) hoja de detalle de actividad
  (estado, `Fecha y Hora`, `Ubicación`, `Ver en mapa`, `Descripción`, `Recordatorios`, `Editar`, `Cerrar`,
  `Eliminar actividad`); (f) modal `Elegir día` con grilla mensual; (g) diálogo `¿Eliminar actividad?`; (h) carga,
  error con `Reintentar`, vacíos, snacks y validación.
- **S4 — Copy literal.** Textos exactos de `lib/features/calendar/**`, en voseo y sin traducir:
  - Semanal: `Agenda`, `Organizá tu día de manera consciente.`, `Elegir fecha`, `Ajustes`, `SEMANA $n`, `Mes
    anterior`, `Mes siguiente`, `Progreso de Hoy`, `$completed de $total logradas`, `completado`,
    `Paz Mental · 78%`, `$pending pendientes · $total hoy`, `N ACTIVIDAD`/`N ACTIVIDADES`, `Actividades de Hoy`,
    `Ver agenda diaria`, `Lugar: ${location.displayText}`, `No hay actividades para mostrar.`, `Agregar actividad`,
    `Nueva actividad`, `Marcar $title como completada` / `Marcar $title como pendiente`,
    `Progreso de Hoy: $percent por ciento completado`, `Elegir fecha`, `Lun`…`Dom`, `Enero`…`Diciembre`,
    `$weekday · $day DE $month`.
  - Agenda diaria: `Volver`, `Agenda Diaria`, `${_kDayShort}, ${d.day} de ${_kMonthFull}`, `${_kMonthFull} ${year}`,
    `Elegir mes y día`, `Elegir día`, `Hoy $timeStr`, `Mañana $timeStr`, `Sin actividades este día`,
    `Navegá hacia un nuevo rumbo\nagregando una actividad.`, `Completada`, `+N`.
  - Formulario: `Nueva Actividad`, `Editar Actividad`, `Cerrar`, `Guardar`, `Guardando…`, `Guardar Actividad`,
    `Actualizar Actividad`, `Nombre de la actividad`, `ej. Carrera matutina, Reunión...`, `Ubicación`,
    `Añadir ubicación o fijar en mapa...`, `Fijar en mapa`, `Lat: $lat, Lng: $lng`, `Quitar coordenadas`, `Notas`,
    `Añadir notas o detalles...`, `Seleccionar Hora`, `Otro horario`, `Fecha`, `Elegir fecha`, `Alarmas y
    Recordatorios`, `Agregar alarma`, `Agregar`, `Sin alarmas programadas. Tocá "Agregar" para recibir
    notificaciones.`, `minutos`/`horas`/`días`/`semanas`/`meses`, `antes`, `$value ${unit} antes`, `Quitar alarma`,
    `Color de etiqueta`, `Color base`, `Tonos`, `Tonalidades`, `Ícono de la actividad`, `Buscar ícono...`,
    `Buscar ícono`.
  - Mapa: `Ubicación en el Mapa`, `Seleccionar Ubicación`, `Buscá una dirección o tocá un punto en el mapa`,
    `Vista detallada de la coordenada`, `Buscar lugar o ingresar nombre...`, `Buscar lugar`, `Limpiar búsqueda`,
    `Acercar`, `Alejar`, `Usar mi ubicación real`, `Centrar en marcador`, `Tocá el mapa o buscá una dirección`,
    `Quitar punto`, `Cerrar`, `Limpiar`, `Cancelar`, `Aceptar`, `Los servicios de ubicación están desactivados.`,
    `Permiso de ubicación denegado.`, `Permiso de ubicación denegado permanentemente. Habilítalo en los ajustes.`,
    `No se pudo obtener la ubicación GPS: $e`.
  - Detalle y borrado: `Completada`/`Pendiente`, `Fecha y Hora`, `Ubicación`, `Ver en mapa`, `Descripción`,
    `Recordatorios`, `Sin recordatorios`, `Editar`, `Cerrar`, `Eliminar actividad`, `¿Eliminar actividad?`,
    `¿Estás seguro de que querés eliminar esta actividad?`, `Cancelar`, `Eliminar`, `Actividad eliminada.`,
    `Ocurrió un error al eliminar.`, `Ocurrió un error al actualizar.`.
  - Carga/error/snacks: `Cargando encabezado de agenda`, `Cargando semana`, `Cargando progreso de hoy`,
    `Cargando actividades`, `Cargando agenda`, `Error al cargar la agenda: $error`,
    `Error al cargar la agenda diaria: $error`, `Reintentar`, `El nombre de la actividad es obligatorio.`,
    `Actividad creada exitosamente.`, `Actividad actualizada.`,
    `Actividad guardada, pero sin permiso de notificaciones la alarma puede no sonar. Activalo en Ajustes.`,
    `Actividad guardada, pero todas las alarmas ya quedaron en el pasado y no se programó ningún aviso.`,
    `Ocurrió un error al guardar.`, `⛵ $title`, `⏰ $body`, `Entendido`.
- **S5 — Datos reales del dominio.** `Activities(id, title, description?, activityTime, location?, color?, icon?,
  isCompleted, alarmsJson?)`; `CalendarAlarm(value, unit ∈ minutos|horas|días|semanas|meses)`; `ActivityLocation(name?,
  latitude?, longitude?)` con `displayText` (`'$cleanName ($lat, $lng)'`); `PlannedAlarm(id, dateTime, title, body)`
  con ids `activityId*10+i` y tope 10. Muestra anclada en **domingo 20 de diciembre de 2026** (coherente con Inicio,
  Finanzas, Enfoque y Diario) con las actividades reales de los tests: `Revisar gastos del día` 08:00 `Escritorio`,
  `Bloque de enfoque` 10:30, `Caminata por la costanera` 14:00 `Costanera`, `Cena y bitácora` 19:30 — 2 de 4
  completadas = 50 % (`2 de 4 logradas`, `2 pendientes · 4 hoy`). Nada de lorem ipsum.
- **S6 — Iconografía generosa.** MingCute real del feature, inline SVG con trazo de sistema: `mgc_calendar_line`,
  `mgc_calendar_time_add_line`, `mgc_settings_3_line`, `mgc_arrow_left_line`/`mgc_arrow_right_line`,
  `mgc_add_line`, `mgc_check_line`, `mgc_check_circle_line`, `mgc_compass_line`, `mgc_delete_2_line`,
  `mgc_map_pin_fill`, `mgc_map_pin_line`, `mgc_location_line`, `mgc_sailboat_fill`, `mgc_time_line`,
  `mgc_align_left_line`, `mgc_alarm_2_line`, `mgc_edit_line`, `mgc_star_fill`, `mgc_close_line`,
  `mgc_close_circle_line`, `mgc_right_line`, `mgc_minimize_line`, `mgc_navigation_fill`, `mgc_target_line`,
  `mgc_information_line`, `mgc_search_line`. Cada etiqueta, campo, chip, stat, acción y vacío lleva su icono dentro
  de un squircle tonal.
- **S7 — Color de etiqueta por actividad.** La sección `Color de etiqueta` del formulario (swatches de `Color base`
  + `Tonos`/`Tonalidades`) se dibuja solo con la paleta Faro (purple, lavender, pink, orange, mint, butter, peach,
  apricot, rose, green) y la barra lateral + el squircle de icono de cada fila toman ese color, igual que la barra de
  progreso.
- **S8 — A11y y estados.** Landmarks (`header`/`main`/`nav`/`section`), `role="dialog"` + `aria-modal` +
  `aria-labelledby` en hoja de detalle, `Elegir día`, confirmación y location picker; `aria-label` en checks
  (`Marcar $title como completada`), botones de ícono y días de la semana; `aria-live` para snacks; `:focus-visible`
  visible; contraste AA; targets ≥ 44 px.
- **S9 — Aprobación antes de implementar.** Abrir el canvas con `gentle_design` y reportar la URL; iterar los
  comentarios del usuario hasta aprobación. Recién entonces se toca `lib/features/calendar/**` y
  `test/features/calendar/**`.
- **S10 — Capa de animación completa.** Cada gesto documentado y demostrado en láminas de motion: transiciones
  entre Agenda semanal y Agenda diaria, push a Ajustes, dock, apertura/cierre de hojas y diálogos, vidrio,
  cambio de semana/mes/día, selección de color e icono, tick de completado, barras de progreso y de stats,
  listas escalonadas, swipe-to-dismiss, carga/error/guardado y gestos del mapa. Texto literal del usuario: «si con
  agenda y todos su subcomponentes, modales y mas que todo animaciones».
- **S11 — Recetas del sistema, no animaciones inventadas.** Solo tokens de `design/system.md` (`press` 140 ms,
  `state` 180 ms, `page` 420 ms, `container` 480 ms, `stagger` 60 ms, `bars`/`ring` 700 ms, `bounce` 420 ms,
  `sheet` 420 ms, `sheet-close` 260 ms, `spring` 520 ms, shimmer 1400 ms, sheen 1500 ms, latido 1000 ms) y su
  tabla nueva «Motion · Agenda». `design/motion_audit.py` suma `sam-agenda-faro` a sus directorios.
- **S12 — Verificación del mockup.** Capturas headless de los 10 artboards, auditoría de tokens contra
  `design/system.md` (0 hex faltantes), `design/motion_audit.py` en verde, cada lámina de motion 430×932 con
  botón `Reproducir`, `spec-row`, `prefers-reduced-motion: reduce` y `:focus-visible`, 0 URLs externas. Resultado
  registrado en el Log.

- **S13 — Gate.** `flutter analyze` sin issues y `flutter test --concurrency=1` verde (los 335 tests
  actuales; `test/features/calendar/calendar_screen_test.dart` actualiza sus expectativas de color a tokens Faro
  sin cambiar lo que cada test afirma sobre comportamiento).
- **S14 — Migración de tokens.** `lib/features/calendar/{view,widgets}/**` sin `AppColors`, `AppTypography`,
  `AppRadii`, `AppShadows` ni `AppMotion`; solo `FaroColors`, `FaroText`, `FaroRadii`, `FaroSpacing`, `FaroGlass`,
  `FaroMotion`, `FaroShadows` de `lib/shared/ui/faro_tokens.dart` (y alfas con `withValues(alpha:)`). Cero hex
  nuevos; `models/**` y `viewmodel/**` no se tocan (salvo que compile).
- **S15 — Copy y comportamiento intactos.** Todo literal de S4 sigue presente; VM, alarmas (`PlannedAlarm`),
  permisos de notificación, geolocalización, borrado, swipe-to-dismiss, validación y navegación conservan su
  comportamiento; los helpers compartidos de `lib/shared/ui/*` solo se tocan si es imprescindible.
- **S16 — Fidelidad al mockup aprobado.** `design/sam-agenda-faro/01-agenda-semanal.html`,
  `02-agenda-diaria.html`, `03-formulario-actividad.html`, `04-pickers-modales.html` y `05-estados.html` son el
  contrato visual: masthead + semana (pills por día con mini-avance) + hero Progreso de Hoy (`purple` con anillo del
  faro) + filas con glow por color de etiqueta + FAB + dock; Agenda Diaria con header de vidrio, anillo de avance,
  tira de días y timeline con nodos; formulario con tarjeta de campos, labels en squircle tonal, carrusel de horas
  con chip, Alarmas como tarjetas, Color de etiqueta con preview y swatches con check, Ícono con preview grande y
  grilla de tintes; picker con mapa náutico estilizado (los tiles reales de `flutter_map` siguen siendo los de la
  app), `Elegir día` con resumen y celdas ricas, diálogo de borrado y hoja de detalle con banda hero.
- **S17 — Motion.** Implementar con `FaroMotion` las filas de «Motion · Agenda» de `design/system.md` (reveals
  `page` + `stagger` 60 ms, press, bounce del check, `bars` del progreso, `sheet`/`sheetClose`, `spring`, sheen
  1500 ms, latido 1000 ms, shimmer 1400 ms, ErrorShake 420 ms, `container` del dock) respetando
  `MediaQuery.disableAnimations` (estado final visible).
- **S18 — A11y.** Conservar `Semantics` (`Marcar $title como completada`, `Progreso de Hoy: $percent por ciento
  completado`, `Elegir fecha`, `Mes anterior`, `Mes siguiente`, `Volver`, `Elegir mes y día`, `Cerrar`, etc.),
  diálogos con título, `aria`/`Semantics` en checks y targets ≥ 44 px.

## Tasks

- T1 — Inventariar Agenda (`calendar_screen`, `activity_timeline_screen`, `activity_form_screen`,
  `location_picker_dialog`, modelos, VM, alarmas, iconos, animaciones, tests, tokens). — hecho (gentle-ai-explore)
- T2 — `design/sam-agenda-faro/01-agenda-semanal.html` (CalendarScreen completo 430×alto desplegado). — hecho
- T3 — `design/sam-agenda-faro/02-agenda-diaria.html` (ActivityTimelineScreen 430×alto). — hecho
- T4 — `design/sam-agenda-faro/03-formulario-actividad.html` (Nueva/Editar Actividad en frames 430×932). — hecho
- T5 — `design/sam-agenda-faro/04-pickers-modales.html` (LocationPickerDialog picker+viewer, hoja de detalle,
  `Elegir día`, `¿Eliminar actividad?`) + `05-estados.html` (shimmer, error, vacíos, snacks, validación). — hecho
- T6 — `design/sam-agenda-faro/06-motion-transiciones.html` + `07-motion-iconos-color.html`. — hecho
- T7 — `design/sam-agenda-faro/08-motion-listas.html` + `09-motion-carga-guardado.html` + `10-motion-gestos.html`. — hecho
- T8 — `design/sam-agenda-faro/design.json` + tabla «Motion · Agenda» en `design/system.md` +
  `design/motion_audit.py` con `sam-agenda-faro`. (padre) — hecho
- T9 — Verificar los 10 artboards (capturas headless 430 px, tokens, reduced motion, focus-visible) y abrir el
  canvas con `gentle_design`. (padre) — hecho
- T10 — Migrar `lib/features/calendar/view/calendar_screen.dart` + crear
  `lib/features/calendar/widgets/faro_agenda_primitives.dart` + actualizar expectativas de color en
  `test/features/calendar/calendar_screen_test.dart`. (S13–S18) — hecho (`7d54c5e`)
- T11 — Migrar `lib/features/calendar/view/activity_timeline_screen.dart`. (S13–S18) — hecho (`2d9b07e`)
- T12 — Migrar `lib/features/calendar/view/activity_form_screen.dart`. (S13–S18) — hecho (`20aa826`)
- T13 — Migrar `lib/features/calendar/widgets/location_picker_dialog.dart`. (S13–S18) — hecho (`f291ef5`)
- T14 — Gate completo (`flutter analyze`, `flutter test --concurrency=1`) y verificación de tokens/legacy. (padre) — hecho: `flutter analyze` → No issues found! (2.0 s); `flutter test --concurrency=1` → 326 tests verdes (325 previos + el test nuevo de sellos); 0 tokens legacy y 0 hex en `lib/features/calendar/**`.

## Log

- **L1 (pedido, literal).** «en que nos quedamos del rediseño?» → respuesta: Inicio, Finanzas, Enfoque y Diario
  hechos y mergeados a `master`; siguen Agenda, Ajustes, Onboarding y Splash. Después: «si con agenda y todos su
  subcomponentes, modales y mas que todo animaciones».
- **L2 (contexto).** Repo en `master` (`61e1cc0`, PR #11 de Diario mergeado, 325 tests verdes). Sistema Faro
  Pastel en `design/system.md` (`design/motion_audit.py` valida hoy `sam-enfoque-faro` y `sam-diario-faro`).
  `lib/features/calendar/**` aún consume la API legacy de `lib/shared/ui/tokens.dart` (0 `FaroColors`). El avatar
  pixel-art con gamificación sigue parked en `odd/tasks/avatar-gamificacion.md`.
- **L3 (inventario T1).** Explorador `gentle-ai-explore` entregó mapa de los 4 archivos (2224 + 1507 + 1317 + 1007
  líneas), modelos (`Activities`, `CalendarAlarm`, `ActivityLocation`, `PlannedAlarm`), copy literal, 26 iconos
  MingCute, estados y tests (`calendar_screen_test`, `location_picker_dialog_test`, `calendar_vm*`,
  `alarm_schedule_test`). Hallazgos: `lib/features/calendar/**` no usa `FaroMotion` ni `FaroColors`; `Paz Mental ·
  78%` es un pill estático; los tests fijan 50 % (`2 de 4 logradas`) con 4 actividades el domingo 20/12/2026.

- **L4 (entrega de los 10 artboards).** Escritos en `design/sam-agenda-faro/`: `01-agenda-semanal.html` (430×1183),
  `02-agenda-diaria.html` (430×866), `03-formulario-actividad.html` (1354×2110, 3 frames: Nueva y Editar
  desplegados + validación/`Guardando…`/snacks), `04-pickers-modales.html` (1354×1912, grilla 3×2: LocationPicker
  picker y viewer, hoja de detalle, `Elegir día`, `¿Eliminar actividad?` y tarjeta de copy/leyendas),
  `05-estados.html` (1354×964: carga, error, vacíos y 7 snacks) y las cinco láminas de motion `06`–`10`
  (430×932): `06-motion-transiciones.html`, `07-motion-iconos-color.html`, `08-motion-listas.html`,
  `09-motion-carga-guardado.html`, `10-motion-gestos.html`. `design/system.md` suma la tabla «Motion · Agenda» y
  `design/motion_audit.py` valida `sam-agenda-faro` (exit 0, los 5 sheets en verde). `design.json` escrito con
  títulos, tradeoffs y alturas reales.
- **L5 (ajustes del padre y verificación).** Correcciones del padre sobre lo entregado por los writers: en `03` la
  fecha pasó al literal real del código (`Dom, 20 de Dic 2026`, meses y días abreviados de
  `activity_form_screen.dart`); en `04` la variante de `Fecha y Hora` pasó a `20 de dic, 14:00` (`_formatHour24`,
  `_kMonthsShort`) en lugar de un formato largo inventado; en `04` el `.board` es `<main>` y en `05` los rótulos de
  frame son `<header class="cap">` para completar landmarks (S8). Verificación: 10/10 artboards con hex solo de
  `design/system.md`, 0 URLs externas, `lang="es"`, `@media (prefers-reduced-motion: reduce)` y `:focus-visible`;
  capturas headless de chromium a la medida declarada de cada board (430×1183, 430×866, 1354×2110, 1354×1912,
  1354×964 y 430×932 ×5) y del `10` con `--force-prefers-reduced-motion`; `python3 design/motion_audit.py` exit 0.
  Pendiente: comentarios del usuario en el canvas y, recién con su aprobación, T10 (implementación Flutter).
- **L6 (ronda 1 de comentarios del canvas, 17/17 resueltos).** Los 17 comentarios del usuario en
  `design/sam-agenda-faro/comments.json` (16 × «se ve muy simple, mejoralo», 1 × «tiene que tener animacion» en el
  masthead de `01`, 1 × «esto mejor que solo este la X» en el botón de cerrar de la hoja de detalle de `04`) se
  aplicaron con 4 writers de superficies disjuntas sobre `01`, `02`, `03` y `04`: hero de Progreso de Hoy en
  gradiente `purple` con anillo del faro, tarjeta de semana con pills y mini-avance por día, filas de actividad con
  glow por color de etiqueta y sellos `Próxima`/`Más tarde`, header animado (sheen 1500 ms, dot 1000 ms, anillos y
  olas), header de Agenda Diaria con anillo de avance 50 %, timeline con nodos anillados, selector de color con
  preview, alarmas como tarjetas con menú de vidrio, grilla de iconos con preview grande, mapas náuticos ricos
  (gradiente, curvas, rosa de los vientos, faro, velero, boyas, derrota), `Elegir día` con resumen del mes y celdas
  de 78 px, diálogo de borrado con gradiente rosa y hoja de detalle con banda hero; `Cerrar` pasó a botón icono +
  texto. Alturas nuevas: `01` 430×1298, `03` 1354×2281 (`design.json` actualizado); `02` 430×866 y `04` 1354×1912
  sin cambios. Verificación: 10/10 boards sin hex fuera del sistema, sin URLs externas (en `04` solo `url(#…)`
  internos de gradientes SVG), duraciones solo del set permitido, `design/motion_audit.py` exit 0, capturas
  headless a la medida final (430×1298, 430×866, 1354×2281, 1354×1912) revisadas. Los 17 comentarios quedaron
  resueltos con `gentle_design_comments` y el canvas refrescado.
- **L7 (ronda 2 de comentarios del canvas, 2/2 resueltos + consistencia del frame C).** Sobre
  `03-formulario-actividad.html`: `q4chd291` (tarjeta de campos `Nombre`/`Ubicación`/`Fijar en mapa`/chip de
  coordenadas/`Notas`) y `u9iccyyi` (carrusel de medias horas) se resolvieron con tarjeta en gradiente + halo +
  sombra, labels `micro-label` con squircle tonal, inputs con profundidad y foco `lavender-deep`, `Fijar en mapa`
  prominente, chip de coordenadas tabular; y carrusel con chip de hora elegida, pill activa degradada
  `purple`/`lavender` con squircle y glow, vecinas en pills de vidrio y regla de ticks con medias horas activas
  coloreadas. El patrón se replicó en el frame B y después en el frame C (que había quedado con el estilo previo):
  el frame C pasó a 430×1100 y el board sigue en 1354×2439 (`design.json` actualizado). Verificación: hex solo del
  sistema, 0 URLs externas, duraciones del set permitido, literales intactos, `main`×3 y `header.cap`×3,
  `design/motion_audit.py` exit 0 y captura headless 1354×2439 sin overflow. Comentarios resueltos y canvas
  refrescado.
- **L8 (aprobación + implementación).** El usuario respondió «vale implementalo» al mockup ya comentado (L6–L7):
  queda aprobado como contrato visual y arrancan T10–T14 (S13–S18).
- **L9 (implementación T10–T14 entregada).** Rama `feat/faro-pastel-agenda` desde `master` (`61e1cc0`): `e108241` docs(design) artboards + tabla + audit; `7d54c5e` semanal + primitivas + test; `2d9b07e` Agenda Diaria; `20aa826` formulario; `f291ef5` LocationPicker; esta documentación (`e39361f`). Gate: `flutter analyze` sin issues, 326 tests verdes (`--concurrency=1`: 325 previos + 1 nuevo para los sellos `Próxima`/`Más tarde`), 0 `AppColors`/`AppTypography`/`AppRadii`/`AppShadows`/`AppMotion` y 0 hex en `lib/features/calendar/**`; `models/**`, `viewmodel/**` y `lib/shared/ui/**` sin tocar. Desvíos aceptados: la barra de Progreso de Hoy conserva el `LinearProgressIndicator` con `bars` 700 ms en vez de segmentos con stagger 70 ms (API que pina el test); el dock es de `salomon_shell.dart` (ya en Faro); `flex_color_picker` quedó sin uso tras la paleta Faro propia (follow-up: sacarla de `pubspec.yaml`); el formulario abre los pickers con `showDialog` + `DatePickerDialog`/`TimePickerDialog` para aplicar `sheet`/`sheetClose`.
- **Rodajas de entrega (implementación).** Cada commit de pantalla reescribe un archivo completo y supera las ~400 líneas por el tamaño real de los archivos (`calendar_screen` 2547 líneas de diff con test y primitivas, `activity_timeline_screen` 4400, `activity_form_screen` 4046, `location_picker_dialog` 1435; total ~9.3k inserciones / 3.2k eliminaciones sobre 7 archivos). Al publicar, partir en PRs encadenadas por pantalla (`gentle-ai-chained-pr`): 1) docs/design + semanal, 2) Agenda Diaria, 3) formulario, 4) picker.

