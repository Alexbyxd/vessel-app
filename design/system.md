# Sam · Design system — Faro Pastel (M3 Expressive + Liquid Glass, paleta ref5)

Fuente única de tokens: `app/DESIGN.md` (sistema **Faro Pastel**). Referencia viva de artboard: `design/sam-inicio-ref5/01-inicio-ref5.html` (Inicio 430×932). Este documento es el contrato para los próximos artboards; los artboards viejos (`sam-expressive-glass/`, `sam-home-redesign/`) son de la etapa Soft Tock.

## Colors

| Token | Valor | Uso |
| --- | --- | --- |
| `surface` | `#fcfee8` | lienzo crema |
| `surface-container-lowest` | `#ffffff` | tarjetas blancas |
| `surface-container` | `#f2f0e0` | pistas / divisores |
| `surface-container-high` | `#f4f0dc` | track segmentado |
| `surface-container-highest` | `#e7e5cb` | hairlines |
| `on-surface` | `#2b2c31` | tinta, nav negra, texto sobre pasteles |
| `on-surface-variant` | `#8a8a7f` | texto de apoyo |
| `on-surface-strong` | `rgba(43,44,49,.62)` | etiquetas sobre crema |
| `purple` | `#7a83c3` | hero |
| `purple-deep` / `purple-deepest` | `#6e78bc` / `#666fb0` | degradado del hero |
| `purple-soft` | `#8d95d6` | círculos/brillos en el hero |
| `purple-ink` | `#4b3f86` | texto sobre chip blanco del hero |
| `purple-tint` | `#dde0ff` | `%` del score |
| `lavender` | `#d9d7fb` | tile Enfoque |
| `lavender-deep` | `#807fd5` | círculo activo del dock, chip lavanda, FAB |
| `lavender-stream` / `-deep` | `#c9c6f6` / `#bbb8f4` | degradado de barras (extremo lavanda) |
| `peach` | `#f7d7b0` | tile Gastos |
| `orange` / `orange-hot` | `#f8a65f` / `#f6933f` | barras / pico |
| `orange-deep` | `#ee8d3f` | chip de icono durazno, arco del anillo |
| `pink` | `#ec6a85` | dot de campana, acentos |
| `pink-soft` / `pink-ink` | `#f9d6e0` / `#b8465f` | chip actividades / texto sobre pink-soft |
| `rose` | `#e8617f` | línea de serie del gráfico |
| `green` | `#388074` | acento verde puntual |
| `mint` / `mint-deep` / `mint-ink` | `#cde9df` / `#2f8f73` / `#1f6b50` | ánimo, dot en vivo / carita / texto y delta |
| `butter` / `butter-soft` | `#fde3b8` / `#fce1a6` | caras y roca del faro |
| `apricot` / `apricot-deep` | `#f7c9a6` / `#f3c9a9` | aro del avatar |
| `spark` | `#ffd58a` | estrellas y haz del faro |
| `face-ink` | `#7a5a2e` | trazo de la carita |
| `paper-warm` / `paper-pill` | `#f2f1da` / `#f4f0dc` | pills neutras / track |

Solo estos valores y sus alfas. Nada de colores nuevos.

## Typography

Plus Jakarta Sans en app; stack del sistema en artboards. Tabular numerals siempre.

| Token | Tamaño/línea | Peso | Tracking | Uso |
| --- | --- | --- | --- | --- |
| `display-score` | 78/70 | 900 | -0.055em | 78 % del hero |
| `headline-xl` | 30/30 | 900 | -0.035em | título de pantalla |
| `headline-card` | 26/28 | 900 | -0.03em | «Calmado» |
| `title-tile` | 23/24 | 900 | -0.04em | valores de tile |
| `title-section` | 15/20 | 850 | -0.015em | título de card |
| `title-hero` | 13.5/17 | 850 | — | nombre del faro |
| `body-md` | 11.5/16 | 700 | — | apoyo |
| `body-sm` | 11/15 | 650 | — | metadatos |
| `micro-label` | 10/13 | 800 | 0.18em (mayúsculas) | eyebrows |
| `label-xs` | 9.5/12 | 800 | — | días/unidades |

## Shapes & Spacing

- Radios: hero `38`, tarjetas `28–32`, tiles `28`, squircle `20` (FAB, pills de hora), chips `10–13`, cookie `12px 14px 12px 16px`, full `999`.
- Spacing: base 8, margen lateral 16, gaps 10–12, secciones 14.

## Glass

| Pieza | Receta |
| --- | --- |
| Dock oscuro | `rgba(43,44,49,.86)` + blur 26 · sat 170 % + borde `rgba(255,255,255,.16)` + especular `.30` |
| Claras (campana, pills) | `rgba(255,255,255,.55)` + blur 14–18 + borde `rgba(43,44,49,.08)` + especular `.95` |
| Toggle | track `rgba(255,255,255,.55)` + blur 16; thumb `on-surface` |
| FAB | `rgba(128,127,213,.78)` + blur 22 · sat 160 % + borde `rgba(255,255,255,.28)` + especular `.55` |
| Chip sobre hero | `rgba(255,255,255,.16)` + blur 10 + borde `.30` |
| Fallback | `@supports not (backdrop-filter…)` → `on-surface`, `surface-container-lowest`, `lavender-deep` |

Vidrio solo en capas flotantes y brillos de cards de color; nunca detrás de texto denso.

## Shadows

| Token | Valor |
| --- | --- |
| hero | `0 22px 34px -22px rgba(102,111,176,.9)` |
| card | `0 16px 30px -24px rgba(43,44,49,.55)` |
| dock/FAB | `0 18px 28px -18px rgba(43,44,49,.75)` |
| specular | `inset 0 1px 0 rgba(255,255,255,.95)` |

## Motion

