#!/usr/bin/env bash
# run_waydroid.sh — construye, instala y lanza Sam (Vessel) en Waydroid.
#
# Uso:
#   ./run_waydroid.sh              build debug x64 + instalar + lanzar
#   ./run_waydroid.sh release      build release x64 + instalar + lanzar (menos RAM)
#   ./run_waydroid.sh hot          flutter run -d <device> (hot reload / hot restart)
#   ./run_waydroid.sh reinstall    no compila: reinstala y lanza el último APK
#   ./run_waydroid.sh stop         fuerza el cierre de la app en Waydroid
#   ./run_waydroid.sh shot         captura la pantalla a /tmp/waydroid-sam.png
#
# Requisitos: Waydroid instalado, `flutter` en PATH, adb en el SDK de Android
# (se busca en PATH, ~/Android/Sdk/platform-tools y ~/.local/share/android-platform-tools).
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$PROJECT_DIR"
PKG="com.example.app"
ACTIVITY="$PKG/.MainActivity"
APK_DEBUG="$APP_DIR/build/app/outputs/flutter-apk/app-debug.apk"
APK_RELEASE="$APP_DIR/build/app/outputs/flutter-apk/app-release.apk"
SHOT="/tmp/waydroid-sam.png"
MODE="${1:-debug}"

log()  { printf '\033[1;35m▸\033[0m %s\n' "$*"; }
fail() { printf '\033[1;31m✗\033[0m %s\n' "$*" >&2; exit 1; }

# ---------- adb ----------
if ! command -v adb >/dev/null 2>&1; then
  for d in "$HOME/Android/Sdk/platform-tools" "$HOME/.local/share/android-platform-tools/platform-tools"; do
    if [ -x "$d/adb" ]; then export PATH="$d:$PATH"; break; fi
  done
fi
command -v adb >/dev/null 2>&1 || fail "adb no encontrado (instalá android-tools o el SDK de Android)"

# ---------- JDK para Gradle ----------
# Si el JDK 21 del sistema está roto/vacío, usar el JBR 21 que descargó Gradle.
if [ -z "${JAVA_HOME:-}" ] && [ ! -x /usr/lib/jvm/java-21-openjdk/bin/java ]; then
  for j in "$HOME/.gradle/jdks"/jetbrains_s_r_o_-21* ; do
    if [ -x "$j/bin/java" ]; then export JAVA_HOME="$j"; break; fi
  done
fi

# ---------- Waydroid ----------
if ! waydroid status 2>/dev/null | grep -q "Session:[[:space:]]*RUNNING"; then
  log "Waydroid no está corriendo; iniciando sesión…"
  waydroid session start >/dev/null 2>&1 &
  sleep 4
fi
IP="$(waydroid status 2>/dev/null | sed -n 's/^IP address:[[:space:]]*//p' | head -1)"
[ -n "$IP" ] || IP="192.168.240.112"
DEV="$IP:5555"

log "Conectando adb a $DEV"
adb connect "$DEV" >/dev/null 2>&1 || true
adb -s "$DEV" wait-for-device || fail "no se pudo conectar a Waydroid en $DEV (¿sesión iniciada?)"
log "Device: $(adb -s "$DEV" shell getprop ro.product.model 2>/dev/null | tr -d '\r') · Android $(adb -s "$DEV" shell getprop ro.build.version.release 2>/dev/null | tr -d '\r') · $(adb -s "$DEV" shell getprop ro.product.cpu.abi 2>/dev/null | tr -d '\r')"

launch() {
  log "Lanzando $ACTIVITY"
  adb -s "$DEV" shell am force-stop "$PKG" >/dev/null 2>&1 || true
  adb -s "$DEV" shell am start -W -n "$ACTIVITY" 2>&1 | sed -n 's/^/    /p' | tail -4
  sleep 6
  local pid
  pid="$(adb -s "$DEV" shell pidof "$PKG" 2>/dev/null | tr -d '\r' || true)"
  if [ -n "$pid" ]; then log "Viva: pid $pid"; else log "¡NO está corriendo!"; fi
  adb -s "$DEV" shell dumpsys meminfo "$PKG" 2>/dev/null | grep -E "TOTAL PSS|TOTAL RSS" | sed 's/^/    /' || true
}

shot() {
  adb -s "$DEV" exec-out screencap -p > "$SHOT" && log "Captura: $SHOT ($(du -h "$SHOT" | cut -f1))"
}

install_apk() {
  local apk="$1"
  [ -f "$apk" ] || fail "no existe el APK $apk (¿compilaste con ese modo?)"
  log "Instalando $(basename "$apk") ($(du -h "$apk" | cut -f1))"
  adb -s "$DEV" install -r "$apk" 2>&1 | tail -1 | sed 's/^/    /'
}

case "$MODE" in
  debug|release)
    [ "$MODE" = "release" ] && APK="$APK_RELEASE" || APK="$APK_DEBUG"
    log "Compilando APK $MODE x64 (Gradle sin daemon persistente)…"
    cd "$APP_DIR"
    if [ "$MODE" = "release" ]; then
      flutter build apk --release --target-platform android-x64
    else
      flutter build apk --debug --target-platform android-x64
    fi
    # Red de seguridad: si quedó un daemon de Gradle vivo, matarlo.
    pkill -f "[o]rg.gradle.launcher.daemon.bootstrap.GradleDaemon" 2>/dev/null || true
    install_apk "$APK"
    launch
    ;;
  hot)
    cd "$APP_DIR"
    log "flutter run -d $DEV (hot reload: r · hot restart: R · salir: q)"
    exec flutter run -d "$DEV"
    ;;
  reinstall)
    APK="$APK_RELEASE"; [ -f "$APK" ] || APK="$APK_DEBUG"
    install_apk "$APK"; launch ;;
  stop)
    adb -s "$DEV" shell am force-stop "$PKG" && log "App detenida" ;;
  shot)
    shot ;;
  *)
    fail "modo desconocido: $MODE  (usá: debug | release | hot | reinstall | stop | shot)" ;;
esac
