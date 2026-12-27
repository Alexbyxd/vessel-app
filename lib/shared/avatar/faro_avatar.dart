import 'package:flutter/material.dart';

import 'avatar_composer.dart';
import 'avatar_types.dart';

final Map<String, List<int>> _flattenCache = <String, List<int>>{};

List<int> _flattenPixels(AvatarOutfit outfit, AvatarFace face, bool armsUp) {
  final key = '${outfit.toJson()}|${face.name}|$armsUp';
  final cached = _flattenCache[key];
  if (cached != null) return cached;

  final grid = List<int>.filled(
    avatarGridWidth * avatarGridHeight,
    0,
    growable: false,
  );
  for (final piece in composeLayers(outfit, face: face, armsUp: armsUp)) {
    final rows = piece.rows;
    for (var y = 0; y < avatarGridHeight; y++) {
      final row = rows[y];
      for (var x = 0; x < avatarGridWidth; x++) {
        final index = int.parse(row[x], radix: 16);
        if (index != 0) grid[y * avatarGridWidth + x] = index;
      }
    }
  }
  _flattenCache[key] = grid;
  return grid;
}

class FaroAvatar extends StatelessWidget {
  const FaroAvatar({
    super.key,
    required this.outfit,
    required this.size,
    this.face = AvatarFace.neutral,
    this.armsUp = false,
    this.semanticLabel,
  });

  final AvatarOutfit outfit;
  final double size;
  final AvatarFace face;
  final bool armsUp;
  final String? semanticLabel;

  double get height => size * avatarGridHeight / avatarGridWidth;

  String get _defaultSemanticLabel =>
      outfit.bodyId == 'body_masc' ? 'Avatar de Capitán' : 'Avatar de Capitana';

  @override
  Widget build(BuildContext context) {
    final label = semanticLabel ?? _defaultSemanticLabel;
    return Semantics(
      label: label,
      image: true,
      container: true,
      child: SizedBox(
        width: size,
        height: height,
        child: CustomPaint(
          painter: _FaroAvatarPainter(
            outfit: outfit,
            face: face,
            armsUp: armsUp,
          ),
        ),
      ),
    );
  }
}

class _FaroAvatarPainter extends CustomPainter {
  const _FaroAvatarPainter({
    required this.outfit,
    required this.face,
    required this.armsUp,
  });

  final AvatarOutfit outfit;
  final AvatarFace face;
  final bool armsUp;

  @override
  void paint(Canvas canvas, Size size) {
    final pixels = _flattenPixels(outfit, face, armsUp);
    final pixelWidth = size.width / avatarGridWidth;
    final pixelHeight = size.height / avatarGridHeight;
    final paint = Paint()
      ..isAntiAlias = false
      ..style = PaintingStyle.fill;

    for (var y = 0; y < avatarGridHeight; y++) {
      for (var x = 0; x < avatarGridWidth; x++) {
        final index = pixels[y * avatarGridWidth + x];
        if (index == 0) continue;
        paint.color = avatarPalette[index];
        canvas.drawRect(
          Rect.fromLTWH(
            x * pixelWidth,
            y * pixelHeight,
            pixelWidth,
            pixelHeight,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FaroAvatarPainter oldDelegate) {
    return oldDelegate.outfit != outfit ||
        oldDelegate.face != face ||
        oldDelegate.armsUp != armsUp;
  }
}