| Token | Valor | Uso |
| --- | --- | --- |
| `press` | 140 ms `cubic-bezier(.2,0,0,1)` | ButtonScale `.96` / `.985` |
| `state` | 180 ms | íconos, thumb, morfos de estado |
| `page` | 420 ms | FadeInUp / entrada de pantalla |
| `container` | 480 ms | indicador del dock que viaja (container transform) |
| `stagger` | 60 ms | StaggeredList |
| `bars`/`ring` | 700 ms `cubic-bezier(.2,.9,.3,1.15)` | barras y anillo |
| `bounce` | 420 ms | LikeBounce (1 → 1.16 → 1) |
| `sheet` | 420 ms `cubic-bezier(.05,.7,.1,1)` | Modal bottom sheet y diálogo (emphasized decelerate); scrim 180 ms |
| `sheet-close` | 260 ms | Cierre inverso de sheet y diálogo (salida más corta que la entrada) |
| `spring` | 520 ms `cubic-bezier(.3,1.28,.52,1)` | Confirmaciones y celebración (overshoot leve); anillo/barras usan `bars`/`ring` |


`prefers-reduced-motion: reduce`: todo salta al estado final visible; ningún estado depende solo del movimiento.

## Component rules

- **Header**: avatar 46 circular con aro `apricot` y carita doodle; `Hola, Capitán 👋` (`headline-md` 20/850) + línea `⚡ Armonía: 78% · fecha`; campana de vidrio 44 con dot `pink` (LikeBounce).
- **Hero**: card `purple` radio 38 + degradado, eyebrow `micro-label`, score `display-score` + `%` en `purple-tint`, chip blanco `Tranquilo y calmo` (`purple-ink`), doodle del faro (`spark`, `pink`, `orange`, `butter`), botón circular `on-surface` con flecha, nombre `title-hero` + subtítulo, chip esmerilado `Bs. …`.
- **Tiles**: 2 columnas; chip 30 (`orange-deep` / `lavender-deep`), label 11/750 al 62 %, valor `title-tile`.
- **Card gráfico**: blanca radio 32; título + toggle `Semana/Mes`; total 28/900 + chip delta `mint`; barras píldora 26 con valor dentro; guías punteadas; línea `rose` + puntos + burbujas `+12`/`−8`; callout `on-surface` (`Bs. 82`); día activo en pill negra; micro-barra `Efectivo 68 % · Tarjeta 32 %`.
- **Card ánimo**: blanca radio 28; carita blob `mint` 52; `Calmado` `headline-card`; tag cookie `Estable`; tira de 7 días pastel con hoy anillado.
- **Card agenda**: blanca radio 28; anillo 52 (`orange-deep`) con `50%` y `2 de 4`; `2 de 4 completadas`; 2 filas con pill de hora squircle, icono pastel y check/tilde; «Ver agenda →».
- **FAB**: 56 squircle 20, vidrio lavanda, «+» blanco, `aria-label="Nuevo gasto"`.
- **Dock**: píldora 64, 16 de márgenes, vidrio oscuro; 5 destinos solo icono (Inicio, Finanzas, Enfoque, Diario, Agenda); inactivos blanco 62 %; activo círculo 42 `lavender-deep` con blanco.
- **Título de modal y diálogo**: `on-surface` `#2B2C31`, igual que el cuerpo. El usuario descartó el `purple-ink` que se probó primero: «mejor mantenelo color negro en todos».

## Motion · Finanzas (capa de animación)

Contrato de animación del feature Finanzas. Cada entrada nombra el gesto, el token y el estado final que debe verse con `prefers-reduced-motion: reduce`.

| Gesto | Receta | Estado final (reduced motion) |
| --- | --- | --- |
| Entrada de fila / card | `page` FadeInUp 8 px + `stagger` 60 ms por índice | Todo visible, sin desplazamiento |
| Hero de saldo | `page` escala+opacidad, sheen diagonal 1.5 s, barras `bars` con stagger 55 ms, anillo `ring`, pop del monto | Monto, barras, anillo y chip visibles |
| Ranking de categorías | `bars` 700 ms con stagger 70 ms, `scaleX` desde la izquierda | Barras al 100 % de su ancho |
| Meta de ahorro | `ring` 700 ms sobre el arco; barra de faltante `bars` | Anillo completo y barra en su valor |
| Sheet modal | `sheet` translateY 100 % → 0; scrim 180 ms; cierre inverso 260 ms | Sheet abierto, scrim aplicado |
| Diálogo | `sheet` scale .94 → 1 + fade; scrim 180 ms | Diálogo visible y centrado |
| Cambio de tab | FadeThrough: salida 90 ms + entrada 210 ms con `state`; thumb `container` 480 ms | Contenido del tab activo visible |
| Dock | `container` 480 ms del indicador circular; íconos `state` | Indicador en el destino activo |
| Press | `press` 140 ms: `.96` íconos/FAB, `.985` cards/filas/quick actions | Sin escala |
| Chip de categoría | `spring` 520 ms: anillo de selección expande y `squish` 1 → .94 → 1 | Chip seleccionado con su anillo |
| Tooltip ⓘ | `state` 180 ms fade + pop `.9 → 1` | Se muestra u oculta directo, sin animación |
| Campana / check | `bounce` 420 ms 1 → 1.16 → 1 | Estado final, sin rebote |
| Gráfico al alternar 3/6 meses | `state` morph de alturas, etiquetas y media; barras `bars` | Barras del rango activo con sus valores |
| Celebración | `spring` 520 ms de la card + estrellas/confeti 900 ms; check `bounce` | Card de celebración completa |
| Carga | Shimmer 1.4 s lineal en skeletons; brújula girando 1.2 s; puntos 1 s | Skeletons quietos / mensaje final |
| Error | ErrorShake 420 ms (8 px → 0) + `Reintentar` con `press` | Tarjeta de error visible |
| Pull to refresh | Arrastre con resistencia .5, brújula gira 1.2 s, snap `sheet` al soltar | Lista en estado final, brújula quieta |
| Swipe para cerrar sheet | Arrastre 1:1, umbral 30 % de alto o 900 px/s, cierre `sheet` | Sheet cerrado |
| Long-press en meta | Escala 1 → 1.04 en `state` + menú contextual `sheet` | Menú visible |
| Swipe entre tabs | SharedAxis X `page`, umbral 25 % o 600 px/s | Tab destino activo |

