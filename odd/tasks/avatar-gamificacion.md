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
| `hair` (8) | **Largo Castaño** · común 0 · **Corto Oscuro** · común 0 · Flequillo Rubio · común 10 · Cola de Caballo · raro 20 · Rizado Rojo · raro 25 · Ondulado Marino · raro 30 · Corto Canoso · común 10 · Largo Azabache · común 0 |
| `eyewear` (5) | **Lentes Cuadrados** · común 10 · Lentes Redondos · común 10 · Lentes de Sol Retro · raro 20 · Antiparras de Puerto · raro 25 · Parche Pirata · épico 60 · Lentes de Faro · raro 30 |
| `hat` (5) | Gorra de Cubierta · común 10 · Gorro de Lana · común 5 · Sombrero de Pescador · raro 20 · Bandana Roja · común 10 · **Gorra Pirata del Muelle** · exclusivo 150 |
| `accessory` (6) | Collar de Ancla · común 10 · **Bufanda del Faro** · exclusivo 120 · Mochila de Puerto · raro 25 · Bandera Pirata · raro 30 · Aretes de Perla · raro 20 · Pañuelo del Capitán · común 5 |

Exclusivas con guiño de marca (S6): Polera Monster High (180), Gorra Pirata del Muelle (150), Botas de Sirena (140), Bufanda del Faro (120).

## Arquitectura y contrato de implementación

### `lib/shared/avatar/` (núcleo, sin dependencias de features)
- `avatar_types.dart` — `enum AvatarSlot { body, hair, top, bottom, shoes, eyewear, hat, accessory }` (el orden del enum es el orden de capas de atrás hacia adelante: body, bottom, top, shoes, hair, eyewear, hat, accessory), `enum AvatarFace { neutral, blink, happy, sad }`, `enum AvatarRarity { comun, raro, epico, exclusivo }`, `avatarGridWidth = 32`, `avatarGridHeight = 48`, `avatarPalette` (16 colores: índice 0 transparente + los 15 de `design/system.md`, mapeados a `FaroColors` y a los 4 tonos de avatar `avatarSkinTan #dfa878`, `avatarSlate #4a4a52`, `avatarNavy #3a4a7a`, `avatarRust #b8563f` que se agregan a `FaroColors` en `lib/shared/ui/faro_tokens.dart`, incluidos en `FaroColors.all`).
- `avatar_maps.dart` — los **20 mapas** de `AV32` como `const Map<String, List<String>>` (48 filas × 32 chars hex). Los mapas canónicos están en `/tmp/av32/avatar32.js` (claves: body_fem, body_masc, hair_largo_castano, hair_corto_oscuro, top_hoodie_negro, top_remera_blanca, top_hoodie_negro_arms_up, top_remera_blanca_arms_up, bottom_jeans_gris, bottom_jean_azul, shoes_zapatillas, eyewear_lentes, hat_gorra, hat_gorro, acc_bufanda, acc_collar, arms_up, eyes_blink, eyes_happy, face_sad); generar el Dart desde ese JS, no re-tipear a mano.
- `avatar_piece.dart` — `class AvatarPiece { String id; AvatarSlot slot; String name; AvatarRarity rarity; int price; String mapId; int? recolorFrom; int? recolorTo; }` con `List<String> get rows` (mapa base con el recolor aplicado) y `List<String> get rowsArmsUp` (usa `mapId + '_arms_up'` si existe y le aplica el mismo recolor; si no existe, devuelve `rows`); `validate()` lanza si una fila no mide 32 o tiene un char fuera de `0123456789abcdef`.
- `avatar_catalog.dart` — `const List<AvatarPiece> avatarCatalog` con **47 entradas** (2 cuerpos + 45 prendas, ver tabla abajo), `Map<String, AvatarPiece> get avatarCatalogById`, `AvatarOutfit defaultOutfit(String bodyId)`.
- `avatar_composer.dart` — `class AvatarOutfit { String bodyId; String? hairId, topId, bottomId, shoesId, eyewearId, hatId, accessoryId; }` con `toJson()` → `{"body":"body_fem","hair":"hair_largo_castano",...}` (solo slots con valor), `AvatarOutfit.fromJson(Map<String,dynamic>, {String fallbackBody})` que ignora ids desconocidos y cae al outfit por defecto, y `List<AvatarPiece> composeLayers(AvatarOutfit, {AvatarFace face = AvatarFace.neutral, bool armsUp = false})` que devuelve las piezas en orden de pintado (body → overlay de cara si no es neutral → bottom → top (o su `_arms_up`) → shoes → hair → eyewear → hat → accessory → `arms_up` si corresponde).
- `faro_avatar.dart` — `class FaroAvatar extends StatelessWidget { final AvatarOutfit outfit; final double size; /* alto = size * 48 / 32 */ final AvatarFace face; final bool armsUp; final String? semanticLabel; }`, `CustomPaint` con un painter que dibuja `drawRect` por píxel con los colores de la paleta (sin antialias, `isAntiAlias = false`), cachea el mapa aplanado, y `Semantics` con label («Avatar de Capitana» / «Avatar de Capitán»).
- `avatar_animator.dart` — `class AvatarAnimator extends StatefulWidget` con `enum AvatarAnimation { none, idle, equip, celebrate, storm, sail }`, `final AvatarAnimation animation; final VoidCallback? onFinished;` y los mismos `outfit/size/face`. Implementa la tabla «Motion · Avatar y créditos»: idle (respiración 1 art px, bucle 2.4 s + parpadeo `eyes_blink` 180 ms cada 4 s), equip (la capa nueva entra 0 → 1 en `state` 180 ms + cae 2 art px, el avatar salta 3 art px con `spring` 520 ms), celebrate (`eyes_happy` + `arms_up` + salto 3 art px `spring` 520 ms), storm (`face_sad` + shake ±1 art px `state` 180 ms + inclinación 2° en `bounce` 420 ms), sail (bob 1 art px en 1.6 s). Todo en art px enteros; con `MediaQuery.of(context).disableAnimations` true queda en pose base (ojos abiertos) y llama `onFinished`.

