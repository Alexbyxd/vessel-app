import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/shared/avatar/avatar_catalog.dart';
import 'package:vessel_app/shared/avatar/avatar_composer.dart';

/// Outfit que se pinta en todas las superficies (headers, tarjetas, ajustes).
/// Lee `UserProfiles.avatarJson`; si está vacío, corrupto o tiene ids
/// desconocidos, `AvatarOutfit.fromJson` cae al outfit por defecto.
final avatarOutfitProvider = FutureProvider<AvatarOutfit>((ref) async {
  final db = ref.watch(dbProvider);
  final user = await db.userProfileDao.getUserProfile();
  final raw = user?.avatarJson;
  if (raw == null || raw.trim().isEmpty) {
    return defaultOutfit('body_fem');
  }
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return AvatarOutfit.fromJson(decoded);
    }
  } catch (_) {
    // JSON inválido: cae al outfit por defecto.
  }
  return defaultOutfit('body_fem');
});