## Motion · Diario (capa de animación)

Contrato de animación del feature Diario. Cada entrada nombra el gesto, el token y el estado final que debe verse con `prefers-reduced-motion: reduce`.

| Gesto | Receta | Estado final (reduced motion) |
| --- | --- | --- |
| Cambio entre vistas (Resumen · Línea de Tiempo · Calendario) | FadeThrough: salida 90 ms + entrada 210 ms con `state`; el indicador del tab viaja con `container` 480 ms | Vista destino visible con su tab activo |
| Dock | `container` 480 ms del indicador circular al destino `Diario`; íconos `state` | Indicador en Diario |
| Push a Ajustes | SharedAxis X `page` 420 ms: Diario sale a la izquierda, Ajustes entra desde la derecha | Pantalla destino activa |
| Entrada escalonada del Resumen | `page` FadeInUp 8 px + `stagger` 60 ms por sección (masthead → chips → tabs → tarjeta de hoy → ánimos → stats → recientes) | Todo visible sin desplazamiento |
| Filas de Entradas Recientes y timeline | `stagger` 60 ms por fila + press `.985` + chevron 2 px | Filas visibles y en reposo |
| Grilla del calendario | `stagger` 60 ms por celda; emojis de ánimo con `bounce` 420 ms al entrar; selección con anillo `state` y emoji `bounce` | Grilla completa, día seleccionado con su emoji |
| Selección de ánimo | Chip seleccionado con `spring` 520 ms (overshoot + anillo); icono con `bounce` 420 ms 1 → 1.16 → 1; gradiente del header del editor morph con `state` 180 ms | Chip seleccionado con su color y gradiente |
| `_MoodChip` del dashboard | `TweenSequence` 1.0 → 1.16 → 0.95 → 1.0 en 420 ms con el anillo del ánimo | Chip en escala 1 con el anillo |
| Icono en squircle tonal | Icono con `state` 180 ms y squircle con `press` `.96` | Icono y squircle visibles |
| Tabs y filtros | `AnimatedContainer` con `state` 180 ms; activo con `mgc_down_line` | Filtro activo aplicado |
| Barra de stats del mes | `bars` 700 ms con `stagger` 70 ms (`scaleX` desde la izquierda) | Barras al 100 % de su valor |
| Editor y detalle | `sheet` 420 ms `cubic-bezier(.05,.7,.1,1)` scale .94 → 1 + fade; scrim 180 ms; cierre inverso 260 ms | Diálogo visible y centrado |
| Confirmación `¿Eliminar bitácora?` | `sheet` + `spring` 520 ms en el botón de peligro | Diálogo visible |
| Vidrio al abrir el editor | Blur y saturación del fondo profundizan con `state` 180 ms | Fondo atenuado y difuso |
| Snacks de guardado | `sheet` 420 ms de la pill de vidrio + check con `bounce`; `aria-live` | Snack visible |
| Validación | `ErrorShake` 420 ms (8 px → 0) en el campo y `aria-invalid` | Campo con su error visible |
| Quick-post | `press` + `bounce` del icono de envío, colapso de la barra con `sheet`, `numPop` del contador con `state` 180 ms | Barra en reposo y snack visible |
| Carga | Shimmer 1.4 s lineal en tarjeta de hoy, fila de chips y filas de entrada | Skeletons quietos |
| Error de carga | `ErrorShake` 420 ms + `Reintentar` con `press` | Tarjeta de error visible |
| Latido del faro | Dot `EN TIEMPO REAL` latiendo 1 s + sheen diagonal del masthead 1.5 s | Faro y dot encendidos, quietos |
| Swipe entre vistas | SharedAxis X `page` 420 ms, umbral 25 % o 600 px/s | Vista inicial activa |
| Swipe de mes en el calendario | `state` 180 ms del bloque de grilla; flechas y teclado como alternativa | Mes elegido visible |
| Scrim / Escape | Cierre `sheet` inverso 260 ms | Diálogo cerrado |
| Scroll con dock | Dock se oculta/reaparece con `state` 180 ms (`extendBody`) | Contenido desplazado, dock visible |

## Motion · Enfoque (capa de animación)

Contrato de animación del feature Enfoque. Cada entrada nombra el gesto, el token y el estado final que debe verse con `prefers-reduced-motion: reduce`.