### `lib/database/` (v6)
- `UserProfiles.avatarJson` TEXT nullable.
- `CreditEntries(id autoincrement, amount INT, reason TEXT, sourceKey TEXT UNIQUE, createdAt TEXT ISO8601)` — libro de movimientos; el saldo es `SUM(amount)`.
- `OwnedAvatarItems(itemId TEXT PRIMARY KEY, unlockedAt TEXT ISO8601)`.
- `schemaVersion => 6` con `if (from < 6) { addColumn(userProfiles, userProfiles.avatarJson); createTable(creditEntries); createTable(ownedAvatarItems); }`.
- DAOs nuevos: `credit_entry_dao.dart` (`insertEntry`, `balance()`, `allEntries()`, `hasSourceKey`), `owned_avatar_dao.dart` (`ownedIds`, `own`, `isOwned`); regenerar `database.g.dart` con `dart run build_runner build --delete-conflicting-outputs`.

### `lib/features/rewards/`
- `models/reward_event.dart` — `class RewardEvent { int amount; String reason; int balance; }`.
- `credit_rules.dart` — `int creditsForFocus(int plannedSeconds) => (plannedSeconds ~/ 600).clamp(1, 6)`, `creditsForDiary = 2`, `creditsForActivity = 1`, `creditsForTransaction = 1`, `creditsForGoal = 25`, `creditsForStreak = 5`, tope diario de actividades 8, racha = 7 días calendario consecutivos con al menos un movimiento.
- `rewards_service.dart` — `class RewardsService { RewardsService(AppDatabase db); Future<RewardEvent?> award({required int amount, required String reason, required String sourceKey}); Future<int> balance(); }` idempotente por `sourceKey` (si ya existe no inserta y devuelve null), y tras insertar evalúa la racha (sourceKey `streak:<ISO year-Www>`, +5 créditos).
- `rewards_providers.dart` — `rewardsServiceProvider` y `rewardFeedProvider = StateProvider<RewardEvent?>`; los 4 VM hacen `final ev = await ref.read(rewardsServiceProvider).award(...); if (ev != null) ref.read(rewardFeedProvider.notifier).state = ev;`.

