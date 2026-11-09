import 'package:flutter/material.dart' as material;
import 'package:shadcn_flutter/shadcn_flutter.dart';

class AppTheme {
  static const primaryColor = material.Color(0xFF7E2742);
  static const tertiaryColor = material.Color(0xFF095050);

  static ColorScheme get shadcnLight {
    return ColorSchemes.lightZinc.copyWith(
      primary: () => primaryColor,
      primaryForeground: () => material.Colors.white,
      accent: () => tertiaryColor,
      accentForeground: () => material.Colors.white,
      ring: () => primaryColor,
    );
  }

  static ColorScheme get shadcnDark {
    return ColorSchemes.darkZinc.copyWith(
      primary: () => primaryColor,
      primaryForeground: () => material.Colors.white,
      accent: () => tertiaryColor,
      accentForeground: () => material.Colors.white,
      ring: () => primaryColor,
    );
  }
}