| Gesto | Receta | Estado final (reduced motion) |
| --- | --- | --- |
| Entrada de secciones | `page` FadeInUp 8 px + `stagger` 60 ms por índice (masthead → chips → hero → tiles → avatar → sliders → sesiones) | Todo visible, sin desplazamiento |
| Hero del bloque | `page` escala+opacidad, sheen diagonal 1.5 s, arco del gauge `ring`, pop del timer | Timer, arco y chip visibles |
| Fase del bloque (reposo → navegando → descanso) | FadeThrough: salida 90 ms + entrada 210 ms con `state` en chip, subtítulo e icono del gauge | Chip y subtítulo de la fase activa |
| Timer | Dígitos tabulares (`tabularFigures`), sin animación de ancho; `numPop` 1 → 1.06 → 1 al cambiar de fase | Timer de la fase activa |
| Press | `press` 140 ms: `.96` botones Iniciar/Pausar/Reanudar/Abandonar, `.985` filas de sesión; especular que aparece | Sin escala |
| Play / pausa | Morph de icono y etiqueta (`Iniciar` → `Pausar` → `Reanudar`) con `state` 180 ms | Etiqueta e icono del estado actual |
| Chip de estado | `spring` 520 ms pop con anillo al cambiar de fase | Chip de la fase activa |
| Slider de duración | Thumb crece y aparece el value indicator (`state` 180 ms); chip de valor con `numPop` al soltar | Thumb y chip en su valor |
| Velero del avatar | Bobbing de olas: suave en reposo, más fuerte navegando, quieto con ancla en pausa, amarrado en el muelle en descanso | Velero quieto en su pose |
| Tiles de stats | Count-up corto del valor y entrada del caption con `state` 180 ms | Valores y captions finales |
| Filas de sesiones de hoy | `stagger` 60 ms por fila + press `.985` | Todas las filas visibles |
| Check de sesión | `bounce` 420 ms 1 → 1.16 → 1 al entrar una `Sesión completada` | Check en su tamaño final |
| Latido del faro | Haz del doodle (`beamSweep`) + dot `EN TIEMPO REAL` latiendo 1 s + estrellas `twinkle` | Faro y dot quietos, encendidos |
| Link «Ver todo ›» | Chevron se desplaza 2 px y el texto cambia de tono con `state` | Link en reposo |
| Sheet «Bitácora completa» | `sheet` translateY 100 % → 0; scrim 180 ms; cierre inverso 260 ms | Sheet abierto, scrim aplicado |
| Diálogos (abandonar, detalle de sesión) | `sheet` scale .94 → 1 + fade; scrim 180 ms | Diálogo visible y centrado |
| Vidrio al abrir hoja | Blur y saturación del fondo profundizan con `state` 180 ms | Fondo atenuado y difuso |
| Push a Ajustes | SharedAxis X `page` 420 ms: Enfoque sale a la izquierda, Ajustes entra desde la derecha; al volver se invierte | Pantalla destino activa |
| Hundimiento (Tormenta) | 2500 ms: las olas suben, el velero se inclina y se hunde; chip `Tormenta` y subtítulo `La travesía se está hundiendo...` | Estado de tormenta visible con el velero hundido |
| Carga | Shimmer 1.4 s lineal en skeletons 2×86, 150×22 y 3×62 | Skeletons quietos |
| Error | ErrorShake 420 ms (8 px → 0) + `Reintentar` con `press` | Tarjeta de error visible |
| Swipe para cerrar hoja | Arrastre 1:1, umbral 30 % de alto o 900 px/s, cierre `sheet` | Sheet cerrado |
| Arrastre de slider | Drag con snap a divisiones (5–60 paso 5 / 1–20) y value indicator; alternativa con flechas | Valor elegido aplicado |
| Dock | `container` 480 ms del indicador circular; íconos `state` | Indicador en el destino activo |
| Scroll con dock flotante | Columna scrollea bajo el dock de vidrio (`extendBody`) con `state` | Contenido desplazado, dock fijo |

## Motion · Agenda (capa de animación)

Contrato de animación del feature Agenda. Cada entrada nombra el gesto, el token y el estado final que debe verse con `prefers-reduced-motion: reduce`.