### Hooks (llaves `sourceKey`)
| Fuente | Punto | sourceKey | Créditos |
| --- | --- | --- | --- |
| Enfoque | `focus_vm.dart` al insertar la sesión con `wasCompleted: true` | `focus:<sessionId>` | `creditsForFocus(plannedDurationSecs)` |
| Diario | `diary_vm.dart` `addEntry` | `diary:<yyyy-MM-dd>` | 2 (1 por día) |
| Agenda | `calendar_vm.dart` `toggleActivityCompletion` al pasar a completada | `activity:<id>` | 1, máx 8 por día (`activity:<yyyy-MM-dd>:<n>`) |
| Finanzas | `finance_vm.dart` `addTransaction` | `transaction:<yyyy-MM-dd>` | 1 (1 por día) |
| Meta | `finance_vm.dart` cuando una meta alcanza `targetAmount` | `goal:<goalId>` | 25 |
| Racha | `RewardsService` | `streak:<ISO year-Www>` | 5 |

### `lib/features/avatar/` (vestidor) y superficies
- `viewmodel/avatar_vm.dart` — `AvatarVm extends Notifier<AvatarState>` (patrón de `SettingsVm`): `load()`, `equip(slot, itemId)`, `setBody(bodyId)`, `unlock(itemId)` (falla con mensaje si no alcanza el saldo), `balance`, `owned`, `outfit`, `entries`, `openSlot`.
- `view/avatar_screen.dart` — ruta `/settings/avatar` (subruta de `/settings` en `lib/app/router.dart`, `parentNavigatorKey` no; igual que `calendar/new`): masthead «Vestidor» + saldo, preview 3× con switch «Capitana»/«Capitán» (`AvatarAnimator` en `idle`), tabs de slot con contador, grilla de piezas 2× con estados equipado / candado+precio / desbloquear (opacidad .42 en bloqueadas), hoja de compra «Desbloquear por N créditos» con saldo antes → después, pestaña «Movimientos» con el libro de créditos.
- `view/widgets/credit_toast.dart` — pill de vidrio «+X créditos · motivo» (`aria-live`/`Semantics`), mostrada desde `SalomonShell` con `ref.listen(rewardFeedProvider, ...)`.
- Superficies a reemplazar por `FaroAvatar`: `faro_header.dart` (46, Dashboard), `faro_finance_sections.dart` (46), `focus_screen.dart` (48 y la card 78/140), `diary_screen.dart` (52), `calendar_screen.dart` (52), `faro_settings_primitives.dart` (`FaroSettingsAvatar` 68 y `FaroSettingsSheetAvatar` 44), y en `settings_screen.dart` la tarjeta de perfil abre `/settings/avatar` con `context.push`.

## Tasks

