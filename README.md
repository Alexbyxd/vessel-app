# Vessel — Personal Finance & Lifestyle Companion

> A beautiful, privacy-first Flutter app to track expenses, savings, habits, diary entries, and focus sessions — all in one place.

![Vessel App](assets/icon/icon.png)

---

## ✨ Features

| Module | Description |
|--------|-------------|
| 💰 **Finanzas** | Ingresos, gastos, categorías personalizadas, balances efectivo/tarjeta, historial de transacciones |
| 🎯 **Metas de Ahorro** | Crea metas, asigna fondos, progreso visual automático |
| 📅 **Calendario** | Actividades/eventos con vista mensual y recordatorios |
| 📓 **Diario Personal** | Entradas con estado de ánimo (enum restringido), búsqueda y filtrado |
| 🧠 **Focus Timer** | Sesiones de enfoque tipo Pomodoro, historial y estadísticas |
| 📊 **Dashboard** | Resumen unificado: balance, ahorros, actividad reciente, racha de focus |
| ⚙️ **Ajustes** | Tema (claro/oscuro/sistema), moneda, notificaciones, respaldo de datos |
| 🚀 **Onboarding** | Configuración guiada al primer uso (perfil, moneda, metas iniciales) |

---

## 🏗 Arquitectura

```
lib/
├── app/              # Configuración global (router, theme, providers)
├── core/             # Utilidades compartidas (extensiones, constantes, errores)
├── database/         # Drift ORM: tablas, DAOs, migraciones, codegen
├── features/         # Clean Architecture por feature
│   ├── calendar/     # Actividades y vistas de calendario
│   ├── dashboard/    # Vista principal unificada
│   ├── diary/        # Diario personal con moods
│   ├── finance/      # Transacciones, balances, categorías
│   ├── focus/        # Timer y estadísticas de focus
│   ├── onboarding/   # Flujo de bienvenida
│   ├── settings/     # Preferencias de usuario
│   ├── shared/       # Widgets y lógica compartida entre features
│   └── splash/       # Pantalla de carga inicial
├── shared/           # Widgets base, temas, componentes UI reutilizables
└── main.dart         # Punto de entrada
```

**Patrones:** Riverpod (estado), go_router (navegación), Drift (DB reactiva), shadcn_flutter (UI), flutter_animate (animaciones).

---

## 🗄 Base de Datos (Drift / SQLite)

| Tabla | Propósito |
|-------|-----------|
| `UserProfiles` | Perfil único del usuario (nombre, edad ≥ 0) |
| `Balances` | Efectivo y tarjeta (singleton, default 0.0) |
| `Activities` | Eventos de calendario (título, fecha/hora requeridos) |
| `Categories` | Categorías gasto/ingreso personalizadas |
| `Transactions` | Movimientos (atómicos: actualizan balance en transacción) |
| `SavingsGoals` | Metas de ahorro con target y progreso |
| `SavingsAllocations` | Transferencias atómicas a metas (actualizan balance + goal) |
| `MonthlyBudgets` | Límites mensuales (unique year/month, peace score) |
| `DiaryEntries` | Entradas de diario con mood enum validado |
| `FocusSessions` | Historial de focus (duraciones ≥ 0) |

**Regenerar código tras cambios en schema:**
```bash
dart run build_runner build --delete-conflicting-outputs
```

---

## 🚀 Getting Started

### Prerrequisitos
- Flutter SDK ≥ 3.22 (Dart ≥ 3.4)
- Android Studio / Xcode / VS Code
- Dispositivo/emulador Android (API 21+) o iOS (13+)

### Instalación
```bash
# Clonar
git clone https://github.com/<tu-usuario>/vessel-app.git
cd vessel-app/app

# Dependencias
flutter pub get

# Generar código (Drift, icons, etc.)
dart run build_runner build --delete-conflicting-outputs

# Ejecutar
flutter run
```