| Gesto | Receta | Estado final (reduced motion) |
| --- | --- | --- |
| Entrada de la pantalla semanal | `page` FadeInUp 8 px + `stagger` 60 ms por sección (masthead → semana → progreso → encabezado → filas → FAB → dock) | Todo visible, sin desplazamiento |
| Dock | `container` 480 ms del indicador circular al destino `Agenda`; íconos `state` 180 ms | Indicador en Agenda |
| Push a Agenda Diaria | SharedAxis X `page` 420 ms: Agenda sale a la izquierda, Agenda Diaria entra desde la derecha; al volver se invierte | Pantalla destino activa |
| Push a Ajustes | SharedAxis X `page` 420 ms; `Volver` invierte con `page` | Pantalla destino activa |
| Cambio de día (tira de días) | Pill activa `AnimatedContainer` con `state` 180 ms; contenido FadeThrough salida 90 ms + entrada 210 ms | Día elegido con su pill y contenido |
| Cambio de semana / mes | `state` 180 ms del bloque de semana y re-`stagger` 60 ms de las filas con `page` | Semana/mes elegido visible con sus filas |
| Hoja de detalle · Elegir día · LocationPicker | `sheet` 420 ms `cubic-bezier(.05,.7,.1,1)` translateY 100 % → 0 o scale .94 → 1 + fade; scrim 180 ms; cierre inverso `sheet` 260 ms | Hoja/diálogo visible y centrado |
| Diálogo `¿Eliminar actividad?` | `sheet` 420 ms + `spring` 520 ms en el botón `Eliminar` | Diálogo visible |
| Vidrio al abrir hoja/diálogo | Blur y saturación del fondo profundizan con `state` 180 ms | Fondo atenuado y difuso |
| Press | `press` 140 ms: `.96` FAB, botones y checks; `.985` filas de actividad y días | Sin escala |
| Check de completado | `bounce` 420 ms con `TweenSequence` 1 → 1.18 → .94 → 1 y re-`stagger` de la barra de progreso (`bars` 700 ms) | Check en 1 y barra en su valor |
| Barra de Progreso de Hoy | `bars` 700 ms (`scaleX` desde la izquierda) con `stagger` 70 ms | Barra al 100 % de su valor |
| Pill `Paz Mental · 78%` | Sheen diagonal 1500 ms + dot `live` latiendo 1000 ms | Pill y dot quietos, encendidos |
| Selección de color de etiqueta | Chip seleccionado con `spring` 520 ms (anillo que expande, squish 1 → .94 → 1); barra lateral de la fila y squircle morph con `state` 180 ms | Swatch con su anillo y color aplicado |
| Selección de ícono | Icono `bounce` 420 ms 1 → 1.16 → 1; squircle `press` `.96` + `state` 180 ms | Icono elegido en su squircle |
| Grilla de iconos 6 columnas | `stagger` 60 ms por celda al entrar (`page` FadeInUp 8 px) | Grilla completa |
| Tira de días y dots de actividad | Dot con `bounce` 420 ms al entrar; números `state` 180 ms | Días y dots visibles |
| Filas de actividad | `stagger` 60 ms por fila + press `.985` + `state` 180 ms del aria-check | Filas visibles y en reposo |
| Swipe-to-dismiss de fila | Arrastre 1:1; umbral 30 % del ancho o 900 px/s → colapso `sheet` 420 ms → diálogo de confirmación | Fila colapsada o diálogo visible |
| Timeline de Agenda Diaria | Tarjetas con `stagger` 60 ms (`page`), nodos de la regla que escalan con `state` 180 ms, columna de horas `state` | Timeline completa con sus nodos |
| Grilla de `Elegir día` | `stagger` 60 ms por celda; día seleccionado con anillo `state` 180 ms | Grilla completa, día seleccionado |
| Dropdown de alarma (`minutos`…`meses`) | `sheet` 420 ms del menú + `state` 180 ms del valor elegido | Menú cerrado con el valor nuevo |
| Snacks (`Actividad creada exitosamente.` etc.) | `sheet` 420 ms de la pill de vidrio + check con `bounce` 420 ms; `aria-live` | Snack visible |
| Validación (`El nombre de la actividad es obligatorio.`) | ErrorShake 420 ms (8 px → 0) en el campo y `aria-invalid` | Campo con su error visible |
| Guardando… | Spinner/dots 1000 ms + `state` 180 ms del botón; barra fija con `sheet` | Botón en estado de guardado |
| Carga | Shimmer 1400 ms lineal en skeletons de masthead, semana, progreso, filas y timeline | Skeletons quietos |
| Error de carga | ErrorShake 420 ms (8 px → 0) + `Reintentar` con `press` | Tarjeta de error visible |
| Swipe de día / semana | Arrastre horizontal 1:1, umbral 25 % o 600 px/s, snap `sheet` 420 ms; flechas y teclado como alternativa | Día/semana elegido visible |
| Mapa del LocationPicker | Paneo 1:1 con inercia y pinch zoom; botones `Acercar`/`Alejar`/`Centrar` con `state` 180 ms; pin que cae con `bounce` 420 ms; sugerencias `sheet` 420 ms | Mapa en su pose con el pin puesto |
| Swipe para cerrar hoja (detalle, `Elegir día`, picker) | Arrastre 1:1, umbral 30 % de alto o 900 px/s, cierre `sheet` 260 ms | Hoja cerrada |
| Scrim / Escape | Cierre `sheet` inverso 260 ms | Diálogo cerrado |
| Scroll con dock flotante | Dock se oculta/reaparece con `state` 180 ms (`extendBody`) | Contenido desplazado, dock visible |
| Alarma del sistema (planner) | Sin animación nueva: ids `activityId*10+i` hasta 10 alarmas, hasta 10 cancelaciones por actividad | — |

## Motion · Ajustes (capa de animación)

Contrato de animación del feature Ajustes. Cada entrada nombra el gesto, el token y el estado final que debe verse con `prefers-reduced-motion: reduce`.

| Gesto | Receta | Estado final (reduced motion) |
| --- | --- | --- |
| Push a Ajustes | SharedAxis X `page` 420 ms desde Inicio / Diario / Enfoque / Agenda: Ajustes entra desde la derecha, la pantalla origen sale a la izquierda; volver invierte | Ajustes activa |
| Masthead de vidrio | Entrada con `page` FadeInUp 8 px y sheen diagonal 1500 ms sobre el título; dot `LOCAL` latiendo 1000 ms | Masthead y dot encendidos, quietos |
| Reveal de secciones | `page` FadeInUp 8 px + `stagger` 60 ms por índice (masthead → alertas → perfil → finanzas → datos → peligro → acerca). Claves estables `settings_section_fade_0..4` | Todo visible, sin desplazamiento |
| Alertas de éxito/error | `sheet` 420 ms de la pill + icono con `bounce` 420 ms; cierre con `sheet-close` 260 ms; `aria-live` | Alerta visible o cerrada |
| Press | `press` 140 ms: `.96` botones de ícono, chips, FAB-less actions; `.985` tiles de `Datos y respaldo` y tarjetas | Sin escala |
| Chip de moneda (`Bs.` `$` `USD` `EUR` `€` `S/.`) | `AnimatedContainer` con `state` 180 ms del fondo/anillo y `spring` 520 ms del check al seleccionar | Chip activo con su anillo |
| Chip `Sin límite` | `state` 180 ms del chip y `sheet` 420 ms del colapso del campo de límite a pill | Chip activo y campo vacío/colapsado |
| Campo de límite mensual | Foco con `state` 180 ms (anillo `lavender-deep`); error con ErrorShake 420 ms (8 px → 0) y `aria-invalid` | Campo con su valor y su error si lo hay |
| Tiles de `Datos y respaldo` | `stagger` 60 ms por fila + press `.985` + chevron que se desplaza 2 px con `state` 180 ms | Tiles visibles y en reposo |
| Tamaño en disco (`Calculando…`) | Shimmer 1400 ms en el bloque + dots latiendo 1000 ms; al resolver, `state` 180 ms del valor | Skeletons quietos / valor final |
| Copiar JSON | `press` + `bounce` 420 ms del icono de copiar; snack `sheet` 420 ms con `aria-live` | Snack visible, icono en reposo |
| Hojas (`Editar perfil`, `Copia generada`, `Restaurar`, `¿Restablecer?`) | `sheet` 420 ms `cubic-bezier(.05,.7,.1,1)` translateY 100 % → 0; scrim 180 ms; cierre `sheet-close` 260 ms | Hoja abierta, scrim aplicado |
| Date picker (`Fecha de nacimiento`) | `sheet` 420 ms del diálogo + `state` 180 ms del valor de fecha elegido en la fila | Fecha elegida visible |
| Vidrio al abrir hoja | Blur y saturación del fondo profundizan con `state` 180 ms | Fondo atenuado y difuso |
| Perfil actualizado | `spring` 520 ms de la tarjeta de perfil + `bounce` 420 ms del avatar al confirmar | Tarjeta en reposo con el nombre nuevo |
| Confirmación `¿Restablecer de Fábrica?` | `sheet` 420 ms + `spring` 520 ms del botón `Sí, borrar todo`; `Cancelar` con foco inicial | Diálogo visible |
| Reset ejecutado | Salida `page` 420 ms hacia `/onboarding` con el copy de éxito como snack `sheet` 420 ms | Onboarding activo |
| Validación (`El nombre no puede estar vacío.`, `Ingresa una edad válida.`, `El contenido JSON está vacío.`, `Ingresá un monto de presupuesto válido.`) | ErrorShake 420 ms (8 px → 0) en el campo + `aria-invalid` + `aria-live` del mensaje | Campo con su error visible |
| Snackbars (`JSON copiado al portapapeles.`, `CSV guardado en: $path`, mensajes del VM) | `sheet` 420 ms de la pill de vidrio + check con `bounce` 420 ms; `aria-live` | Snack visible |
| Pull to refresh | Arrastre con resistencia .5, faro/velero girando 1400 ms, snap `sheet` 420 ms al soltar `loadSettings()` | Lista en estado final, indicador quieto |
| Swipe para cerrar hoja / date picker | Arrastre 1:1, umbral 30 % de alto o 900 px/s, cierre `sheet-close` 260 ms | Hoja cerrada |
| Scrim / Escape | Cierre `sheet-close` inverso 260 ms | Diálogo cerrado |
| Scroll de la pantalla | Columna scrollea bajo el masthead de vidrio flotante con `state` 180 ms del blur/sombra | Contenido desplazado, masthead fijo |

