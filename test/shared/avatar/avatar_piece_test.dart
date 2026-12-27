import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/avatar/avatar_catalog.dart';
import 'package:vessel_app/shared/avatar/avatar_maps.dart';
import 'package:vessel_app/shared/avatar/avatar_piece.dart';
import 'package:vessel_app/shared/avatar/avatar_types.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

void main() {
  group('validación de grilla 32×48', () {
    test('acepta una grilla 32×48 con hex válido', () {
      final rows = avatarMaps['body_fem']!;
      expect(() => validateAvatarRows(rows), returnsNormally);
      expect(() => avatarCatalogById['body_fem']!.validate(), returnsNormally);
    });

    test('lanza si la altura no es 48 filas', () {
      final rows = avatarMaps['body_fem']!.sublist(0, 47);
      expect(() => validateAvatarRows(rows), throwsStateError);
    });

    test('lanza si una fila no mide 32', () {
      final rows = List<String>.from(avatarMaps['body_fem']!);
      rows[0] = rows[0].substring(0, 31);
      expect(() => validateAvatarRows(rows), throwsStateError);
    });

    test('lanza con un char inválido o mayúscula', () {
      final rows = List<String>.from(avatarMaps['body_fem']!);
      rows[2] = 'g${rows[2].substring(1)}';
      expect(() => validateAvatarRows(rows), throwsStateError);

      final upper = List<String>.from(avatarMaps['body_fem']!);
      upper[2] = 'A${upper[2].substring(1)}';
      expect(() => validateAvatarRows(upper), throwsStateError);
    });
  });

  group('paleta indexada del avatar', () {
    test('tiene 16 colores y mapea los tokens Faro', () {
      expect(avatarPalette, hasLength(16));
      expect(avatarPalette[0], const Color(0x00000000));
      expect(avatarPalette[1], FaroColors.ink);
      expect(avatarPalette[2], FaroColors.peach);
      expect(avatarPalette[3], FaroColors.apricotDeep);
      expect(avatarPalette[4], FaroColors.avatarSkinTan);
      expect(avatarPalette[5], FaroColors.avatarSlate);
      expect(avatarPalette[6], FaroColors.faceInk);
      expect(avatarPalette[7], FaroColors.paper);
      expect(avatarPalette[8], FaroColors.spark);
      expect(avatarPalette[9], FaroColors.pink);
      expect(avatarPalette[10], FaroColors.orange);
      expect(avatarPalette[11], FaroColors.lavenderDeep);
      expect(avatarPalette[12], FaroColors.purpleInk);
      expect(avatarPalette[13], FaroColors.mintDeep);
      expect(avatarPalette[14], FaroColors.avatarNavy);
      expect(avatarPalette[15], FaroColors.avatarRust);
    });
  });

  group('rowsArmsUp', () {
    test('hoodie y remera tienen variante _arms_up', () {
      for (final id in <String>['top_hoodie_negro', 'top_remera_blanca']) {
        final piece = avatarCatalogById[id]!;
        expect(piece.hasArmsUpVariant, isTrue);
        expect(piece.rowsArmsUp, isNot(equals(piece.rows)));
        expect(piece.rowsArmsUp, equals(avatarMaps['${piece.mapId}_arms_up']));
      }
    });

    test('un top recolorido hereda el recolor en su variante arms_up', () {
      final piece = avatarCatalogById['top_chaqueta_puerto']!;
      expect(piece.recolorFrom, 1);
      expect(piece.recolorTo, 14);
      final expected = avatarMaps['top_hoodie_negro_arms_up']!
          .map((row) => row.replaceAll('1', 'e'))
          .toList(growable: false);
      expect(piece.rowsArmsUp, equals(expected));
      expect(piece.rowsArmsUp.any((row) => row.contains('1')), isFalse);

      final monster = avatarCatalogById['top_polera_monster_high']!;
      expect(monster.rowsArmsUp, isNot(equals(monster.rows)));
      expect(monster.rowsArmsUp.any((row) => row.contains('7')), isFalse);
      expect(monster.rowsArmsUp.any((row) => row.contains('9')), isTrue);
    });

    test('sin variante _arms_up devuelve rows', () {
      final hair = avatarCatalogById['hair_largo_castano']!;
      expect(hair.hasArmsUpVariant, isFalse);
      expect(hair.rowsArmsUp, equals(hair.rows));
    });
  });
}