### Build para producción
```bash
# Android
flutter build apk --release        # APK
flutter build appbundle --release  # AAB (Play Store)

# iOS
flutter build ios --release

# Web
flutter build web --release

# Desktop
flutter build linux --release
flutter build macos --release
flutter build windows --release
```

---

## 🎨 Iconos y Branding

| Archivo | Uso |
|---------|-----|
| `assets/icon/icon.png` | Icono principal (512×512) |
| `assets/icon/icon_foreground.png` | Foreground adaptativo (Android) |

Generados automáticamente con `flutter_launcher_icons`:
```bash
dart run flutter_launcher_icons
```

Configuración en `pubspec.yaml` → `flutter_launcher_icons`.

---

## 📱 Plataformas Soportadas

| Plataforma | Estado | Mínimo |
|------------|--------|--------|
| Android | ✅ | API 21 (Android 5.0) |
| iOS | ✅ | iOS 13 |
| Web | ✅ | Chrome/Edge/Firefox/Safari modernos |
| Linux | ✅ | GTK 3 |
| macOS | ✅ | macOS 10.14 |
| Windows | ✅ | Windows 10 |

> **Nota:** Alarmas (`alarm` package) solo funcionan en Android/iOS. En desktop/web la app inicia sin alarmas.

---

## 🔒 Privacidad y Datos

- **100% local:** La base de datos SQLite vive en el dispositivo. Sin cloud, sin tracking, sin cuentas.
- **Sin permisos innecesarios:** Solo pide notificaciones (recordatorios) y ubicación opcional (mapa en finanzas).
- **Backup manual:** Exporta/importa tu BD desde Ajustes → Respaldos.

---

## 🛠 Scripts Útiles

```bash
# Análisis estático
flutter analyze

# Tests
flutter test

# Formateo
dart format .

# Ver dependencias desactualizadas
flutter pub outdated

# Limpiar todo
flutter clean && flutter pub get && dart run build_runner build --delete-conflicting-outputs
```

---

## 📦 Dependencias Principales

| Paquete | Versión | Uso |
|---------|---------|-----|
| `drift` | ^2.20 | ORM reactivo SQLite |
| `sqlite3_flutter_libs` | ^0.6 | SQLite nativo |
| `flutter_riverpod` | ^3.3 | Estado reactivo |
| `go_router` | ^17.3 | Navegación declarativa |
| `shadcn_flutter` | ^0.0.52 | UI components |
| `flutter_animate` | ^4.5 | Animaciones fluidas |
| `alarm` | ^5.5 | Alarmas nativas (mobile) |
| `flutter_map` | ^7.0 | Mapas (OpenStreetMap) |
| `permission_handler` | ^13.0 | Permisos runtime |

Ver `pubspec.yaml` para lista completa.

---

## 🤝 Contribuir

Este es un proyecto personal, pero PRs son bienvenidos para:
- Correcciones de bugs
- Mejoras de UX/UI
- Nuevas plataformas
- Documentación

1. Fork → rama `feature/x` o `fix/x`
2. `flutter analyze` y `flutter test` pasan
3. Commit convencional (`feat:`, `fix:`, `docs:`, `refactor:`)
4. Pull Request

---

## 📄 Licencia

MIT License — úsalo, modifícalo, compártelo.

---

## 💙 Hecho para

Mi amiga, que merece una app bonita para organizar su vida sin que sus datos salgan de su teléfono.

> *"Un vessel (barco/recipiente) que guarda lo importante y te lleva a donde querés ir."*

---

## 🔗 Enlaces

- **Issues:** [GitHub Issues](https://github.com/<tu-usuario>/vessel-app/issues)
- **Flutter:** [flutter.dev](https://flutter.dev)
- **Drift:** [drift.simonbinder.eu](https://drift.simonbinder.eu)
- **shadcn/flutter:** [github.com/shadcn-ui/shadcn-flutter](https://github.com/shadcn-ui/shadcn-flutter)