## Motion · Onboarding (capa de animación, inspirada en `referencias/video/onboardign.mp4`)

Contrato de animación del feature Onboarding, traducido del video al sistema Faro Pastel claro. Cada entrada nombra el gesto, el token y el estado final que debe verse con `prefers-reduced-motion: reduce`.

| Gesto | Receta | Estado final (reduced motion) |
| --- | --- | --- |
| Entrada de paso (cambio de contenido) | FadeThrough: salida 90 ms + entrada 210 ms con `state`; `page` 420 ms opacidad+desplazamiento 8 px | Paso activo visible |
| Fly-in de la constelación | Cada tarjeta náutica entra desde un offset disperso con `page` 420 ms (escala .82 → 1 + `state` de opacidad) y `stagger` 60 ms por índice; la pill central aparece al último | Constelación ya ensamblada en pose estática |
| Órbita / flote de la constelación | Rotación y flote lentos en segundos (`s`, p. ej. 14 s y 9 s por tarjeta) con `prefers-reduced-motion` apagado; tarjetas con rotaciones base distintas | Constelación quieta en pose ensamblada |
| Pill central que brilla (`Analysing`-style) | Sheen 1500 ms + halo pulsando con latido 1000 ms; al completar la escena, `bounce` 420 ms | Pill visible, sin pulso |
| Zoom-through entre pasos | `page` 420 ms: las tarjetas escalan 1 → 1.9 hacia la cámara con opacidad → 0 y la escena siguiente entra con `state` 180 ms | Paso siguiente completo en su pose |
| Auto-etiquetas (chips pop) | Chips de vidrio con `spring` 520 ms (escala .6 → 1 con overshoot) y `stagger` 60 ms; icono con `bounce` 420 ms | Chips visibles en su lugar |
| Nube de tarjetas + barra de búsqueda/filtro | Al entrar, barra con `state` 180 ms (foco `lavender-deep`); el texto se escribe; al filtrar, las tarjetas que quedan se reacomodan con `state` 180 ms y `stagger` 60 ms; las descartadas se atenúan y salen con 210 ms | Nube filtrada con su barra y resultados |
| Pills de progreso (`Perfil` `Tesorería` `Bitácora`) | `AnimatedContainer` con `state` 180 ms; paso completado con check `bounce` 420 ms | Pills con sus estados finales |
| Reveal de campos del paso | `page` 420 ms FadeInUp 8 px + `stagger` 60 ms por bloque (header → campo → campo → botón) | Todo visible |
| Press | `press` 140 ms: `.96` botones de ícono y pills, `.985` filas y chips | Sin escala |
| Validación de paso (`El nombre no puede estar vacío.`, `La edad es obligatoria.`, `La edad no puede ser negativa.`, `La fecha de nacimiento es obligatoria.`) | ErrorShake 420 ms (8 px → 0) en el campo + `aria-invalid` + alerta `aria-live` con `sheet` 420 ms de entrada | Campo con su error visible |
| Date picker (`Seleccionar fecha de nacimiento`) | `sheet` 420 ms del diálogo + scrim 180 ms; cierre `sheet-close` 260 ms; valor elegido con `state` 180 ms | Fecha elegida visible |
| Botón `Continuar` → `Finalizar` | `state` 180 ms de la etiqueta y del ancho; `Guardando...` con dots latiendo 1000 ms y botón deshabilitado | Botón en estado final (`Finalizar` o `Guardando...`) |
| Snack `¡Bienvenido a bordo, $name! ⛵` | `sheet` 420 ms de la pill de vidrio + check `bounce` 420 ms; `aria-live` | Snack visible |
| Swipe entre pasos | Arrastre horizontal 1:1, umbral 25 % o 600 px/s, snap `sheet` 420 ms; alternativa `Atrás`/`Continuar` | Paso elegido visible |
| Arrastre de la constelación | Arrastre 1:1 con leve inercia y vuelta a la pose con `spring` 520 ms; alternativa sin gesto | Constelación en su pose |
| Scroll con footer de vidrio `extendBody` | La columna scrollea bajo el footer flotante; blur/sombra del footer con `state` 180 ms | Contenido desplazado, footer fijo |

