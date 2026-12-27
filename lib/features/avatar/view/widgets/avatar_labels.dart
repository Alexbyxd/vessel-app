import 'package:vessel_app/shared/avatar/avatar_types.dart';

String avatarSlotLabel(AvatarSlot slot) {
  return switch (slot) {
    AvatarSlot.body => 'Cuerpo',
    AvatarSlot.hair => 'Pelo',
    AvatarSlot.top => 'Ropa',
    AvatarSlot.bottom => 'Pantalón',
    AvatarSlot.shoes => 'Zapatos',
    AvatarSlot.eyewear => 'Lentes',
    AvatarSlot.hat => 'Sombrero',
    AvatarSlot.accessory => 'Accesorio',
  };
}

String avatarRarityLabel(AvatarRarity rarity) {
  return switch (rarity) {
    AvatarRarity.comun => 'Común',
    AvatarRarity.raro => 'Raro',
    AvatarRarity.epico => 'Épico',
    AvatarRarity.exclusivo => 'Exclusivo',
  };
}

const List<String> _months = <String>[
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

String formatAvatarDate(DateTime date) {
  final local = date.toLocal();
  return '${local.day} ${_months[local.month - 1]}';
}
