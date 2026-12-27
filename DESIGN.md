---
name: Faro Pastel
style: Material 3 Expressive + Liquid Glass (paleta ref5)
colors:
  surface: '#fcfee8'
  surface-container-lowest: '#ffffff'
  surface-container: '#f2f0e0'
  surface-container-high: '#f4f0dc'
  surface-container-highest: '#e7e5cb'
  on-surface: '#2b2c31'
  on-surface-variant: '#8a8a7f'
  on-surface-strong: 'rgba(43,44,49,0.62)'
  outline-variant: '#e7e5cb'
  purple: '#7a83c3'
  purple-soft: '#8d95d6'
  purple-deep: '#6e78bc'
  purple-deepest: '#666fb0'
  on-purple: '#ffffff'
  purple-ink: '#4b3f86'
  purple-tint: '#dde0ff'
  lavender: '#d9d7fb'
  lavender-deep: '#807fd5'
  lavender-stream: '#c9c6f6'
  lavender-stream-deep: '#bbb8f4'
  peach: '#f7d7b0'
  orange: '#f8a65f'
  orange-deep: '#ee8d3f'
  orange-hot: '#f6933f'
  pink: '#ec6a85'
  pink-soft: '#f9d6e0'
  pink-ink: '#b8465f'
  rose: '#e8617f'
  green: '#388074'
  mint: '#cde9df'
  mint-deep: '#2f8f73'
  mint-ink: '#1f6b50'
  butter: '#fde3b8'
  butter-soft: '#fce1a6'
  apricot: '#f7c9a6'
  apricot-deep: '#f3c9a9'
  spark: '#ffd58a'
  face-ink: '#7a5a2e'
  paper-warm: '#f2f1da'
  paper-pill: '#f4f0dc'
  avatar-skin-tan: '#dfa878'
  avatar-slate: '#4a4a52'
  avatar-navy: '#3a4a7a'
  avatar-rust: '#b8563f'
typography:
  display-score:
    fontFamily: Plus Jakarta Sans
    fontSize: 78px
    fontWeight: '900'
    lineHeight: 0.9
    letterSpacing: -0.055em
  headline-xl:
    fontFamily: Plus Jakarta Sans
    fontSize: 30px
    fontWeight: '900'
    lineHeight: 30px
    letterSpacing: -0.035em
  headline-card:
    fontFamily: Plus Jakarta Sans
    fontSize: 26px
    fontWeight: '900'
    lineHeight: 28px
    letterSpacing: -0.03em
  title-tile:
    fontFamily: Plus Jakarta Sans
    fontSize: 23px
    fontWeight: '900'
    lineHeight: 24px
    letterSpacing: -0.04em
  title-section:
    fontFamily: Plus Jakarta Sans
    fontSize: 15px
    fontWeight: '850'
    lineHeight: 20px
    letterSpacing: -0.015em
  title-hero:
    fontFamily: Plus Jakarta Sans
    fontSize: 13.5px
    fontWeight: '850'
    lineHeight: 17px
  body-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 11.5px
    fontWeight: '700'
    lineHeight: 16px
  body-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 11px
    fontWeight: '650'
    lineHeight: 15px
  micro-label:
    fontFamily: Plus Jakarta Sans
    fontSize: 10px
    fontWeight: '800'
    lineHeight: 13px
    letterSpacing: 0.18em
  label-xs:
    fontFamily: Plus Jakarta Sans
    fontSize: 9.5px
    fontWeight: '800'
    lineHeight: 12px
rounded:
  sm: 0.75rem
  md: 1rem
  squircle: 1.25rem
  lg: 1.375rem
  xl: 1.75rem
  card: 1.875rem
  hero: 2.375rem
  cookie: 12px 14px 12px 16px
  full: 9999px
spacing:
  base: 8px
  container-padding: 16px
  stack-gap: 10px
  card-gap: 12px
  section-top: 14px
motion:
  press: 140ms cubic-bezier(0.2, 0, 0, 1)
  state: 180ms cubic-bezier(0.2, 0, 0, 1)
  page: 420ms cubic-bezier(0.2, 0, 0, 1)
  container: 480ms cubic-bezier(0.2, 0, 0, 1)
  stagger: 60ms
  bars: 700ms cubic-bezier(0.2, 0.9, 0.3, 1.15)
  ring: 700ms cubic-bezier(0.2, 0.9, 0.3, 1.15)
  bounce: 420ms
