import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/avatar/avatar_catalog.dart';
import 'package:vessel_app/shared/avatar/avatar_maps.dart';
import 'package:vessel_app/shared/avatar/avatar_types.dart';

void main() {
  group('catálogo de avatar', () {
    test('tiene 47 entradas: 2 cuerpos y 45 prendas', () {
      expect(avatarCatalog, hasLength(47));
      expect(
        avatarCatalog.where((p) => p.slot == AvatarSlot.body),
        hasLength(2),
      );
      expect(
        avatarCatalog.where((p) => p.slot != AvatarSlot.body),
        hasLength(45),
      );
    });

    test('ids únicos y mapa por id completo', () {
      final ids = avatarCatalog.map((p) => p.id).toList();
      expect(ids.toSet(), hasLength(47));
      expect(avatarCatalogById.keys.toSet(), ids.toSet());
      for (final piece in avatarCatalog) {
        expect(avatarCatalogById[piece.id], same(piece));
      }
    });

    test('todos los mapId existen en AV32', () {
      expect(avatarMaps, hasLength(20));
      for (final piece in avatarCatalog) {
        expect(
          avatarMaps.containsKey(piece.mapId),
          isTrue,
          reason: '${piece.id} usa mapId inexistente ${piece.mapId}',
        );
        expect(piece.recolorFrom, anyOf(isNull, inInclusiveRange(1, 15)));
        expect(piece.recolorTo, anyOf(isNull, inInclusiveRange(1, 15)));
        if (piece.recolorFrom != null) {
          expect(piece.recolorTo, isNotNull);
          expect(piece.recolorFrom, isNot(piece.recolorTo));
        }
      }
    });

    test('los 20 mapas miden 48 filas × 32 chars hex', () {
      for (final entry in avatarMaps.entries) {
        expect(entry.value, hasLength(avatarGridHeight), reason: entry.key);
        for (final row in entry.value) {
          expect(row.length, avatarGridWidth, reason: entry.key);
          expect(RegExp(r'^[0-9a-f]{32}$').hasMatch(row), isTrue);
        }
      }
    });

    test('precios dentro del rango de cada rareza (S10)', () {
      int minFor(AvatarRarity rarity) => switch (rarity) {
        AvatarRarity.comun => 0,
        AvatarRarity.raro => 20,
        AvatarRarity.epico => 60,
        AvatarRarity.exclusivo => 120,
      };
      int maxFor(AvatarRarity rarity) => switch (rarity) {
        AvatarRarity.comun => 10,
        AvatarRarity.raro => 35,
        AvatarRarity.epico => 80,
        AvatarRarity.exclusivo => 200,
      };
      for (final piece in avatarCatalog) {
        expect(
          piece.price,
          inInclusiveRange(minFor(piece.rarity), maxFor(piece.rarity)),
          reason: '${piece.id} (${piece.rarity.name}) cuesta ${piece.price}',
        );
      }
    });

    test('exclusivas con guiño de marca (S6)', () {
      final expected = <String, int>{
        'top_polera_monster_high': 180,
        'hat_gorra_pirata': 150,
        'shoes_botas_sirena': 140,
        'acc_bufanda_faro': 120,
      };
      for (final entry in expected.entries) {
        final piece = avatarCatalogById[entry.key]!;
        expect(piece.rarity, AvatarRarity.exclusivo);
        expect(piece.price, entry.value);
      }
      expect(avatarCatalogById['top_polera_monster_high']!.name, 'Polera Monster High');
    });

    test('cada pieza valida 32×48 con su recolor aplicado', () {
      for (final piece in avatarCatalog) {
        expect(piece.rows, hasLength(48), reason: piece.id);
        expect(piece.rowsArmsUp, hasLength(48), reason: piece.id);
        expect(() => piece.validate(), returnsNormally, reason: piece.id);
        for (final row in piece.rows) {
          expect(row.length, 32, reason: piece.id);
          expect(RegExp(r'^[0-9a-f]{32}$').hasMatch(row), isTrue);
        }
      }
    });

    test('outfit por defecto para Capitana y Capitán', () {
      final fem = defaultOutfit('body_fem');
      expect(fem.bodyId, 'body_fem');
      expect(fem.hairId, 'hair_largo_castano');
      expect(fem.topId, 'top_hoodie_negro');
      expect(fem.bottomId, 'bottom_jeans_gris');
      expect(fem.shoesId, 'shoes_zapatillas');
      expect(fem.eyewearId, 'eyewear_lentes');
      expect(fem.hatId, isNull);
      expect(fem.accessoryId, isNull);

      final masc = defaultOutfit('body_masc');
      expect(masc.bodyId, 'body_masc');
      expect(masc.hairId, 'hair_corto_oscuro');
      expect(masc.topId, 'top_hoodie_negro');
      expect(masc.bottomId, 'bottom_jeans_gris');
      expect(masc.shoesId, 'shoes_zapatillas');
      expect(masc.eyewearId, 'eyewear_lentes');
    });

    test('nombres canónicos de cuerpos', () {
      expect(avatarCatalogById['body_fem']!.name, 'Capitana');
      expect(avatarCatalogById['body_masc']!.name, 'Capitán');
    });
  });
}