## Motion · Splash (capa de animación)

Contrato de animación del feature Splash (pantalla de espera del faro). Cada entrada nombra el gesto, el token y el estado final que debe verse con `prefers-reduced-motion: reduce`.

| Gesto | Receta | Estado final (reduced motion) |
| --- | --- | --- |
| Entrada escalonada de la portada | `_FadeInUp`: coreografía 1600 ms con intervalos de 180 ms y 600 ms por bloque, `pageCurve`; 4 bloques: faro (squircle + loader) → `Vessel` → hairline + eyebrow → subtítulo → grupo de progreso | Todo visible en su lugar, opacidad 1 |
| Hairline degradado | Barrido de brillo 1500 ms (sheen diagonal) una vez al entrar; reposo con el degradado `lavender`/`purple`/`transparent` | Línea visible en reposo |
| Faro — arco del anillo | Anillo de 270° con arco degradado avanzando en 1400 ms lineal en bucle; en reduced motion fijo a 0.62 | Arco quieto en 0.62 |
| Faro — haz de la lámpara | Cuña de luz oscilando ±17° con vaivén de 2.8 s (`s`) `easeInOut`; en reduced motion en 0° | Haz en 0°, lámpara encendida |
| Faro — lámpara y halo | Núcleo de la lámpara latiendo 1000 ms y halo del squircle respirando con `state` 180 ms; destellos `spark` con `bounce` 420 ms al entrar | Lámpara y halo estáticos |
| Squircle del hero | Flote vertical suave en bucle de 4.2 s (`s`) y especular; press no aplica (sin tap) | Squircle en su pose |
| Olas del mar (3 capas) | `SplashSeaPainter` con traslación horizontal en bucle de 18 s (`s`, capas a distinta fase y velocidad); espuma con brillo 1500 ms | Tres olas quietas en su fase final |
| Destellos y estrellas | Estrellas `spark` y reflejos de marea titilando 1000 ms con `stagger` 60 ms | Destellos fijos |
| Barra de progreso | Segmento deslizante 1800 ms ida y vuelta (`easeInOut`) dentro de la pista de 156×4; en reduced motion al 62 % | Barra quieta al 62 % |
| `Preparando tu puerto…` | Puntos latiendo 1000 ms + `aria-live` con el estado de carga | Texto visible y quieto |
| Pill de vidrio del footer | Sheen 1500 ms sobre `100% Local-First`; coordenadas `Rumbo sereno · 34° 36′ S, 58° 22′ W` tabulares con `state` 180 ms | Pill visible en reposo |
| Salida a `/onboarding` o `/home` (2800 ms) | Transición `page` 420 ms: el faro escala 1 → 1.18 y se desvanece mientras la pantalla siguiente entra con `state` 180 ms (`context.go`) | Pantalla destino activa sin animación |
| Pausa / reanudación (ciclo de vida) | `AppLifecycleState` pausa todos los `AnimationController` y los reanuda desde la misma fase con `state` 180 ms; sin saltos | Pose estática de espera |
| Sin gestos (pantalla de espera) | No hay swipe/tap: la única salida es el temporizador de 2800 ms y el perfil; `SystemUiOverlayStyle` transparente fijo | Sin interacción requerida |

## Avatar pixel-art chibi 32×48 (paleta indexada)

Sprite chibi de **32×48 art px** (S4): cabeza grande (ocupa las filas 4–22), cuerpo corto. **Dos cuerpos base por género**: `body_fem` («Capitana», pelo largo ondulado y lentes como la referencia del usuario) y `body_masc` («Capitán», versión chico). El cuerpo es fijo —no se edita ni se escala—; se cambia la base, el pelo, la ropa y los accesorios.

Cada pieza es un mapa de píxeles indexado: `0` = transparente y `1`–`15` = esta paleta (15 tonos: 3 de piel, 1 pizarra nuevo y 2 de tela nuevos). El mapa canónico de los artboards es `AV32` (32 columnas × 48 filas, un dígito hex por píxel).

| Índice | Uso | Hex | Origen |
| --- | --- | --- | --- |
| 0 | transparente | — | — |
| 1 | tinta, contorno, pelo oscuro, hoodie y zapatillas negras | `#2b2c31` | `on-surface` |
| 2 | piel clara | `#f7d7b0` | `peach` |
| 3 | piel media / sombra | `#f3c9a9` | `apricot-deep` |
| 4 | piel morena | `#dfa878` | nuevo `avatar-skin-tan` |
| 5 | gris pizarra: pantalón, pliegues, brillo del pelo oscuro | `#4a4a52` | nuevo `avatar-slate` |
| 6 | castaño (pelo, cuero) | `#7a5a2e` | `face-ink` |
| 7 | blanco: ojos, suela, remera, ropa interior | `#ffffff` | `surface-container-lowest` |
| 8 | rubio / brillo | `#ffd58a` | `spark` |
| 9 | rosa: rubor, boca, acentos | `#ec6a85` | `pink` |
| 10 | durazno: ropa cálida | `#f8a65f` | `orange` |
| 11 | lavanda: ropa fría | `#807fd5` | `lavender-deep` |
| 12 | morado: exclusivo | `#4b3f86` | `purple-ink` |
| 13 | verde menta: ropa | `#2f8f73` | `mint-deep` |
| 14 | marino: jean | `#3a4a7a` | nuevo `avatar-navy` |
| 15 | rojo óxido: pelo rojo, acentos | `#b8563f` | nuevo `avatar-rust` |

