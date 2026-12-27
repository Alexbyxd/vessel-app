# Avatar pixel-art por capas y créditos (gamificación) — Sam

Feature grande, en curso. Avatar 16×24 por capas (renderer propio, piezas en código), moneda «créditos» ganada con el progreso real y vestidor con prendas bloqueadas. Primera tanda: avatar + vestidor + créditos (sin mascota reactiva).

## Specs

- **S1 — Avatar por capas estilo Roblox, con género.** «quiero como roblox viste pueden cambiar su ropa, lentes ,etc.» y «los avatares 8 bit deben tener genero si es chica»: **dos cuerpos base** —`body_fem` («Capitana», tomada de la imagen de referencia: pelo largo ondulado castaño, lentes cuadrados, hoodie negro, jean gris, zapatillas negras) y `body_masc` («Capitán», versión chico de la misma proporción)— más los slots `bottom`, `top`, `shoes`, `hair`, `eyewear`, `hat`, `accessory`. «del tamaño del cuerpo no»: el cuerpo no se edita ni se escala; solo se cambia de base, ropa y accesorios.
- **S2 — Avatar por defecto.** «podras personalizarlo como tu quieras, habra uno por defecto»: todo perfil arranca con un outfit por defecto equipado y editable.
- **S3 — Renderer propio, piezas en código.** Decisión del usuario: **renderer propio** con cada pieza como mapa de píxeles indexado en Dart (grilla + paleta); sin assets binarios, sin librerías de terceros. Rechazadas: `pixels` (sdk <3.0.0), `pixel_art_ui` (exige Flutter 3.47), `pixel_art_generator`, `edither`, `flutter_painter`, `flutter_advanced_canvas_editor`, `fpaint`, `flame` (fuera de alcance, ver S19).
- **S4 — Sprite chibi 32×48.** «usa esto de referencia base» + «y luego la version chico»: **chibi 32×48** (cabeza en las filas 4–22, cuerpo corto), elegido en reemplazo de 16×24 porque la referencia exige lentes, pelo ondulado y hoodie legibles; a 1× rinde exacto en los badges de 48 px.
- **S5 — Catálogo amplio.** «quiero que generes muchos objetos de personalizacion»: ≥ 40 piezas repartidas en los slots de S1 (`body` fijo aparte).
- **S6 — Exclusivas con marca.** «tambien quiero algunas prendas exclusivas por ejemplo una polera de monster high o algo asi»: prendas de rareza «exclusivo» con guiño explícito de marca y precio alto.
- **S7 — Créditos.** «algunas predas andan bloqueadas porque neceitan creditos aca podemos poner la gamificacion que ganes puntos y compres cosas»: moneda «créditos» gastada en desbloquear prendas; las prendas no desbloqueadas se muestran con candado y precio.
- **S8 — Economía.** «Propuesta por acción + topes + racha»: sesión de enfoque completada 1 crédito por cada 10 min planificados (mín 1, máx 6); entrada de diario nueva 2 (1/día); actividad de agenda completada 1 c/u (máx 8/día); transacción registrada 1 (1/día); meta de ahorro alcanzada 25 (1 por meta); racha de 7 días +5 (1 por semana ISO). Sesiones canceladas (`wasCompleted: false`) no pagan.
- **S9 — Idempotencia.** Cada recompensa se registra una sola vez por `source_key` (`focus:<sessionId>`, `diary:<yyyy-MM-dd>`, `activity:<id>`, `transaction:<yyyy-MM-dd>`, `goal:<goalId>`, `streak:<ISO week>`); un reintento no paga dos veces. El saldo es la suma del libro.
- **S10 — Precios por rareza.** común 0–10 · raro 20–35 · épico 60–80 · exclusivo 120–200 créditos.
- **S11 — Persistencia (migración v6).** `UserProfiles.avatarJson` (mapa slot → itemId), tablas `credit_entries` y `owned_avatar_items`; `schemaVersion => 6` con `if (from < 6)`.
- **S12 — Vestidor.** Ruta `/settings/avatar` desde Ajustes: preview en vivo del avatar 16×24, tabs por slot, catálogo con candado/precio, desbloquear, equipar, saldo de créditos e historial «Movimientos».
- **S13 — Avatar compartido.** `FaroAvatar` reemplaza los avatares hardcodeados: Dashboard 46 (`faro_header.dart:65`), Finanzas 46 (`faro_finance_sections.dart:164`), Enfoque 48 (`focus_screen.dart:1604`) y 78/140 (`:799`/`:1327`, convive con el velero), Diario 52 (`diary_screen.dart:609`), Agenda 52 (`calendar_screen.dart:1058`), Ajustes 68/44 (`faro_settings_primitives.dart:1035`/`:1144`).
- **S14 — Feedback de recompensa.** Toast de vidrio «+X créditos · <razón>» al ganar créditos en enfoque, diario, agenda, finanzas y meta.
- **S15 — Tokens Faro Pastel.** Solo colores de `lib/shared/ui/faro_tokens.dart` y la paleta indexada del avatar declarada en `design/system.md`; sin URLs externas ni assets nuevos.
- **S16 — Copy.** Español rioplatense hardcodeado, como el resto de la app (sin i18n).
- **S17 — Mockups primero.** Artboards 430×932 autocontenidos en `design/sam-avatar-faro/` con `design.json`, tabla «Motion · Avatar y créditos» en `design/system.md`, `design/motion_audit.py` en verde y al menos una animación 3D CSS (regla permanente del repo: `odd/tasks/volume-redesign.md` S5).
- **S18 — Gate.** `flutter analyze` sin issues y `flutter test --concurrency=1` verde; tests nuevos de catálogo/codec, rewards (idempotencia y topes), vestidor y los VM tocados.
- **S20 — Animaciones 2D del avatar.** «quiero que usemos animaciones 2D para que el avatar se mueva por ejemplo cuando le ponen una ropa nueva y demas». Alcance elegido: **transforms por capa + frames de pose** (`eyes_blink`, `eyes_happy`, `face_sad`, y **`arms_up`** con las variantes `top_*_arms_up` sin mangas caídas, pedido en L7). Gestos: idle (respiración), parpadeo, equipar (fade + caída + bounce + saltito + destellos), desbloquear/celebrar, tormenta (shake + cara triste) y navegando. Todo en pasos de art pixel enteros, con `FaroMotion`; con `reduced motion` el avatar queda en su pose base. **Fuera de alcance**: poses por prenda distintas de `arms_up` (los tops sin `_arms_up` usan su mapa normal como fallback) y motor `flame`.
- **S19 — Fuera de alcance de esta tanda.** Mascota reactiva (estados derivados de `pazMentalScore`, `dashboard_vm.dart:229-280`), spritesheets animados (`flame`), edición del cuerpo o proporciones.

