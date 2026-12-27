import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/shared/avatar/avatar_catalog.dart';
import 'package:vessel_app/shared/avatar/avatar_composer.dart';
import 'package:vessel_app/shared/avatar/avatar_types.dart';

void main() {
  group('AvatarOutfit', () {
    test('toJson incluye solo slots con valor', () {
      final outfit = AvatarOutfit(
        bodyId: 'body_fem',
        hairId: 'hair_largo_castano',
        topId: 'top_hoodie_negro',
        bottomId: 'bottom_jeans_gris',
        shoesId: 'shoes_zapatillas',
        eyewearId: 'eyewear_lentes',
        hatId: 'hat_gorro_lana',
      );
      expect(outfit.toJson(), <String, String>{
        'body': 'body_fem',
        'hair': 'hair_largo_castano',
        'top': 'top_hoodie_negro',
        'bottom': 'bottom_jeans_gris',
        'shoes': 'shoes_zapatillas',
        'eyewear': 'eyewear_lentes',
        'hat': 'hat_gorro_lana',
      });
      expect(outfit.toJson().containsKey('accessory'), isFalse);
    });

    test('round-trip toJson → fromJson conserva el outfit', () {
      final outfit = AvatarOutfit(
        bodyId: 'body_masc',
        hairId: 'hair_rizado_rojo',
        topId: 'top_polera_monster_high',
        bottomId: 'bottom_pollera_faro',
        shoesId: 'shoes_botas_sirena',
        eyewearId: 'eyewear_parche',
        hatId: 'hat_gorra_pirata',
        accessoryId: 'acc_bufanda_faro',
      );
      final restored = AvatarOutfit.fromJson(outfit.toJson());
      expect(restored, outfit);
    });

    test('fromJson ignora ids desconocidos y cae al outfit por defecto', () {
      final restored = AvatarOutfit.fromJson(<String, dynamic>{
        'body': 'body_masc',
        'hair': 'no_existe',
        'top': 'eyewear_lentes', // id válido pero de otro slot
        'bottom': null,
        'shoes': 42,
        'hat': 'hat_gorro_lana',
      });
      final defaults = defaultOutfit('body_masc');
      expect(restored.bodyId, 'body_masc');
      expect(restored.hairId, defaults.hairId);
      expect(restored.topId, defaults.topId);
      expect(restored.bottomId, defaults.bottomId);
      expect(restored.shoesId, defaults.shoesId);
      expect(restored.eyewearId, defaults.eyewearId);
      expect(restored.hatId, 'hat_gorro_lana');
      expect(restored.accessoryId, isNull);
    });

    test('fromJson cae al body fallback y por defecto si el body es inválido', () {
      expect(
        AvatarOutfit.fromJson(<String, dynamic>{}, fallbackBody: 'body_masc'),
        defaultOutfit('body_masc'),
      );
      expect(
        AvatarOutfit.fromJson(<String, dynamic>{'body': 'nope'}),
        defaultOutfit('body_fem'),
      );
      expect(
        AvatarOutfit.fromJson(
          <String, dynamic>{'body': 'nope'},
          fallbackBody: 'body_masc',
        ),
        defaultOutfit('body_masc'),
      );
    });
  });

  group('composeLayers', () {
    test('orden de pintado base: body, bottom, top, shoes, hair, eyewear, hat, accessory', () {
      final outfit = AvatarOutfit(
        bodyId: 'body_fem',
        hairId: 'hair_largo_castano',
        topId: 'top_hoodie_negro',
        bottomId: 'bottom_jeans_gris',
        shoesId: 'shoes_zapatillas',
        eyewearId: 'eyewear_lentes',
        hatId: 'hat_gorro_lana',
        accessoryId: 'acc_collar_ancla',
      );
      final mapIds = composeLayers(outfit).map((p) => p.mapId).toList();
      expect(mapIds, <String>[
        'body_fem',
        'bottom_jeans_gris',
        'top_hoodie_negro',
        'shoes_zapatillas',
        'hair_largo_castano',
        'eyewear_lentes',
        'hat_gorro',
        'acc_collar',
      ]);
    });

    test('overlay de cara va justo después de body y antes de bottom', () {
      final outfit = defaultOutfit('body_fem');
      for (final entry in <AvatarFace, String>{
        AvatarFace.blink: 'eyes_blink',
        AvatarFace.happy: 'eyes_happy',
        AvatarFace.sad: 'face_sad',
      }.entries) {
        final layers = composeLayers(outfit, face: entry.key);
        expect(layers[0].mapId, 'body_fem');
        expect(layers[1].mapId, entry.value);
        expect(layers[2].mapId, 'bottom_jeans_gris');
      }
      final neutral = composeLayers(outfit);
      expect(neutral.any((p) => p.mapId.startsWith('eyes_')), isFalse);
      expect(neutral.any((p) => p.mapId == 'face_sad'), isFalse);
    });

    test('armsUp usa la variante del top y agrega overlay arms_up al final', () {
      final outfit = defaultOutfit('body_fem');
      final layers = composeLayers(outfit, armsUp: true);
      expect(
        layers.map((p) => p.mapId),
        contains('top_hoodie_negro_arms_up'),
      );
      expect(layers.last.mapId, 'arms_up');
      expect(layers.where((p) => p.mapId == 'arms_up'), hasLength(1));

      final remera = AvatarOutfit(
        bodyId: 'body_fem',
        topId: 'top_polera_monster_high',
      );
      final remeraLayers = composeLayers(remera, armsUp: true);
      final top = remeraLayers.firstWhere((p) => p.slot == AvatarSlot.top);
      expect(top.mapId, 'top_remera_blanca_arms_up');
      expect(top.recolorFrom, 7);
      expect(top.recolorTo, 9);
    });

    test('ids desconocidos se omiten salvo body que cae al default', () {
      final layers = composeLayers(
        const AvatarOutfit(
          bodyId: 'nope',
          hairId: 'nope',
          topId: 'nope',
          bottomId: 'nope',
          shoesId: 'nope',
          eyewearId: 'nope',
          hatId: 'nope',
          accessoryId: 'nope',
        ),
      );
      expect(layers.map((p) => p.mapId), <String>['body_fem']);
    });
  });
}
