import 'avatar_catalog.dart';
import 'avatar_piece.dart';
import 'avatar_types.dart';

class AvatarOutfit {
  const AvatarOutfit({
    this.bodyId = 'body_fem',
    this.hairId,
    this.topId,
    this.bottomId,
    this.shoesId,
    this.eyewearId,
    this.hatId,
    this.accessoryId,
  });

  final String bodyId;
  final String? hairId;
  final String? topId;
  final String? bottomId;
  final String? shoesId;
  final String? eyewearId;
  final String? hatId;
  final String? accessoryId;

  Map<String, String> toJson() => <String, String>{
    'body': bodyId,
    if (hairId != null) 'hair': hairId!,
    if (topId != null) 'top': topId!,
    if (bottomId != null) 'bottom': bottomId!,
    if (shoesId != null) 'shoes': shoesId!,
    if (eyewearId != null) 'eyewear': eyewearId!,
    if (hatId != null) 'hat': hatId!,
    if (accessoryId != null) 'accessory': accessoryId!,
  };

  factory AvatarOutfit.fromJson(
    Map<String, dynamic> json, {
    String fallbackBody = 'body_fem',
  }) {
    final bodyRaw = json['body'];
    final bodyId = _resolveBody(bodyRaw is String ? bodyRaw : null, fallbackBody);
    final defaults = defaultOutfit(bodyId);

    String? resolveSlot(
      String key,
      AvatarSlot slot,
      String? current,
    ) {
      final raw = json[key];
      if (raw is! String) return current;
      final piece = avatarCatalogById[raw];
      if (piece == null || piece.slot != slot) return current;
      return raw;
    }

    return AvatarOutfit(
      bodyId: defaults.bodyId,
      hairId: resolveSlot('hair', AvatarSlot.hair, defaults.hairId),
      topId: resolveSlot('top', AvatarSlot.top, defaults.topId),
      bottomId: resolveSlot('bottom', AvatarSlot.bottom, defaults.bottomId),
      shoesId: resolveSlot('shoes', AvatarSlot.shoes, defaults.shoesId),
      eyewearId: resolveSlot('eyewear', AvatarSlot.eyewear, defaults.eyewearId),
      hatId: resolveSlot('hat', AvatarSlot.hat, defaults.hatId),
      accessoryId: resolveSlot(
        'accessory',
        AvatarSlot.accessory,
        defaults.accessoryId,
      ),
    );
  }

  static String _resolveBody(String? raw, String fallbackBody) {
    if (raw != null) {
      final piece = avatarCatalogById[raw];
      if (piece != null && piece.slot == AvatarSlot.body) return raw;
    }
    final fallback = avatarCatalogById[fallbackBody];
    if (fallback != null && fallback.slot == AvatarSlot.body) {
      return fallbackBody;
    }
    return 'body_fem';
  }

  @override
  bool operator ==(Object other) {
    return other is AvatarOutfit &&
        other.bodyId == bodyId &&
        other.hairId == hairId &&
        other.topId == topId &&
        other.bottomId == bottomId &&
        other.shoesId == shoesId &&
        other.eyewearId == eyewearId &&
        other.hatId == hatId &&
        other.accessoryId == accessoryId;
  }

  @override
  int get hashCode => Object.hash(
    bodyId,
    hairId,
    topId,
    bottomId,
    shoesId,
    eyewearId,
    hatId,
    accessoryId,
  );
}

const AvatarPiece _faceBlink = AvatarPiece(
  id: 'eyes_blink',
  slot: AvatarSlot.body,
  name: 'Parpadeo',
  rarity: AvatarRarity.comun,
  price: 0,
  mapId: 'eyes_blink',
);

const AvatarPiece _faceHappy = AvatarPiece(
  id: 'eyes_happy',
  slot: AvatarSlot.body,
  name: 'Feliz',
  rarity: AvatarRarity.comun,
  price: 0,
  mapId: 'eyes_happy',
);

const AvatarPiece _faceSad = AvatarPiece(
  id: 'face_sad',
  slot: AvatarSlot.body,
  name: 'Triste',
  rarity: AvatarRarity.comun,
  price: 0,
  mapId: 'face_sad',
);

const AvatarPiece _armsUpOverlay = AvatarPiece(
  id: 'arms_up',
  slot: AvatarSlot.top,
  name: 'Manos arriba',
  rarity: AvatarRarity.comun,
  price: 0,
  mapId: 'arms_up',
);

AvatarPiece? _lookup(String? id, AvatarSlot slot) {
  if (id == null) return null;
  final piece = avatarCatalogById[id];
  if (piece == null || piece.slot != slot) return null;
  return piece;
}

/// Piezas en orden de pintado: body → cara → bottom → top → shoes → hair →
/// eyewear → hat → accessory → arms_up.
List<AvatarPiece> composeLayers(
  AvatarOutfit outfit, {
  AvatarFace face = AvatarFace.neutral,
  bool armsUp = false,
}) {
  final layers = <AvatarPiece>[];

  final body =
      _lookup(outfit.bodyId, AvatarSlot.body) ??
      _lookup('body_fem', AvatarSlot.body);
  if (body != null) layers.add(body);

  switch (face) {
    case AvatarFace.neutral:
      break;
    case AvatarFace.blink:
      layers.add(_faceBlink);
      break;
    case AvatarFace.happy:
      layers.add(_faceHappy);
      break;
    case AvatarFace.sad:
      layers.add(_faceSad);
      break;
  }

  final bottom = _lookup(outfit.bottomId, AvatarSlot.bottom);
  if (bottom != null) layers.add(bottom);

  final top = _lookup(outfit.topId, AvatarSlot.top);
  if (top != null) layers.add(armsUp ? top.armsUpVariant() : top);

  final shoes = _lookup(outfit.shoesId, AvatarSlot.shoes);
  if (shoes != null) layers.add(shoes);

  final hair = _lookup(outfit.hairId, AvatarSlot.hair);
  if (hair != null) layers.add(hair);

  final eyewear = _lookup(outfit.eyewearId, AvatarSlot.eyewear);
  if (eyewear != null) layers.add(eyewear);

  final hat = _lookup(outfit.hatId, AvatarSlot.hat);
  if (hat != null) layers.add(hat);

  final accessory = _lookup(outfit.accessoryId, AvatarSlot.accessory);
  if (accessory != null) layers.add(accessory);

  if (armsUp) layers.add(_armsUpOverlay);

  return layers;
}
