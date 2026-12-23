# Avatar pixel-art y gamificación (parked — arranca después del rediseño)

Guardado el 2026-12-23 a pedido del usuario: «te parece si primero tengamos el rediseño de todo para luego empezar toda la gamificacion con el avatar? pero antes guarda todo esto para usarlo despues».

**Estado:** `parked`. No arranca hasta terminar el rediseño Faro Pastel de las pantallas que faltan (Diario, Agenda, Ajustes, Onboarding, Splash) y aprobar/implementar Enfoque.

## Specs

- **S1 — Pedido literal del usuario.** «algo que quiero que aumentes y modifiques es el pixel art quiero que se pueda crear tu propio avatar, por eso busque la libreria que podamos poner para crear tu porpio avatar en pixel art, este avatar lo usaremos como mascota o personaje dentro de la app para que interactue con el usuario tipo gamificacion, pero esto ya seria un cambio grande verdad? porque queria que un usuario pudiera hacer su propio pixel art, y que haga cosas si introducimos algoy asi».
- **S2 — Orden pedido.** Primero el rediseño completo de la app; después la gamificación con el avatar (S1 + «te parece si primero tengamos el rediseño de todo para luego empezar toda la gamificacion con el avatar?»).

## Diagnóstico del repo (hecho el 2026-12-23, read-only)

| Pieza | Estado real |
| --- | --- |
| `UserProfile` | 4 columnas: `id` (Int, `CHECK (id = 1)`), `fullName` (Text), `age` (Int), `birthday` (Text con `Iso8601DateTimeConverter`) — `lib/database/database.dart:31-39`. **No hay** `avatar`, `avatarSeed`, emoji, XP, nivel, racha ni moneda |
| Migraciones | `schemaVersion => 5` con `MigrationStrategy.onUpgrade` por versión (v2 `alarms`, v3 `balances.stormLimit`, v4 `activities.isCompleted`, v5 `activities.alarmsJson`) — `lib/database/database.dart:186-201`. Ninguna toca `UserProfiles` |
| «Pixel art» actual | `VesselTravelPainter` es un **`CustomPainter` vectorial** con coordenadas hardcodeadas: 6 piezas (mástil, vela mayor, jib o vela plegada, banderín, casco, línea de flotación) + escenario (nubes, muelle, isla, olas, lluvia/rayo) — `lib/features/focus/widgets/vessel_travel_widget.dart:97-333`. 11 tokens `AppColors`. Sin grilla, sin sprite, sin paleta indexada: las etiquetas «Avatar pixel-art» (`focus_screen.dart:689,727`) son solo copy |
| Avatares en pantalla | 5 widgets hardcodeados sin origen en la base: `_AvatarBadge` 46 con `_SmileyFacePainter` (`lib/features/dashboard/view/widgets/faro_header.dart:65-127`, `ValueKey('dashboard_avatar')`, tap → `/settings`), copia `_FaroSmileyPainter` (`faro_finance_sections.dart:164-225`), `_AvatarBadge` 48 brújula (Enfoque), `_DiaryAvatar` pluma (`diary_screen.dart:448-485`), `_AvatarBadge` calendario (`calendar_screen.dart:964-991`), velero en Ajustes (`settings_screen.dart:209-237`) |
| Editar avatar | No existe: `_showEditProfileModal` solo edita `fullName`, `age`, `birthday` vía `SettingsVm.updateProfile` (`settings_screen.dart:743-900`, `settings_vm.dart:57-88`) |
| Assets | `assets/**` solo tiene las 5 fuentes PlusJakartaSans + `icon/icon.png` y `icon/icon_foreground.png`. Cero sprites |
| Dependencias runtime | `flutter_localizations`, `drift ^2.20.0`, `sqlite3_flutter_libs ^0.6.0+eol`, `path_provider ^2.1.3`, `path ^1.9.0`, `flutter_animate ^4.5.2`, `alarm ^5.5.0`, `go_router ^17.3.0`, `flutter_riverpod ^3.3.2`, `ming_cute_icons ^0.0.8`, `flex_color_picker ^3.5.0`, `permission_handler ^13.0.2`, `flutter_map ^7.0.2`, `latlong2 ^0.9.1`, `geolocator ^13.0.2` — `pubspec.yaml:27-46`. SDK `^3.12.2` (`:22-23`). **Ninguna** de imágenes, pixel art, avatar o canvas |
| Gamificación | Inexistente como estado persistido. Lo único cercano: `pazMentalScore` / «Nivel de Armonía» derivado (50 % presupuesto, 10 % enfoque, 20 % diario, 20 % agenda) y no guardado — `dashboard_vm.dart:232-292,399`, `monthly_budget_dao.dart:25`, `finance_vm.dart:176`, mostrado en `faro_hero.dart:69-86`, `faro_sheets.dart:287-323`, `arc_gauge.dart:106`. `FocusState` solo guarda fase, duraciones, historial y perfil (`focus_vm.dart:9-20`) |

## Librería: evaluación (pub.dev, 2026-12-23)