## Hooks de progreso (inventario, read-only)

| Fuente | Punto exacto | Dato disponible |
| --- | --- | --- |
| Enfoque | `lib/features/focus/viewmodel/focus_vm.dart:147-195` `_tick()` en `FocusPhase.rest` con `remainingSeconds == 0` inserta `FocusSessionsCompanion(wasCompleted: true, plannedDurationSecs, actualDurationSecs, timestamp)`; cancelada en `:117-137` (`wasCompleted: false`) | id de sesión, duración planificada |
| Diario | `lib/features/diary/viewmodel/diary_vm.dart:89-116` `addEntry` → `diaryEntryDao.insertDiaryEntry` | fecha de la entrada |
| Agenda | `lib/features/calendar/viewmodel/calendar_vm.dart:229-249` `toggleActivityCompletion` (y `updateActivity` `:193-227`) | id de actividad, `isCompleted` |
| Finanzas | `lib/features/finance/viewmodel/finance_vm.dart:379-424` `addTransaction`; meta completada derivada en `:234` (`savedAmount / targetAmount`) | fecha, `goalId` |
| Score derivado | `lib/features/dashboard/viewmodel/dashboard_vm.dart:229-280` `pazMentalScore` (50 % presupuesto, 10 % enfoque, 20 % diario, 20 % agenda) | solo lectura |