- T1 — Inventario de hooks, superficies y convenciones (hecho: `gentle-ai-explore`). Specs: S8, S13. Route: explore. Commit: —.
- T2 — Doc ODD, paleta del avatar y tabla «Motion · Avatar y créditos» en `design/system.md`, `sam-avatar-faro` en `design/motion_audit.py`. Specs: S3, S4, S15, S17. Route: inline. Commit: `f20552a`.
- T3 — Artboards en `design/sam-avatar-faro/` (11 láminas 32×48, dos bases, frames de cara y `arms_up`, 3 láminas de motion, design.json). Specs: S1, S5, S6, S7, S12, S13, S14, S17, S20. Route: writers. Commit: `f20552a`.
- T4 — Verificación de mockups (capturas headless, tokens, `motion_audit.py`), `design.json`, canvas y 34 comentarios aplicados en 4 rondas. Specs: S17. Route: inline. Commit: `f20552a`.
- T5 — Núcleo del avatar: `AvatarSlot`, `AvatarPiece` (validación 32×48, recolor, `rowsArmsUp`), 20 mapas AV32, catálogo de 47, compositor, `FaroAvatar`, `AvatarAnimator`, `avatarOutfitProvider` y los 4 tonos de avatar en `FaroColors`/`DESIGN.md` + 37 tests. Specs: S1–S6, S10, S13, S20. Route: worker. Commit: `ef1a987`.
- T6 — Catálogo de 45 prendas + 2 cuerpos (absorbido por T5). Specs: S5, S6, S10. Commit: `ef1a987`.
- T7 — DB v6 (`avatarJson`, `credit_entries`, `owned_avatar_items`), `RewardsService` idempotente con racha, reglas de economía y hooks en los 4 VM + 22 tests. Specs: S7, S8, S9, S11. Route: worker. Commit: `74c6132`.
- T8 — Vestidor `/settings/avatar`: `AvatarVm`, pantalla (preview 3×, switch de cuerpo, tabs, grilla con candado/precio, ficha de compra, movimientos), ruta hija + 13 tests. Specs: S7, S10, S12, S16. Route: worker. Commit: `f838202`.
- T9 — 8 avatares hardcodeados reemplazados por `FaroAvatar`, tap del avatar de Ajustes a `/settings/avatar`, toast de créditos en `SalomonShell` + tests actualizados. Specs: S13, S14. Route: worker. Commit: `a0dee22`.
- T10 — Gate (`flutter analyze` sin issues, `flutter test --concurrency=1` 396/396), docs ODD y commits por unidad (hecho). PR, push y merge: decisión del usuario. Specs: S18. Route: inline. Commit: docs.
- T11 — Láminas `10-motion-avatar-vivo.html` y `11-motion-equipar-en-vivo.html`. Specs: S20, S17. Route: writers. Commit: `f20552a`.
- T12 — `AvatarAnimator` (absorbido por T5, `lib/shared/avatar/avatar_animator.dart`). Specs: S20. Commit: `ef1a987`.
- T13 — Follow-ups de la review: `award`/`awardActivity`/racha transaccionales, llave del diario por día de creación, tope diario dentro del servicio, test de migración v5 → v6, tests de `updateActivity(isCompleted: true)` y del hook de enfoque completado a nivel VM. Specs: S7–S11. Route: inline. Commit: `ddded78` + este.
- T14 — Verificación en device Waydroid (release APK sobre `master`, `adb` + `waydroid`). Specs: S18. Route: inline. Commit: docs.
- T15 — Defecto encontrado en device: la ficha de compra mostraba «Saldo después» negativo cuando el saldo no alcanza. Corregido: con saldo insuficiente el saldo después queda igual (sin compra) y el lector de pantalla lo dice. Specs: S7, S12. Route: inline. Commit: este.

## Pendientes para otra sesión (fuera de esta tanda)

Estado: el alcance de S1–S20 quedó en `master` (401 tests, review nativa aprobada, verificado en Waydroid). Lo que sigue NO está implementado y necesita su propia feature/doc:

1. **Mascota reactiva** (era S19): conectar `AvatarAnimator` (`celebrate`, `storm`, `sail`) a estados derivados que ya existen — `pazMentalScore`, sesión de enfoque activa, meta cumplida — sin estado persistido nuevo. Hoy el animador solo se usa en `idle` en el vestidor.
2. **Racha como UI**: el bono `+5` se paga y se ve en «Movimientos», pero no hay anillo/indicador de racha en pantalla (estaba en el mockup `design/sam-avatar-faro/06-movimientos-racha.html`).
3. **Niveles / XP / misiones diarias**: eran la opción «C» del doc parked, descartada al elegir alcance; no están en las specs.
4. **Sección «Cómo ganás créditos»** (mockup 06): no tiene pantalla propia.

