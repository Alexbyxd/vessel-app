# Faro Pastel · Implementar Inicio (ref5) en Flutter

Dirección nueva **Faro Pastel** (paleta ref5 + Material 3 Expressive + Liquid Glass). Se implementa **solo Inicio** y el dock global; el resto de las pantallas conserva los tokens legacy (Soft Tock) hasta su rediseño.

## Specs

- **S1 — DESIGN.md = fuente de verdad.** `app/DESIGN.md` queda reescrito a Faro Pastel (paleta medida de `referencias/ref5.jpg`, tipografía 600–900, radios, glass, motion, componentes). Texto literal del usuario: «primero actualiza el design.md con todo lo nuevo para que los siguientes diseños sigan el nuevo sistema de diseño y luego implementalo».
- **S2 — Fidelidad a la referencia viva.** La implementación de Inicio sigue `design/sam-inicio-ref5/01-inicio-ref5.html` (composición, paleta, doodle del faro, gráfico, cards de ánimo/agenda, FAB y dock de vidrio) con `MediaQuery.disableAnimations` congelando animaciones en estado final.
- **S3 — Datos reales, no inventados.** La VM de Inicio expone serie semanal (7 días Lun–Dom), serie mensual (5 semanas del mes), split Efectivo/Tarjeta, delta vs período anterior, ánimo de los últimos 7 días y actividades de hoy; todo derivado de los DAOs existentes (`transactionDao`, `diaryEntryDao`, `activityDao`).
- **S4 — Dock global de vidrio.** `salomon_shell.dart`: píldora oscura translúcida (`FaroGlass`), 5 destinos solo icono con `Semantics`, indicador circular lavanda que se traslada 480 ms, inactivos blanco 62 %, auto-hide por scroll y safe-area conservados.
- **S5 — Motion M3 Expressive.** ButtonScale, container transform del dock, morfos del gráfico al alternar Semana/Mes, LikeBounce de la campana, StaggeredList/FadeInUp y llenado de barras/anillo; `prefers-reduced-motion`/`disableAnimations` en todo.
- **S6 — A11y.** Semantics en avatar (Ajustes), campana (`button`, `toggled`), toggle (`selected`), FAB (`Nuevo gasto`), filas y dock; contraste ≥ AA; `:focus-visible`; tap targets ≥ 44.
- **S7 — Regresión.** `flutter analyze` limpio y `flutter test` completo verde. Tests de dashboard y shell reescritos sobre la estructura nueva; tests de VM existentes verdes y ampliados.
- **S8 — Alcance.** No se tocan otras pantallas ni se elimina `AppColors` (legacy) hasta que cada pantalla se rediseñe; `faro_tokens.dart` es el contrato de la nueva paleta.

## Tasks

- T1 — `app/DESIGN.md` + `design/system.md` + `app/lib/shared/ui/faro_tokens.dart` (colores, tipografía, radios, glass, motion, sombras). Hecho por el padre.
- T2 — `test/app/faro_tokens_test.dart` (contrato contra DESIGN.md) + `salomon_shell.dart` al dock de vidrio Faro + `salomon_shell_test.dart` reescrito + `design/system.html` regenerado al sistema Faro. Worker A.
- T3 — `dashboard_vm.dart` con los datos nuevos (+ `dashboard_vm_test.dart`), `dashboard_screen.dart` + widgets locales al artboard ref5, y `dashboard_screen_test.dart` reescrito. Worker B.

## Log

- **L1 (pedido, literal).** «perfecto me gusta primero actualiza el design.md con todo lo nuevo para que los siguientes diseños sigan el nuevo sistema de diseño y luego implementalo». → S1–S8.
- **L2 (contexto previo).** El usuario rechazó el rediseño anterior («sabes que no me gusta para nada el diseño»), pidió rediseñar solo la página principal fiel a `referencias/ref5.jpg`, y luego sumó «agrega liquid glass y material 3 expressive» sobre ese mockup (`design/sam-inicio-ref5/01-inicio-ref5.html`, aprobado con «perfecto me gusta»).
- **L3 (arranque).** Escrito `app/DESIGN.md` (Faro Pastel), `design/system.md` y `app/lib/shared/ui/faro_tokens.dart`. Lanzados T2 (Worker A) y T3 (Worker B) en paralelo sobre superficies disjuntas.
- **L4 (entrega T2–T4).** T2: `faro_tokens_test.dart`, `salomon_shell.dart` a dock de vidrio Faro (indicador lavanda que viaja 480 ms, 5 iconos, foco, fallback sin blur), `design/system.html` regenerado a Faro Pastel. T3: `dashboard_vm.dart` con `weekSpending`/`weekPreviousTotal`/`monthSpendingByWeek`/`monthPreviousTotal`/`weekCashShare`/`weekCardShare`/`weekMoods` y `dashboard_screen.dart` + 9 widgets `faro_*.dart` + sheets Faro. Gate completo: `flutter analyze` → `No issues found!`; `flutter test` → `+254: All tests passed!` (el contrato viejo `AppColors ↔ DESIGN.md` de `theme_test.dart` pasó a snapshot legacy porque DESIGN.md ahora es Faro; el contrato nuevo está en `faro_tokens_test.dart`). En Waydroid (950×1028 a 180 dpi = 844×914 dp): release 27.4 MB, PSS 131 MB, Inicio Faro renderizado con datos reales/vacíos; dos ajustes posteriores: chip delta sin estirarse a todo el ancho (`faro_spending_chart.dart`) y columna de contenido centrada con `maxWidth 480` + FAB alineado a la columna (`dashboard_screen.dart`), con `dart format`, analyze limpio y 25/25 tests de dashboard verdes.
- **L5 (pausa y handoff).** El usuario cierra acá: «lo dejaremos hasta aca en otra session hare lo de finnzas dejalo todo listo». Dejado listo: `flutter analyze` limpio, `flutter test` 254/254 verdes, sin daemons de Gradle vivos, app corriendo en Waydroid (pid 2314), y guía de arranque para Finanzas en `odd/tasks/faro-pastel-finanzas.md`. Nada commiteado.