| Opción | Qué es | Veredicto |
| --- | --- | --- |
| `serverpod/pixels` | Editor de píxeles minimalista en Flutter: `PixelImageController(width/height, palette)` + widget `PixelImage` | Candidata a reusar como editor; **falta verificar** que renderice a 24/46/78/140 px sin antialias |
| Editor propio (~250-350 líneas) | Grilla + `CustomPainter` + lápiz/borrador/relleno/espejo/undo | **Recomendado**: sprite compacto y estable, render determinista a cualquier tamaño con la paleta Faro, testeable |
| `pixel_art_generator` | Genera sprites aleatorios (humanoides, robots) desde plantilla | Sirve como semilla de «avatar aleatorio», no como editor |
| `flutter_painter` | Canvas de pintura libre (brochas, texto, relleno) | Herramienta equivocada: trazo libre, no grilla indexada |
| `avatar_maker`, `dice_bear`, `humation_flutter` | Avatares SVG o procedurales por seed | No es «tu propio pixel art» |

**Detalle técnico que decide el diseño:** grilla 16×16 con paleta indexada de 16 colores = 256 celdas × 4 bits = 128 bytes ≈ 172 caracteres en base64 dentro de la DB. Sin archivos, sin assets, sin red; el mismo sprite se dibuja a 24 px en el header y a 140 px en el detalle de sesión.

## Por qué es grande (cuatro cosas encadenadas)

1. **Persistencia** — migración v6 (`avatarJson`, `avatarName`), codec del sprite, tests del codec. Riesgo item 1 (formato almacenado).
2. **Editor** — pantalla nueva en Ajustes: grilla, herramientas, paleta, preview en vivo, guardado.
3. **Render compartido** — un `FaroAvatar` que reemplace los 5 avatares hardcodeados de 5 pantallas. Riesgo item 3 (contrato compartido) e item 6 (sin golden tests se degrada en silencio).
4. **Mascota/gamificación** — decidir si es reacción derivada o estado persistido.

## Propuestas de alcance (elegidas por el usuario cuando retomemos)

- **A · Avatar propio (mínimo).** Sprite 16×16 + paleta Faro extendida, migración v6, `FaroAvatar` en las 5 pantallas, editor en Ajustes (`/settings/avatar`) con lápiz/borrador/relleno/espejo/undo y 4 plantillas base. Sin gamificación. Feature grande, 2-3 commits de unidad de trabajo.
- **B · Avatar + mascota que reacciona** (A + esto). El personaje reacciona con **estados derivados de datos que ya existen**: reposo, navegando (bloque de enfoque activo), celebrando (sesión o meta completada), tormenta (día caído), según `pazMentalScore`, sesiones de hoy y ánimo del diario. Cero estado nuevo persistido → riesgo bajo.
- **C · Gamificación completa.** B + XP, nivel, rachas, misiones diarias, accesorios desbloqueables (sombrero, bandera, bandera pirata), monedero. Producto aparte: tablas nuevas, balanceo, 3-5 pantallas, migración con datos. Feature ODD propia.

**Recomendación dejada al usuario:** A+B en una tanda, con mockup en el canvas primero (artboard del editor + avatar en el shell + estados de la mascota); C aparte.

## Decisiones de producto pendientes (no resueltas)

1. **Grilla y paleta**: 16×16 con paleta Faro extendida (hoy `DESIGN.md` no tiene tonos de piel ni pelo; habría que agregarlos) **o** picker libre con 8 slots reusando `flex_color_picker`.
2. **Qué es el avatar**: el capitán velero actual o un personaje nuevo.
3. **Gamificación**: reacción derivada (B) o estado persistido (C).

## Tasks (borrador, todas `blocked` por S2)

- T1 — Decidir grilla/paleta, personaje y alcance (A/B/C) con el usuario.
- T2 — Mockup en canvas: editor de avatar, avatar en el shell (5 superficies), estados de la mascota + capa de motion.
- T3 — Modelo `PixelSprite` + codec base64 + migración v6 + tests.
- T4 — `FaroAvatar` compartido + reemplazo de los 5 avatares hardcodeados.
- T5 — Editor de avatar en Ajustes + persistencia desde `SettingsVm` + tests.
- T6 — (solo B/C) estados derivados de la mascota + motion; (solo C) XP, rachas, misiones y accesorios como feature propia.

## Log

- **L1 (pedido, literal).** «vale algo que quiero que aumentes y modifiques es el pixel art quiero que se pueda crear tu propio avatar, por eso busque la libreria que podamos poner para crear tu porpio avatar en pixel art, este avatar lo usaremos como mascota o personaje dentro de la app para que interactue con el usuario tipo gamificacion, pero esto ya seria un cambio grande verdad? porque queria que un usuario pudiera hacer su propio pixel art, y que haga cosas si introducimos algoy asi. Dame tus propuestas».
- **L2 (decisión de orden, literal).** «te parece si primero tengamos el rediseño de todo para luego empezar toda la gamificacion con el avatar? pero antes guarda todo esto para usarlo despues».