glass:
  blur: 26px
  blur-small: 14px
  blur-medium: 22px
  saturation: 170%
  dark-tint: rgba(43, 44, 49, 0.86)
  light-tint: rgba(255, 255, 255, 0.55)
  lavender-tint: rgba(128, 127, 213, 0.78)
  hero-tint: rgba(255, 255, 255, 0.16)
  border-dark: rgba(255, 255, 255, 0.16)
  border-light: rgba(43, 44, 49, 0.08)
  specular-dark: inset 0 1px 0 rgba(255, 255, 255, 0.30)
  specular-light: inset 0 1px 0 rgba(255, 255, 255, 0.95)
  fallback: opaque equivalent (ink / paper / lavender-deep)
---

## Brand & Style

**Faro Pastel** es la nueva dirección de Sam: **Material 3 Expressive** (formas redondeadas grandes, tipografía pesada, motion con morph y container transform) + **Liquid Glass** (vidrio en capas flotantes), con la paleta pastel saturada de `referencias/ref5.jpg`. Referencia viva: `design/sam-inicio-ref5/01-inicio-ref5.html` (Inicio, 430×932).

- **Lienzo crema** `#FCFEE8` con washes radiales pastel (rosa, lavanda, menta, durazno) que dan color al vidrio.
- **Bloques de color pleno** para lo importante: hero morado `#7A83C3`, tiles durazno `#F7D7B0` y lavanda `#D9D7FB`, tarjetas blancas para datos, píldora negra `#2B2C31` para la navegación.
- **Números gigantes** (78 px/900) y etiquetas micro en mayúsculas con tracking amplio.
- **Vidrio solo en capas flotantes**: dock, FAB, campana, pills, toggle y chips sobre color; nunca detrás de texto denso.
- **Nota de migración**: las pantallas que todavía no se rediseñaron usan los tokens legacy de la etapa Soft Tock; al rediseñar cada una pasan a esta paleta.

## Colors

| Token | Valor | Uso |
| --- | --- | --- |
| `surface` | `#fcfee8` | lienzo crema de la app |
| `surface-container-lowest` | `#ffffff` | tarjetas blancas (chart, ánimo, agenda) |
| `surface-container` | `#f2f0e0` | pistas, divisores suaves |
| `surface-container-high` | `#f4f0dc` | track de segmentados |
| `surface-container-highest` | `#e7e5cb` | bordes/hairlines |
| `on-surface` | `#2b2c31` | tinta principal, nav negra, texto en pasteles |
| `on-surface-variant` | `#8a8a7f` | texto de apoyo sobre crema/claro |
| `on-surface-strong` | `rgba(43,44,49,0.62)` | etiquetas sobre crema (mismo ink al 62 %) |
| `purple` | `#7a83c3` | hero (base) |
| `purple-deep` / `purple-deepest` | `#6e78bc` / `#666fb0` | final del degradado del hero |
| `purple-soft` | `#8d95d6` | círculos/brillos decorativos sobre el hero |
| `on-purple` | `#ffffff` | texto e íconos sobre el hero |
| `purple-ink` | `#4b3f86` | texto sobre chip blanco del hero |
| `purple-tint` | `#dde0ff` | el `%` del score sobre el hero |
| `lavender` | `#d9d7fb` | tile de Enfoque |
| `lavender-deep` | `#807fd5` | círculo activo del dock, chip de icono del tile lavanda, FAB |
| `lavender-stream` / `-deep` | `#c9c6f6` / `#bbb8f4` | extremo lavanda del degradado de barras |
| `peach` | `#f7d7b0` | tile de Gastos |
| `orange` / `orange-hot` | `#f8a65f` / `#f6933f` | barras, pico del gráfico |
| `orange-deep` | `#ee8d3f` | chip de icono del tile durazno |
| `pink` | `#ec6a85` | campana (punto), acentos |
| `pink-soft` | `#f9d6e0` | chip de icono de actividades |
| `pink-ink` | `#b8465f` | texto sobre `pink-soft` |
| `rose` | `#e8617f` | línea de la serie sobre el gráfico |
| `green` | `#388074` | acento verde puntual (referencia ref5) |
| `mint` | `#cde9df` | chip de ánimo, chips de éxito |
| `mint-deep` | `#2f8f73` | carita/íconos de ánimo, dot en vivo |
| `mint-ink` | `#1f6b50` | texto sobre `mint` (delta, tags) |
| `butter` / `butter-soft` | `#fde3b8` / `#fce1a6` | avatar/roca del faro, caras |
| `apricot` / `apricot-deep` | `#f7c9a6` / `#f3c9a9` | aro del avatar, acentos cálidos |
| `spark` | `#ffd58a` | estrellas/destellos del doodle y haz del faro |
| `face-ink` | `#7a5a2e` | trazo de la carita del avatar |
| `paper-warm` / `paper-pill` | `#f2f1da` / `#f4f0dc` | pills neutras y track del toggle |