Frames de pose y expresión en `AV32`: overlays de cara `eyes_blink` (parpadeo), `eyes_happy` (celebrar) y `face_sad` (tormenta), que van justo después de `body`; y **`arms_up`** (brazos levantados con manos arriba, piel media `3`), que va **arriba de todo** (después de `eyewear`), junto con las variantes de top `top_hoodie_negro_arms_up` y `top_remera_blanca_arms_up` (el torso sin las mangas caídas, para que la manga no quede colgando). Un top sin variante `_arms_up` usa su mapa normal como fallback. El resto del movimiento del cuerpo se hace con transforms en pasos de art pixel.

Escalas enteras y tamaños de uso: **1× = 32×48** (badges 44/46/48/52 y hoja 44), **2× = 64×96** (miniaturas de la grilla del catálogo y card 68/78), **3× = 96×144** (preview del vestidor), **6× = 192×288** (lámina de anatomía). Render sin antialias (`shape-rendering="crispEdges"` / `FilterQuality.none`), art pixel siempre entero.

Capas de atrás hacia adelante: `body` → `bottom` → `top` → `shoes` → `hair` → `eyewear` → `hat` → `accessory`.

## Motion · Avatar y créditos (capa de animación)

Contrato de animación del feature Avatar por capas y créditos. Cada entrada nombra el gesto, el token y el estado final que debe verse con `prefers-reduced-motion: reduce`.

| Gesto | Receta | Estado final (reduced motion) |
| --- | --- | --- |
| Equipar una pieza | `state` 180 ms de crossfade en la capa del sprite + `bounce` 420 ms del chip de la pieza + `press` 140 ms `.96` del chip | Pieza puesta, chip seleccionado, sin escala |
| Cambiar de slot | `state` 180 ms de la tab activa + `stagger` 60 ms por pieza de la grilla + `page` 420 ms FadeInUp 8 px | Slot activo con su grilla completa |
| Abrir el catálogo | `page` 420 ms FadeInUp 8 px + `stagger` 60 ms por tarjeta de pieza | Grilla visible |
| Pieza bloqueada (candado + precio) | Candado con `state` 180 ms al enfocar + `bounce` 420 ms del chip de precio al abrir su ficha | Candado y precio visibles, en reposo |
| Desbloquear una pieza | `press` 140 ms del botón → `bounce` 420 ms (candado → check) → `stagger` 60 ms de los destellos `spark` | Pieza desbloqueada con su check |
| Compra sin saldo suficiente | ErrorShake 420 ms (8 px → 0) del botón + `aria-invalid` + snack `sheet` 420 ms | Botón con su error y snack visible |
| Ficha de compra | `sheet` 420 ms `cubic-bezier(.05,.7,.1,1)` translateY 100 % → 0, scrim 180 ms; cierre `sheet-close` 260 ms | Ficha abierta con su precio |
| Toast de créditos «+X créditos · razón» | `sheet` 420 ms de la pill de vidrio + contador con `bars` 700 ms del saldo + icono con `bounce` 420 ms; cierre `sheet-close` 260 ms; `aria-live` | Toast visible con el saldo final, sin contador |
| Saldo de créditos en el header del vestidor | `bars` 700 ms del número al cambiar + `state` 180 ms del chip | Saldo final quieto |
| Anillo de racha de 7 días | `ring` 700 ms `cubic-bezier(.2,.9,.3,1.15)` del arco + `stagger` 60 ms de los días | Anillo completo con su número final |
| Movimientos (historial de créditos) | `page` 420 ms + `stagger` 60 ms por fila; cada fila `state` 180 ms al entrar | Lista completa visible |
| Avatar grande en el vestidor (peana 3D) | Rotación CSS 3D `rotateY` en bucle lento (segundos) + `bounce` 420 ms al equipar | Avatar de pie en pose fija |
| Press general | `press` 140 ms: `.96` botones de ícono y chips, `.985` tarjetas y filas | Sin escala |
| Scroll del catálogo | La grilla scrollea bajo el header de vidrio con `state` 180 ms del blur/sombra | Contenido desplazado, header fijo |
| Avatar en reposo (idle) | Respiración: el sprite sube y baja 1 art px en bucle de 2.4 s (`s`) con `easeInOut`; la cabeza oscila ±1 art px con `state` 180 ms | Avatar quieto en su pose base |
| Parpadeo | Cada 4 s (`s`) se cambia el overlay de cara a `eyes_blink` durante 180 ms (`state`) y vuelve a los ojos abiertos | Ojos abiertos |
| Equipar en vivo | La capa nueva entra con opacidad 0 → 1 en `state` 180 ms y cae 2 art px → 0 con `bounce` 420 ms; el avatar entero hace un saltito de 3 art px con `spring` 520 ms; destellos `spark` con `stagger` 60 ms | Prenda puesta, avatar en reposo |
| Desbloquear / celebrar | Overlays `eyes_happy` y `arms_up` (con el top `_arms_up`) durante `bounce` 420 ms + salto de 3 art px con `spring` 520 ms + destellos `stagger` 60 ms | Cara feliz y manos arriba visibles, avatar en reposo |
| Racha perdida / tormenta | Overlay `face_sad` + shake horizontal de ±1 art px con `state` 180 ms repetido dentro de `bounce` 420 ms e inclinación de 2° | Cara triste visible, avatar quieto |
| Navegando (enfoque activo) | Bob vertical de 1 art px en bucle de 1.6 s (`s`) | Avatar en su pose base |
| Reduced motion | Sin animación corporal: pose base con ojos abiertos; las caras de estado se muestran fijas | Pose base estática |