DB actual: `lib/database/database.dart:208` `schemaVersion => 5`, patrón `if (from < N)` en `:211-226`, `UserProfiles` en `:36-43`, DAO en `lib/database/daos/user_profile_dao.dart:10-23`. Router: `lib/app/router.dart:43-92` (sin subrutas de settings). Tests: `test/features/<feature>/<name>_{vm,screen}_test.dart` con `AppDatabase(NativeDatabase.memory())` + `ProviderContainer(dbProvider.overrideWithValue(db))`. Tokens: `lib/shared/ui/faro_tokens.dart`.

## Catálogo de referencia (45 piezas + 2 cuerpos base)

Nombres, rareza y precio que comparten artboards e implementación. Rareza → precio (S10): común 0–10 · raro 20–35 · épico 60–80 · exclusivo 120–200. **Outfit por defecto** (S2), calcado de la referencia del usuario: `body_fem` + `hair_largo_castano` + `top_hoodie_negro` + `bottom_jeans_gris` + `shoes_zapatillas` + `eyewear_lentes` (con `body_masc` para el capitán). Piezas canónicas del mapa `AV32` (32×48): `body_fem`, `body_masc`, `hair_largo_castano`, `hair_curto_oscuro`, `top_hoodie_negro`, `top_remera_blanca`, `bottom_jeans_gris`, `bottom_jean_azul`, `shoes_zapatillas`, `eyewear_lentes`.

| Slot | Piezas (nombre · rareza · precio) |
| --- | --- |
| `body` (2) | Capitana (`body_fem`) · base · 0 · Capitán (`body_masc`) · base · 0 |
| `bottom` (6) | **Jean Gris** · común 5 · Jean Azul · común 5 · Pantalón Caqui · común 5 · Falda Marinera · raro 25 · Short de Verano · común 0 · Pantalón de Puerto · raro 20 · Pollera de Faro · raro 30 |
| `top` (10) | **Hoodie Negro** · común 10 · Remera Blanca · común 0 · Polera de Marinero · común 5 · Camisa de Lino · común 10 · Buzo Lavanda · raro 25 · Camisa de Faro · raro 30 · Chaqueta de Puerto · épico 60 · Campera de Tormenta · épico 70 · **Polera Monster High** · exclusivo 180 · Buzo de Marea · raro 35 · Chaleco Salvavidas · común 10 |
| `shoes` (5) | Zapatillas Blancas · común 0 · Botas de Puerto · raro 20 · Zapatos de Cubierta · común 10 · Sandalias de Arena · común 5 · Botas de Sirena · exclusivo 140 |
| `hair` (8) | **Largo Castaño** · común 0 · **Corto Oscuro** · común 0 · Flequillo Rubio · común 10 · Cola de Caballo · raro 20 · Rizado Rojo · raro 25 · Ondulado Marino · raro 30 · Corto Canoso · común 10 · Calvo con Barba · común 0 |
| `eyewear` (5) | **Lentes Cuadrados** · común 10 · Lentes Redondos · común 10 · Lentes de Sol Retro · raro 20 · Antiparras de Puerto · raro 25 · Parche Pirata · épico 60 · Lentes de Faro · raro 30 |
| `hat` (5) | Gorra de Cubierta · común 10 · Gorro de Lana · común 5 · Sombrero de Pescador · raro 20 · Bandana Roja · común 10 · **Gorra Pirata del Muelle** · exclusivo 150 |
| `accessory` (6) | Collar de Ancla · común 10 · **Bufanda del Faro** · exclusivo 120 · Mochila de Puerto · raro 25 · Bandera Pirata · raro 30 · Aretes de Perla · raro 20 · Pañuelo del Capitán · común 5 |

Exclusivas con guiño de marca (S6): Polera Monster High (180), Gorra Pirata del Muelle (150), Botas de Sirena (140), Bufanda del Faro (120).

## Tasks