Contraste: texto principal `on-surface` sobre `surface`/`#ffffff`; blanco sobre `purple`; `mint-ink` sobre `mint`; `purple-ink` sobre blanco. No usar `on-surface-variant` para texto menor a 11 px sobre superficies pastel.

## Typography

Plus Jakarta Sans en la app (stacks del sistema en artboards), pesos 600–900, tracking negativo en titulares y numerales tabulares.

- `display-score` 78/900/-0.055em — el 78 % del hero.
- `headline-xl` 30/900/-0.035em — título de pantalla («Tu puerto hoy»).
- `headline-card` 26/900 — palabra de ánimo («Calmado»).
- `title-tile` 23/900/-0.04em — valores de tiles (`Bs. 125,00`, `3 sesiones`).
- `title-section` 15/850 — títulos de tarjeta.
- `title-hero` 13.5/850 — nombre del faro en el hero.
- `body-md` 11.5/700 y `body-sm` 11/650 — apoyo y metadatos.
- `micro-label` 10/800/0.18em mayúsculas — eyebrows.
- `label-xs` 9.5/800 — días, unidades.

## Shapes

Radios generosos tipo M3 Expressive:

- Hero `38px`; tarjetas `28–32px`; tiles `28px`; nav y pills `999px`.
- **Squircle** `20px` para FAB y pills de hora; chips de icono `10–13px`.
- **Cookie** `12px 14px 12px 16px` (con leve rotación) para tags de estado puntuales, p. ej. «Estable».
- Nada de esquinas rectas salvo líneas/divisores de 1 px.

## Elevation & Depth

- Sombra de tarjetas: `0 22px 34px -22px rgba(102,111,176,.9)` (hero), `0 16px 30px -24px rgba(43,44,49,.55)` (tarjetas blancas).
- Tiles pastel: sin sombra dura; el color hace la elevación.
- Nav/dock y FAB: sombra `0 18px 28px -18px rgba(43,44,49,.75)` más el especular del vidrio.
- Brillo del hero: radial `rgba(255,255,255,.20)` arriba a la derecha + lavado `rgba(255,214,224,.22)` abajo a la izquierda + barrido diagonal `rgba(255,255,255,.18)`.

## Glass

| Pieza | Receta |
| --- | --- |
| Dock (oscuro) | `rgba(43,44,49,.86)` + blur 26 · sat 170 % + borde `rgba(255,255,255,.16)` + especular `.30` + inset inferior `.06` |
| Campana / pills claras | `rgba(255,255,255,.55)` + blur 14–18 + borde `rgba(43,44,49,.08)` + especular `.95` |
| Toggle segmentado | track `rgba(255,255,255,.55)` + blur 16 + hairline; thumb `on-surface` con texto blanco |
| FAB | `rgba(128,127,213,.78)` + blur 22 · sat 160 % + borde `rgba(255,255,255,.28)` + especular `.55` |
| Chip sobre hero | `rgba(255,255,255,.16)` + blur 10 + borde `rgba(255,255,255,.30)` |
| Fallback | `@supports not (backdrop-filter: blur(1px))` → equivalentes opacos: `on-surface`, `surface-container-lowest`, `lavender-deep` |

Regla: vidrio solo en capas flotantes (dock, FAB, campana, pills, toggle, chips sobre color) y en barridos especulares de tarjetas de color. Nunca detrás de texto denso ni en tarjetas blancas de datos.

## Motion

| Token | Valor | Uso |
| --- | --- | --- |
| `press` | 140 ms `cubic-bezier(.2,0,0,1)` | ButtonScale `.96` (íconos/FAB/nav) y `.985` (tiles/cards) |
| `state` | 180 ms | cambio de color de íconos, thumb del toggle |
| `page` | 420 ms | entradas SharedAxis/FadeInUp de pantalla |
| `container` | 480 ms | indicador activo del dock que se traslada entre destinos (container transform) |
| `stagger` | 60 ms | StaggeredList: tarjetas y filas entran escalonadas |
| `bars` / `ring` | 700 ms `cubic-bezier(.2,.9,.3,1.15)` | barras del gráfico y anillo de progreso |
| `bounce` | 420 ms | LikeBounce de la campana: 1 → 1.16 → 1 |
| `sheet` | 420 ms `cubic-bezier(.05,.7,.1,1)` | Modal bottom sheet y diálogo (emphasized decelerate); scrim 180 ms |
| `sheet-close` | 260 ms | Cierre inverso de sheet y diálogo (salida más corta que la entrada) |
| `spring` | 520 ms `cubic-bezier(.3,1.28,.52,1)` | Confirmaciones y celebración (overshoot leve); anillo/barras usan `bars`/`ring` |

