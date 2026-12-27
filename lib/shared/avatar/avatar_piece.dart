import 'avatar_maps.dart';
import 'avatar_types.dart';

const String _hexDigits = '0123456789abcdef';

/// Valida una grilla de filas hex (48 filas de 32 caracteres, dígitos 0–f).
void validateAvatarRows(Iterable<String> rows, {String? context}) {
  final list = rows is List<String> ? rows : rows.toList(growable: false);
  final label = context == null ? 'AvatarPiece' : 'AvatarPiece($context)';
  if (list.length != avatarGridHeight) {
    throw StateError(
      '$label: expected $avatarGridHeight rows, got ${list.length}',
    );
  }
  for (var y = 0; y < list.length; y++) {
    final row = list[y];
    if (row.length != avatarGridWidth) {
      throw StateError(
        '$label: row $y has length ${row.length}, expected $avatarGridWidth',
      );
    }
    for (var x = 0; x < row.length; x++) {
      final char = row[x];
      if (!_hexDigits.contains(char)) {
        throw StateError(
          '$label: invalid pixel char "$char" at row $y col $x',
        );
      }
    }
  }
}

class AvatarPiece {
  const AvatarPiece({
    required this.id,
    required this.slot,
    required this.name,
    required this.rarity,
    required this.price,
    required this.mapId,
    this.recolorFrom,
    this.recolorTo,
  });

  final String id;
  final AvatarSlot slot;
  final String name;
  final AvatarRarity rarity;
  final int price;
  final String mapId;
  final int? recolorFrom;
  final int? recolorTo;

  bool get hasArmsUpVariant => avatarMaps.containsKey('${mapId}_arms_up');

  /// Filas del mapa base con el recolor aplicado.
  List<String> get rows => _recolored(_baseRows(mapId));

  /// Filas de la variante `_arms_up` si existe, con el mismo recolor.
  List<String> get rowsArmsUp {
    final variant = avatarMaps['${mapId}_arms_up'];
    if (variant == null) return rows;
    return _recolored(variant);
  }

  /// Copia de la pieza apuntando al mapa `_arms_up` cuando existe.
  AvatarPiece armsUpVariant() {
    if (!hasArmsUpVariant || mapId.endsWith('_arms_up')) return this;
    return AvatarPiece(
      id: id,
      slot: slot,
      name: name,
      rarity: rarity,
      price: price,
      mapId: '${mapId}_arms_up',
      recolorFrom: recolorFrom,
      recolorTo: recolorTo,
    );
  }

  void validate() {
    validateAvatarRows(rows, context: id);
    if (hasArmsUpVariant) {
      validateAvatarRows(rowsArmsUp, context: '${id}_arms_up');
    }
  }

  List<String> _baseRows(String map) {
    final base = avatarMaps[map];
    if (base == null) {
      throw StateError('AvatarPiece($id): unknown map "$map"');
    }
    return base;
  }

  List<String> _recolored(List<String> base) {
    final from = recolorFrom;
    final to = recolorTo;
    if (from == null || to == null || from == to) return base;
    final fromChar = from.toRadixString(16);
    final toChar = to.toRadixString(16);
    return base
        .map((row) => row.replaceAll(fromChar, toChar))
        .toList(growable: false);
  }
}
