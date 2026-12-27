import 'package:flutter/material.dart';

/// Faro Pastel — tokens de la nueva dirección (paleta ref5, M3 Expressive + Liquid Glass).
/// Fuente de verdad: `app/DESIGN.md`. No agregar hex fuera de esta lista.
class FaroColors {
  const FaroColors._();

  // Lienzo y superficies
  static const surface = Color(0xFFFCFEE8);
  static const paper = Color(0xFFFFFFFF);
  static const surfaceContainer = Color(0xFFF2F0E0);
  static const surfaceContainerHigh = Color(0xFFF4F0DC);
  static const surfaceContainerHighest = Color(0xFFE7E5CB);
  static const hairline = Color(0xFFE7E5CB);

  // Tinta
  static const ink = Color(0xFF2B2C31);
  static const muted = Color(0xFF8A8A7F);
  static const onInkSoft = Color(0x9E2B2C31); // rgba(43,44,49,.62)

  // Morado / hero
  static const purple = Color(0xFF7A83C3);
  static const purpleDeep = Color(0xFF6E78BC);
  static const purpleDeepest = Color(0xFF666FB0);
  static const purpleSoft = Color(0xFF8D95D6);
  static const purpleInk = Color(0xFF4B3F86);
  static const purpleTint = Color(0xFFDDE0FF);
  static const onPurple = Color(0xFFFFFFFF);

  // Lavanda
  static const lavender = Color(0xFFD9D7FB);
  static const lavenderDeep = Color(0xFF807FD5);
  static const lavenderStream = Color(0xFFC9C6F6);
  static const lavenderStreamDeep = Color(0xFFBBB8F4);

  // Durazno / naranja
  static const peach = Color(0xFFF7D7B0);
  static const orange = Color(0xFFF8A65F);
  static const orangeDeep = Color(0xFFEE8D3F);
  static const orangeHot = Color(0xFFF6933F);

  // Rosa
  static const pink = Color(0xFFEC6A85);
  static const pinkSoft = Color(0xFFF9D6E0);
  static const pinkInk = Color(0xFFB8465F);
  static const rose = Color(0xFFE8617F);

  // Verde / menta
  static const green = Color(0xFF388074);
  static const mint = Color(0xFFCDE9DF);
  static const mintDeep = Color(0xFF2F8F73);
  static const mintInk = Color(0xFF1F6B50);

  // Cálidos auxiliares
  static const butter = Color(0xFFFDE3B8);
  static const butterSoft = Color(0xFFFCE1A6);
  static const apricot = Color(0xFFF7C9A6);
  static const apricotDeep = Color(0xFFF3C9A9);
  static const spark = Color(0xFFFFD58A);
  static const faceInk = Color(0xFF7A5A2E);
  static const paperWarm = Color(0xFFF2F1DA);
  static const paperPill = Color(0xFFF4F0DC);

  // Avatar pixel-art
  static const avatarSkinTan = Color(0xFFDFA878);
  static const avatarSlate = Color(0xFF4A4A52);
  static const avatarNavy = Color(0xFF3A4A7A);
  static const avatarRust = Color(0xFFB8563F);

  /// Todos los colores declarados en `app/DESIGN.md` (para el test de contrato).
  static const all = <String, Color>{
    'surface': surface,
    'surface-container-lowest': paper,
    'surface-container': surfaceContainer,
    'surface-container-high': surfaceContainerHigh,
    'surface-container-highest': surfaceContainerHighest,
    'on-surface': ink,
    'on-surface-variant': muted,
    'outline-variant': hairline,
    'purple': purple,
    'purple-soft': purpleSoft,
    'purple-deep': purpleDeep,
    'purple-deepest': purpleDeepest,
    'on-purple': onPurple,
    'purple-ink': purpleInk,
    'purple-tint': purpleTint,
    'lavender': lavender,
    'lavender-deep': lavenderDeep,
    'lavender-stream': lavenderStream,
    'lavender-stream-deep': lavenderStreamDeep,
    'peach': peach,
    'orange': orange,
    'orange-deep': orangeDeep,
    'orange-hot': orangeHot,
    'pink': pink,
    'pink-soft': pinkSoft,
    'pink-ink': pinkInk,
    'rose': rose,
    'green': green,
    'mint': mint,
    'mint-deep': mintDeep,
    'mint-ink': mintInk,
    'butter': butter,
    'butter-soft': butterSoft,
    'apricot': apricot,
    'apricot-deep': apricotDeep,
    'spark': spark,
    'face-ink': faceInk,
    'paper-warm': paperWarm,
    'paper-pill': paperPill,
    'avatar-skin-tan': avatarSkinTan,
    'avatar-slate': avatarSlate,
    'avatar-navy': avatarNavy,
    'avatar-rust': avatarRust,
  };
}

class FaroText {
  const FaroText._();

  static const _family = 'Plus Jakarta Sans';