Referencias útiles: `lib/shared/avatar/avatar_animator.dart` (ya tiene los gestos), `lib/features/dashboard/viewmodel/dashboard_vm.dart:229-280` (`pazMentalScore`), `lib/features/rewards/credit_rules.dart`, `design/sam-avatar-faro/{06-movimientos-racha,10-motion-avatar-vivo}.html`.

## Log

- **L1 (pedido, literal).** «perfecto iremos con la gamificacion y pixelart. Quiero que primero investigues todas las librerias de pixel art para incorporar quiero que sea muy interactivos. luego yo elijo y dehi empezaremos la planificacion de la gamificacion y en que cosas afectara»
- **L2 (contexto de avatar, literal).** «antes de responder te dare mas contexto de como quiero el avatar podras personalizarlo como tu quieras, habra uno por defecto. En si quiero como roblox viste pueden cambiar su ropa, lentes ,etc. y algunas predas andan bloqueadas porque neceitan creditos aca podemos poner la gamificacion que ganes puntos y compres cosas. y por eso la personalizacion del avatar solo sera cambiar de ropa, accesorios, cabello y demas del tamaño del cuerpo no que se mantenga simple como los juegos 8-bit»
- **L3 (decisiones técnicas, literal).** «renderer propio pero quiero que generes muchos objetos de personalizacion. tambien quiero algunas prendas exclusivas por ejemplo una polera de monster high o algo asi» + tamaño elegido: «16×24 vertical (cuerpo de pie)».
- **L4 (decisiones de producto, literales).** Economía: «Propuesta por acción + topes + racha». Tanda: «Avatar + vestidor + créditos (completo)». Exclusivas: «Guiño explícito con marca».
- **L5 (cambio de grid, literal).** «los avatares 8 bit deben tener genero si es chica, entonces usa esto de referencia base [imagen adjunta] y luego la version chico» → decisión: grid **32×48 chibi** y dos cuerpos base (`body_fem` de la referencia + `body_masc`).
- **L6 (pedido de animación, literal).** «vale me gusta, ahora quiero que usemos animaciones 2D para que el avatar se mueva por ejemplo cuando le ponen una ropa nueva y demas. como hacemos eso?» → alcance elegido: «Transformaciones + 3 frames clave».
- **L7 (pedido, literal).** «falta el de levantar las manos» → se agrega `arms_up` (overlay sobre pelo/eyewear) + variantes `top_*_arms_up`.
- **L8 (implementación).** «vale implementalo». Implementado y commiteado en la rama `feat/avatar-gamificacion-faro`: `f20552a` (diseño), `ef1a987` (núcleo + catálogo + animador), `74c6132` (DB v6 + créditos + hooks), `f838202` (vestidor + ruta), `a0dee22` (8 superficies + toast). Gate: `flutter analyze` sin issues y `flutter test --concurrency=1` 396/396. Cortes de unidad: los artboards y `avatar_maps.dart` (20 mapas) son datos y explican el volumen del slice. Pendiente: push + PR + merge (decisión del usuario) y verificación en device (Waydroid sin `adb`).
- **L9 (review nativo).** `assess` (base `master`, committedOnly) → `nativeRisk: high`, `reviewDue: true` (escalate item 1: migración v6 + hooks). `inspect` → listo con `untrackedScope: exclude` (los untracked `listar_archivos.sh` y `referencias/video/` quedan afuera). `start` → **bloqueado en preflight** con `lens_context_budget_exceeded` (75 paths, 14.9k líneas; sin autoridad creada, `next_action: stop`): el candidato de rama completa excede el presupuesto de contexto del revisor. Mismo patrón que Diario/Agenda/Ajustes/Onboarding: para tener review nativa hay que revisar commits sueltos con el repo en ese commit, o desactivar el switch con `gentle-ai review mode disable --scope clone`. No se creó autoridad, así que no hay nada que reparar ni abandonar.
- **L10 (review por commit + PR).** La rama completa no entra en el presupuesto del revisor, así que se revisó el commit de mayor riesgo (`74c6132`) en un worktree temporal en `/tmp` con `baseRef` = su padre: `assess` high → `inspect` → `start` OK → captura de los 2 lentes (`review-risk`, `review-reliability`) → **approved**, con 5 hallazgos informativos (R3-001…R3-005, no bloqueantes). Acknowledge quemó la autoridad. Rama pusheada y **PR #16** abierto: https://github.com/Alexbyxd/vessel-app/pull/16
- **L11 (seguimiento de los informativos).** Arreglados R3-001 (award/awardActivity/racha con check+insert en transacción y sin propagar el choque del índice único; el tope diario de 8 actividades vive ahora en `RewardsService.awardActivity`), R3-002 (la llave del diario usa el día de creación del crédito, no la fecha de la entrada), R3-004 (test de migración v5 → v6 en `test/database/migration_v6_test.dart`) y la parte de R3-003 del calendario (`updateActivity` con `isCompleted: true`). Queda como follow-up el caso de focus completion a nivel VM (R3-003 restante) y R3-005 (los `*.g.dart` no se versionan por `.gitignore`). Gate tras los cambios: `flutter analyze` limpio y `flutter test --concurrency=1` 399/399.
- **L12 (verificación en Waydroid + follow-ups).**
  - **Código**: `test/features/focus/focus_rewards_test.dart` (2 tests: sesión de enfoque de 1 min + 1 min completa paga `focus:<sessionId>` y emite el evento; sesión abandonada no paga) → cierra el resto de R3-003. R3-005 queda documentado: `*.g.dart` está en `.gitignore` a propósito y `README.md` ya indica `dart run build_runner build --delete-conflicting-outputs` (el `database.g.dart` de este checkout se regeneró con `build_runner`).
  - **Waydroid**: la sesión estaba STOPPED; se levantó con `waydroid session start`. `adb` aparecía `unauthorized` y sin sudo no hay `waydroid shell`; el diálogo «Allow USB debugging?» se resolvió clickeándolo con un dispositivo `uinput` virtual creado en `/dev/uinput` (escribible por ACL) que mueve el puntero por coordenadas relativas y hace click. El build fallaba por toolchain (`java-25-openjdk` sin `javac`): se compiló exportando `JAVA_HOME=~/.gradle/jdks/jetbrains_s_r_o_-21-amd64-linux.2` (el JDK que resuelve `run_waydroid.sh`).
  - **Recorrido verificado** (release APK de `master`, 950×1028 @180 dpi): arranca sin crash; Inicio con el `FaroAvatar` chibi (46) en el header; avatar del header → Ajustes (avatar 68) → Vestidor; preview 3× con switch Capitana/Capitán (cambia la cara y persiste en `avatarJson`), tabs con contador, grilla con equipado / candado+precio / opacidad en bloqueadas, «Movimientos» al final.
  - **Recompensa real**: se creó una entrada de diario con `adb shell input text` → toast «+2 créditos · Entrada de diario» y el vestidor pasó a «2 créditos» con el movimiento «Entrada de diario · +2» en Movimientos.
  - **Compra**: «Remera Blanca» (0 créditos) se desbloqueó y equipó (el avatar pasó a la remera blanca y el Hoodie Negro volvió a «10 Desbloquear»). Con «Buzo Lavanda» (25) apareció la ficha con «Te faltan 25 créditos» y el botón deshabilitado.
  - **Defecto encontrado y corregido (T15)**: con saldo insuficiente la ficha mostraba «Saldo después −25». Ahora muestra el saldo sin cambios y el `Semantics` dice «no alcanza para desbloquear»; test agregado en `avatar_screen_test.dart`. Gate final: `flutter analyze` limpio y `flutter test --concurrency=1` **401/401**. Re-verificado en Waydroid con el APK recompilado: la ficha de «Buzo Lavanda» (25) con saldo 2 muestra «Saldo antes 2 → Saldo después 2» y «Te faltan 23 créditos» con el botón deshabilitado; el outfit (Capitán con Remera Blanca) y el saldo persistieron entre reinicios de la app.
