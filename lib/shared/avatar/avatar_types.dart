import 'package:flutter/material.dart';

import '../ui/faro_tokens.dart';

/// Slots del avatar en orden de capas, de atrás hacia adelante.
enum AvatarSlot { body, bottom, top, shoes, hair, eyewear, hat, accessory }

enum AvatarFace { neutral, blink, happy, sad }

enum AvatarRarity { comun, raro, epico, exclusivo }

const int avatarGridWidth = 32;
const int avatarGridHeight = 48;

/// Paleta indexada de 16 colores: índice 0 transparente y 1–15 del sistema Faro.
const List<Color> avatarPalette = <Color>[
  Color(0x00000000),
  FaroColors.ink,
  FaroColors.peach,
  FaroColors.apricotDeep,
  FaroColors.avatarSkinTan,
  FaroColors.avatarSlate,
  FaroColors.faceInk,
  FaroColors.paper,
  FaroColors.spark,
  FaroColors.pink,
  FaroColors.orange,
  FaroColors.lavenderDeep,
  FaroColors.purpleInk,
  FaroColors.mintDeep,
  FaroColors.avatarNavy,
  FaroColors.avatarRust,
];