- **Gráfico**: barras píldora que crecen desde la base; línea rosa que se dibuja (dash/scale); callout oscuro que hace pop (`.8 → 1`); al alternar `Semana/Mes` los datos morfean (alturas, puntos, callout, total y delta) con `state/container`.
- **Dock**: indicador circular de 42 px que viaja entre los 5 destinos (480 ms), íconos cambian a blanco en `state`.
- **`prefers-reduced-motion: reduce`**: todo salta al estado final visible (barras 100 %, anillo lleno, línea dibujada, callout visible); ningún cambio de estado depende de la animación.

## Components

- **Header**: avatar circular 46 px con aro (`butter`→`apricot`, anillo blanco + `apricot-deep`) y carita doodle; «Hola, Capitán 👋» `20/850` + línea `⚡ Armonía: 78% · domingo, 20 de diciembre` (ícono rayo `orange-deep`); campana de vidrio 44 px con punto `pink`.
- **Título**: `headline-xl` «Tu puerto hoy» + pill «EN TIEMPO REAL» (vidrio claro, dot `mint-deep` pulsante).
- **Hero (Faro de Paz Mental)**: card `purple` radio 38, degradado a `purple-deepest`, 78 % `display-score` blanco con `%` en `purple-tint`, chip blanco «Tranquilo y calmo» con `purple-ink`, doodle del faro (torre blanca con franjas `orange`, corona `pink`, haz `spark`, roca `butter`, estrellas `spark`), botón circular `on-surface` con flecha blanca, nombre y subtítulo, chip `Bs. 2.140,50` esmerilado.
- **Tiles**: dos columnas; chip de icono 30 px (`orange-deep` / `lavender-deep`), label `body-sm` al 62 %, valor `title-tile`.
- **Card «Gastos de la semana»**: blanca radio 32; header con título + toggle `Semana/Mes` (track `paper-pill`, thumb `on-surface`); total 28/900 + chip delta `mint`/`mint-ink`; barras píldora 26 px con degradado `orange → lavender-stream` y valor dentro; guías punteadas; línea `rose` 3 px con puntos blancos y burbujas pastel (`mint`, `pink-soft`); callout `on-surface` con puntero (`Bs. 82`); días con el activo en pill negra; micro-barra `Efectivo 68 % · Tarjeta 32 %`.
- **Card de ánimo**: blanca radio 28; carita blob `mint` 52 px + «Estado de ánimo» / `Calmado` `headline-card` / caption; tag «Estable» cookie `mint`/`mint-ink` + check oscuro; tira de 7 días (Lun→Dom) con píldoras pastel y hoy anillado (`Dom`).
- **Card de agenda**: blanca radio 28; anillo de progreso 52 px (track `surface-container`, arco `orange-deep`, `50%` + `2 de 4` adentro); «Actividades de hoy» + `2 de 4 completadas`; dos filas de tarea con pill de hora squircle, ícono pastel, nombre (hecho en `mint-ink` con tilde, pendiente con círculo vacío); link «Ver agenda →».
- **FAB**: 56 px squircle 20, vidrio `lavender-deep`, «+» blanco, `aria-label="Nuevo gasto"`, 14 px por encima del dock y 16 px del borde derecho.
- **Dock**: píldora 64 px, 16 px de márgenes, vidrio oscuro; 5 destinos solo ícono (Inicio, Finanzas, Enfoque, Diario, Agenda); inactivos blanco al 62 %; activo círculo `lavender-deep` 42 px con ícono blanco e inner highlight; margen inferior `16 + safe area`.
- **Estados**: loading con `ShimmerSkeleton` sobre `surface-container-high`; error con tarjeta `pink-soft`/`pink-ink` + botón `on-surface`.

## Accessibility

- Texto ≥ 4.5:1; íconos inactivos del dock ≥ 3:1 (blanco 62 % sobre vidrio oscuro ≈ 5:1).
- `:focus-visible` visible en todo control (en vidrio oscuro, outline blanco interior).
- El estado nunca depende solo del color (texto, íconos y posición acompañan).
- Tap targets ≥ 44 px; inputs con label propio.
- `prefers-reduced-motion: reduce` congela todo en su estado final legible.

## Motion · Finanzas

Capa de animación del feature Finanzas. Cada gesto nombra su receta y su estado final con `prefers-reduced-motion: reduce`.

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
