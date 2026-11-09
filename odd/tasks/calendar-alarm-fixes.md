# Calendar Alarm Fixes — ODD feature document

> Ruta: implementación orgánica directa (no SDD). TDD estricto: NO activo
> (fuente: el repo tiene `flutter_test` y tests existentes, pero sin config de
> strict-TDD; se usan checks funcionales ordinarios: `flutter analyze` +
> `flutter test`). Sin git en este entorno → sin work-unit commits; el avance se
> registra acá y en el mirror de Engram.

## Objective

Que las alarmas del calendario realmente suenen en un dispositivo moderno:
sonido default del OS, permiso de notificaciones, scheduling con errores
visibles y reprogramación al arrancar.

## Problem

La auditoría previa encontró: `assetAudioPath` apuntaba a un mp3 inexistente
y sin declarar en pubspec; sin `POST_NOTIFICATIONS` ni pedido en runtime;
schedule fire-and-forget con `catch` vacío; nada reprograma alarmas tras
reiniciar; `AlarmService.rescheduleAll` sin llamadas; badge `'[]'` inconsistente.

## Why

El usuario creía que la alarma funcionaba (snackbar de éxito) aunque el SO
jamás la disparaba. Prioridad: honestidad del feedback + disparo real.

## Scope (autorizado por el usuario)

- `lib/features/calendar/viewmodel/calendar_vm.dart`
- `lib/features/calendar/view/activity_form_screen.dart`
- `lib/features/calendar/view/calendar_screen.dart`
- `lib/features/calendar/view/activity_timeline_screen.dart`
- `lib/core/alarm_schedule.dart` (nuevo: planner puro testeable)
- `lib/core/calendar_permissions.dart` (nuevo: helper de permisos)
- `lib/main.dart` (reprogramación al arranque vía VM)
- `android/app/src/main/AndroidManifest.xml`
- `pubspec.yaml` (solo si `permission_handler` lo requiere)
- `test/features/calendar/alarm_schedule_test.dart` (nuevo)
- `test/features/calendar/calendar_vm_alarms_test.dart` (nuevo)

Fuera de alcance: push/PR/merge (decisión del usuario), cambio de plugin de
alarmas, sonidos custom por actividad.

## Tasks

- [x] T1 — Sonido default del dispositivo: `assetAudioPath: null` en VM
  (el paquete `alarm` usa el sonido de alarma default del OS con `null`) y en
  `AlarmService`; quitar import sin uso en el form. Checks: analyze + test.
- [x] T2 — Manifest: agregar `POST_NOTIFICATIONS`. Checks: lectura del XML.
- [x] T3 — Permisos en runtime con `permission_handler`: helper
  `ensureCalendarAlarmPermissions()` (notificaciones + exact alarm), pedir al
  guardar con alarma, snackbar explicativo si se deniega (se guarda igual).
  Checks: analyze + test del helper puro donde aplique.
- [x] T4 — Schedule honesto: `_schedule/_cancel` a `Future`, `await`
  `Alarm.set/stop`, `debugPrint` en fallos, contar programadas y avisar con
  warning si alguna falla (el guardado en DB sigue exitoso). Checks: analyze.
- [x] T5 — Reprogramación al arranque: `reschedulePendingCalendarAlarms()`
  en el VM (solo pendientes y futuras) + llamada inicial; llamar también
  `AlarmService.rescheduleAll()` para las de reloj. Idempotente.
  Checks: analyze + test.
- [x] T6 — Fix `'[]'`: helper `hasAlarms(String?)` y usarlo en
  `calendar_screen` + `timeline` (lista y diálogo). Checks: analyze + test.
- [x] T7 — Archivos de prueba: `alarm_schedule_test.dart` (planner puro:
  futuro/pasado/vacío/límite 10/IDs) + `calendar_vm_alarms_test.dart`
  (VM: pasado no programa, completada no reprograma, reschedule). Checks: test.
- [x] T8 — Verificación final: `flutter analyze` y `flutter test` en verde.
  Checks: salida de ambos comandos.

## Acceptance criteria

- Actividad futura + alarma "5 min antes" deja una alarma programada visible
  con `Alarm.getAlarms()` y suena con el sonido default del dispositivo.
- Sin permiso de notificaciones, el usuario recibe explicación (no silencio).
- Tras reiniciar, las pendientes futuras se reprograman solas.
- `flutter analyze` sin issues nuevos; `flutter test` en verde.

## Delivery

- Forecast: ~350 líneas autoradas → entrega única, sin split.
- Sin git disponible: no hay commits ni PR; la evidencia queda en este doc.

## Progress

- T1–T6 implementados (23-sep-2026). Evidencia: `calendar_vm.dart`
  (`assetAudioPath: null`, schedule/cancel con `await` + `debugPrint`,
  `rescheduleOnStartup`), `alarm_schedule.dart` (planner puro + `hasAlarms`),
  `calendar_permissions.dart` (helper), form con aviso honesto, manifest con
  `POST_NOTIFICATIONS`, `permission_handler: ^13.0.2` en pubspec.
- T7: `alarm_schedule_test.dart` (10 casos) + `calendar_vm_alarms_test.dart`
  (7 casos con scheduler fake) + `calendar_vm_test.dart` existente adaptado
  (inyecta fakes: sin `Alarm.init` el plugin real nunca resuelve y cuelga).
- T8: `flutter test test/features/calendar` → 23/23 verde.
  `flutter analyze` → 0 errores (146 infos/warnings pre-existentes de estilo +
  2 `unused` pre-existentes). Suite completa: fallan 2 tests de
  `dashboard_vm_test` (score 50 vs 100) — pre-existentes, sin relación
  (ningún archivo tocado los alcanza).
- Sin git en el entorno: no hay commits; tampoco push/PR (decisión del usuario).
- RDD off por defecto: sin revisión nativa; verificación = analyze + test.

## Next step

- Probar en dispositivo: actividad a +10 min con alarma "5 min antes" → debe
  sonar con el sonido default del celular. Sin permiso → aviso explicativo.

## Next step

- T1.