  static const displayScore = TextStyle(
    fontFamily: _family, fontSize: 78, height: 0.9, fontWeight: FontWeight.w900, letterSpacing: -4.29, // -0.055em
  );
  static const headlineXl = TextStyle(
    fontFamily: _family, fontSize: 30, height: 1.0, fontWeight: FontWeight.w900, letterSpacing: -1.05, // -0.035em
  );
  static const headlineCard = TextStyle(
    fontFamily: _family, fontSize: 26, height: 28 / 26, fontWeight: FontWeight.w900, letterSpacing: -0.78, // -0.03em
  );
  static const titleTile = TextStyle(
    fontFamily: _family, fontSize: 23, height: 24 / 23, fontWeight: FontWeight.w900, letterSpacing: -0.92, // -0.04em
  );
  static const titleSection = TextStyle(
    fontFamily: _family, fontSize: 15, height: 20 / 15, fontWeight: FontWeight.w800, letterSpacing: -0.225,
  );
  static const titleHero = TextStyle(
    fontFamily: _family, fontSize: 13.5, height: 17 / 13.5, fontWeight: FontWeight.w800,
  );
  static const bodyMd = TextStyle(
    fontFamily: _family, fontSize: 11.5, height: 16 / 11.5, fontWeight: FontWeight.w700,
  );
  static const bodySm = TextStyle(
    fontFamily: _family, fontSize: 11, height: 15 / 11, fontWeight: FontWeight.w600,
  );
  static const microLabel = TextStyle(
    fontFamily: _family, fontSize: 10, height: 13 / 10, fontWeight: FontWeight.w800, letterSpacing: 1.8,
  );
  static const labelXs = TextStyle(
    fontFamily: _family, fontSize: 9.5, height: 12 / 9.5, fontWeight: FontWeight.w800,
  );
  static const titleScreen = TextStyle(
    fontFamily: _family, fontSize: 20, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: -0.5,
  );
}

class FaroRadii {
  const FaroRadii._();

  static const double sm = 12;
  static const double md = 16;
  static const double squircle = 20;
  static const double lg = 22;
  static const double xl = 28;
  static const double card = 30;
  static const double hero = 38;
  static const double full = 999;
}

class FaroSpacing {
  const FaroSpacing._();

  static const double base = 8;
  static const double page = 16;
  static const double stack = 10;
  static const double cardGap = 12;
  static const double section = 14;
}

class FaroGlass {
  const FaroGlass._();

  static const double blur = 26;
  static const double blurSmall = 14;
  static const double blurMedium = 22;
  static const double saturation = 1.7;

  static const dockTint = Color(0xDB2B2C31); // rgba(43,44,49,.86)
  static const lightTint = Color(0x8CFFFFFF); // rgba(255,255,255,.55)
  static const lavenderTint = Color(0xC7807FD5); // rgba(128,127,213,.78)
  static const heroChipTint = Color(0x29FFFFFF); // rgba(255,255,255,.16)
  static const borderDark = Color(0x29FFFFFF); // rgba(255,255,255,.16)
  static const borderLight = Color(0x142B2C31); // rgba(43,44,49,.08)
  static const specularDark = Color(0x4DFFFFFF); // rgba(255,255,255,.30)
  static const specularLight = Color(0xF2FFFFFF); // rgba(255,255,255,.95)
}

class FaroMotion {
  const FaroMotion._();

  static const press = Duration(milliseconds: 140);
  static const state = Duration(milliseconds: 180);
  static const page = Duration(milliseconds: 420);
  static const container = Duration(milliseconds: 480);
  static const stagger = Duration(milliseconds: 60);
  static const bars = Duration(milliseconds: 700);
  static const ring = Duration(milliseconds: 700);
  static const bounce = Duration(milliseconds: 420);
  static const sheet = Duration(milliseconds: 420);
  static const sheetClose = Duration(milliseconds: 260);
  static const spring = Duration(milliseconds: 520);

  /// Emphasized estándar de M3.
  static const Curve ease = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve barsCurve = Cubic(0.2, 0.9, 0.3, 1.15);
  static const Curve sheetCurve = Cubic(0.05, 0.7, 0.1, 1);
  static const Curve springCurve = Cubic(0.3, 1.28, 0.52, 1);
}

class FaroShadows {
  const FaroShadows._();

  static const List<BoxShadow> hero = [
    BoxShadow(color: Color(0xE6666FB0), blurRadius: 34, spreadRadius: -22, offset: Offset(0, 22), // rgba(102,111,176,.9)
    ),
  ];
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x8C2B2C31), blurRadius: 30, spreadRadius: -24, offset: Offset(0, 16), // rgba(43,44,49,.55)
    ),
  ];
  static const List<BoxShadow> dock = [
    BoxShadow(color: Color(0xBF2B2C31), blurRadius: 28, spreadRadius: -18, offset: Offset(0, 18), // rgba(43,44,49,.75)
    ),
  ];
}