- T1 — Inventario de hooks, superficies y convenciones (hecho: `gentle-ai-explore`, ver tabla arriba). Specs: S8, S13. Route: explore. Commit: —.
- T2 — Doc ODD (este archivo), paleta indexada del avatar y tabla «Motion · Avatar y créditos» en `design/system.md`, `sam-avatar-faro` en `design/motion_audit.py`. Specs: S3, S4, S15, S17. Route: inline. Commit: —
- T3 — Artboards en `design/sam-avatar-faro/` (vestidor, catálogo con candados, exclusivas, avatar en superficies, anatomía 16×24 con 3D, movimientos/racha, 3 láminas de motion). Specs: S1, S5, S6, S7, S12, S13, S14, S17. Route: writers en background (superficies disjuntas). Commit: —
- T4 — Verificación de mockups (capturas headless, tokens, `motion_audit.py`), `design.json`, canvas y ronda de comentarios. Specs: S17. Route: inline. Commit: —
- T5 — Núcleo del avatar: `AvatarSlot`, `AvatarPiece` (validación 16×24 + paleta), compositor y `FaroAvatar` pixel-perfect (24→140 px) + tests. Specs: S1, S3, S4, S13. Route: worker/inline. Commit: —
- T6 — Catálogo: ≥ 40 piezas 16×24 en Dart + validación + tests. Specs: S5, S6, S10. Route: worker. Commit: —
- T7 — DB v6 (`avatarJson`, `credit_entries`, `owned_avatar_items`) + `RewardsService` idempotente + hooks en los 4 VM + tests. Specs: S7, S8, S9, S11. Route: worker. Commit: —
- T8 — Vestidor: ruta `/settings/avatar`, UI (preview, tabs, catálogo, candado/precio, desbloquear, equipar, saldo, movimientos) + tests. Specs: S7, S10, S12, S16. Route: worker. Commit: —
- T9 — Reemplazo de los 8 avatares hardcodeados por `FaroAvatar` + toast de recompensa + tests actualizados. Specs: S13, S14. Route: worker. Commit: —
- T10 — Gate (`flutter analyze`, `flutter test --concurrency=1`), docs ODD, commits por unidad, PR. Specs: S18. Route: inline. Commit: —

## Log

- **L1 (pedido, literal).** «perfecto iremos con la gamificacion y pixelart. Quiero que primero investigues todas las librerias de pixel art para incorporar quiero que sea muy interactivos. luego yo elijo y dehi empezaremos la planificacion de la gamificacion y en que cosas afectara»
- **L2 (contexto de avatar, literal).** «antes de responder te dare mas contexto de como quiero el avatar podras personalizarlo como tu quieras, habra uno por defecto. En si quiero como roblox viste pueden cambiar su ropa, lentes ,etc. y algunas predas andan bloqueadas porque neceitan creditos aca podemos poner la gamificacion que ganes puntos y compres cosas. y por eso la personalizacion del avatar solo sera cambiar de ropa, accesorios, cabello y demas del tamaño del cuerpo no que se mantenga simple como los juegos 8-bit»
- **L3 (decisiones técnicas, literal).** «renderer propio pero quiero que generes muchos objetos de personalizacion. tambien quiero algunas prendas exclusivas por ejemplo una polera de monster high o algo asi» + tamaño elegido: «16×24 vertical (cuerpo de pie)».
- **L4 (decisiones de producto, literales).** Economía: «Propuesta por acción + topes + racha». Tanda: «Avatar + vestidor + créditos (completo)». Exclusivas: «Guiño explícito con marca».
- **L7 (pedido, literal).** «falta el de levantar las manos» → se agrega `arms_up` (overlay sobre pelo/eyewear) + variantes `top_*_arms_up`.
- **L6 (pedido de animación, literal).** «vale me gusta, ahora quiero que usemos animaciones 2D para que el avatar se mueva por ejemplo cuando le ponen una ropa nueva y demas. como hacemos eso?» → alcance elegido: «Transformaciones + 3 frames clave».
- **L5 (cambio de grid, literal).** «los avatares 8 bit deben tener genero si es chica, entonces usa esto de referencia base [imagen adjunta] y luego la version chico» → decisión: grid **32×48 chibi** y dos cuerpos base (`body_fem` de la referencia + `body_masc`).
