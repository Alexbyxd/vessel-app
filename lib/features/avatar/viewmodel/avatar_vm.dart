import 'dart:convert';

import 'package:drift/drift.dart' show InsertMode, Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/shared/avatar/avatar_catalog.dart';
import 'package:vessel_app/shared/avatar/avatar_composer.dart';
import 'package:vessel_app/shared/avatar/avatar_providers.dart';
import 'package:vessel_app/shared/avatar/avatar_types.dart';

class AvatarState {
  const AvatarState({
    this.isLoading = false,
    this.balance = 0,
    this.ownedIds = const <String>{},
    this.outfit = const AvatarOutfit(),
    this.entries = const <CreditEntry>[],
    this.activeSlot = AvatarSlot.top,
    this.errorMessage,
    this.successMessage,
  });

  final bool isLoading;
  final int balance;
  final Set<String> ownedIds;
  final AvatarOutfit outfit;
  final List<CreditEntry> entries;
  final AvatarSlot activeSlot;
  final String? errorMessage;
  final String? successMessage;

  AvatarState copyWith({
    bool? isLoading,
    int? balance,
    Set<String>? ownedIds,
    AvatarOutfit? outfit,
    List<CreditEntry>? entries,
    AvatarSlot? activeSlot,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return AvatarState(
      isLoading: isLoading ?? this.isLoading,
      balance: balance ?? this.balance,
      ownedIds: ownedIds ?? this.ownedIds,
      outfit: outfit ?? this.outfit,
      entries: entries ?? this.entries,
      activeSlot: activeSlot ?? this.activeSlot,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess
          ? null
          : (successMessage ?? this.successMessage),
    );
  }
}

AvatarOutfit outfitWithSlot(
  AvatarOutfit outfit,
  AvatarSlot slot,
  String itemId,
) {
  return switch (slot) {
    AvatarSlot.body => AvatarOutfit(
      bodyId: itemId,
      hairId: outfit.hairId,
      topId: outfit.topId,
      bottomId: outfit.bottomId,
      shoesId: outfit.shoesId,
      eyewearId: outfit.eyewearId,
      hatId: outfit.hatId,
      accessoryId: outfit.accessoryId,
    ),
    AvatarSlot.hair => AvatarOutfit(
      bodyId: outfit.bodyId,
      hairId: itemId,
      topId: outfit.topId,
      bottomId: outfit.bottomId,
      shoesId: outfit.shoesId,
      eyewearId: outfit.eyewearId,
      hatId: outfit.hatId,
      accessoryId: outfit.accessoryId,
    ),
    AvatarSlot.top => AvatarOutfit(
      bodyId: outfit.bodyId,
      hairId: outfit.hairId,
      topId: itemId,
      bottomId: outfit.bottomId,
      shoesId: outfit.shoesId,
      eyewearId: outfit.eyewearId,
      hatId: outfit.hatId,
      accessoryId: outfit.accessoryId,
    ),
    AvatarSlot.bottom => AvatarOutfit(
      bodyId: outfit.bodyId,
      hairId: outfit.hairId,
      topId: outfit.topId,
      bottomId: itemId,
      shoesId: outfit.shoesId,
      eyewearId: outfit.eyewearId,
      hatId: outfit.hatId,
      accessoryId: outfit.accessoryId,
    ),
    AvatarSlot.shoes => AvatarOutfit(
      bodyId: outfit.bodyId,
      hairId: outfit.hairId,
      topId: outfit.topId,
      bottomId: outfit.bottomId,
      shoesId: itemId,
      eyewearId: outfit.eyewearId,
      hatId: outfit.hatId,
      accessoryId: outfit.accessoryId,
    ),
    AvatarSlot.eyewear => AvatarOutfit(
      bodyId: outfit.bodyId,
      hairId: outfit.hairId,
      topId: outfit.topId,
      bottomId: outfit.bottomId,
      shoesId: outfit.shoesId,
      eyewearId: itemId,
      hatId: outfit.hatId,
      accessoryId: outfit.accessoryId,
    ),
    AvatarSlot.hat => AvatarOutfit(
      bodyId: outfit.bodyId,
      hairId: outfit.hairId,
      topId: outfit.topId,
      bottomId: outfit.bottomId,
      shoesId: outfit.shoesId,
      eyewearId: outfit.eyewearId,
      hatId: itemId,
      accessoryId: outfit.accessoryId,
    ),
    AvatarSlot.accessory => AvatarOutfit(
      bodyId: outfit.bodyId,
      hairId: outfit.hairId,
      topId: outfit.topId,
      bottomId: outfit.bottomId,
      shoesId: outfit.shoesId,
      eyewearId: outfit.eyewearId,
      hatId: outfit.hatId,
      accessoryId: itemId,
    ),
  };
}

String? outfitItemForSlot(AvatarOutfit outfit, AvatarSlot slot) {
  return switch (slot) {
    AvatarSlot.body => outfit.bodyId,
    AvatarSlot.hair => outfit.hairId,
    AvatarSlot.top => outfit.topId,
    AvatarSlot.bottom => outfit.bottomId,
    AvatarSlot.shoes => outfit.shoesId,
    AvatarSlot.eyewear => outfit.eyewearId,
    AvatarSlot.hat => outfit.hatId,
    AvatarSlot.accessory => outfit.accessoryId,
  };
}

class AvatarVm extends Notifier<AvatarState> {
  @override
  AvatarState build() {
    return const AvatarState(isLoading: true);
  }

  AvatarOutfit _decodeOutfit(String? raw) {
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
  }

  Future<void> load() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      final db = ref.read(dbProvider);
      final balance = await db.creditEntryDao.balance();
      final owned = await db.ownedAvatarDao.ownedIds();
      final profile = await db.userProfileDao.getUserProfile();
      final entries = await db.creditEntryDao.allEntries();
      final outfit = _decodeOutfit(profile?.avatarJson);
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        balance: balance,
        ownedIds: owned.toSet(),
        outfit: outfit,
        entries: entries,
        clearError: true,
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'No se pudo cargar el vestidor: $e',
      );
    }
  }

  void selectSlot(AvatarSlot slot) {
    if (!ref.mounted) return;
    state = state.copyWith(activeSlot: slot);
  }

  Future<bool> setBody(String bodyId) async {
    final piece = avatarCatalogById[bodyId];
    if (piece == null || piece.slot != AvatarSlot.body) {
      state = state.copyWith(errorMessage: 'Ese cuerpo no existe.');
      return false;
    }
    return _persistOutfit(outfitWithSlot(state.outfit, AvatarSlot.body, bodyId));
  }

  Future<bool> equip(AvatarSlot slot, String itemId) async {
    final piece = avatarCatalogById[itemId];
    if (piece == null || piece.slot != slot) {
      state = state.copyWith(errorMessage: 'Esa pieza no existe.');
      return false;
    }
    if (!state.ownedIds.contains(itemId)) {
      state = state.copyWith(errorMessage: 'Todavía no tenés esa pieza.');
      return false;
    }
    return _persistOutfit(outfitWithSlot(state.outfit, slot, itemId));
  }

  Future<void> _persistOutfitRow(AppDatabase db, AvatarOutfit outfit) async {
    final encoded = jsonEncode(outfit.toJson());
    final current = await db.userProfileDao.getUserProfile();
    final companion = current == null
        ? UserProfilesCompanion.insert(
            id: const Value(1),
            fullName: 'Capitán',
            age: 0,
            birthday: DateTime(2000, 1, 1),
            avatarJson: Value(encoded),
          )
        : UserProfilesCompanion(
            id: const Value(1),
            fullName: Value(current.fullName),
            age: Value(current.age),
            birthday: Value(current.birthday),
            avatarJson: Value(encoded),
          );
    await db.userProfileDao.upsertUserProfile(companion);
  }

  Future<bool> _persistOutfit(AvatarOutfit outfit) async {
    try {
      final db = ref.read(dbProvider);
      await _persistOutfitRow(db, outfit);
      ref.invalidate(avatarOutfitProvider);
      if (!ref.mounted) return true;
      state = state.copyWith(
        outfit: outfit,
        clearError: true,
      );
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        errorMessage: 'No se pudo guardar el outfit: $e',
        clearSuccess: true,
      );
      return false;
    }
  }

  Future<bool> unlock(String itemId) async {
    final piece = avatarCatalogById[itemId];
    if (piece == null) {
      state = state.copyWith(errorMessage: 'Esa pieza no existe.');
      return false;
    }
    try {
      final db = ref.read(dbProvider);
      if (state.ownedIds.contains(itemId) ||
          await db.ownedAvatarDao.isOwned(itemId)) {
        return false;
      }
      final balance = state.balance;
      if (balance < piece.price) {
        final missing = piece.price - balance;
        if (!ref.mounted) return false;
        state = state.copyWith(
          errorMessage: 'Te faltan $missing créditos',
          clearSuccess: true,
        );
        return false;
      }

      final now = DateTime.now();
      final newOutfit = outfitWithSlot(state.outfit, piece.slot, itemId);
      await db.transaction(() async {
        await db.into(db.ownedAvatarItems).insert(
          OwnedAvatarItemsCompanion.insert(
            itemId: itemId,
            unlockedAt: now,
          ),
          mode: InsertMode.insertOrIgnore,
        );
        if (piece.price > 0) {
          await db.creditEntryDao.insertEntry(
            CreditEntriesCompanion.insert(
              amount: -piece.price,
              reason: 'Desbloqueo: ${piece.name}',
              sourceKey: 'unlock:$itemId',
              createdAt: now,
            ),
          );
        }
        await _persistOutfitRow(db, newOutfit);
      });

      ref.invalidate(avatarOutfitProvider);

      final newBalance = await db.creditEntryDao.balance();
      final entries = await db.creditEntryDao.allEntries();
      final owned = await db.ownedAvatarDao.ownedIds();
      if (!ref.mounted) return true;
      state = state.copyWith(
        balance: newBalance,
        ownedIds: owned.toSet(),
        outfit: newOutfit,
        entries: entries,
        successMessage: 'Desbloqueaste ${piece.name}',
        clearError: true,
      );
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        errorMessage: 'No se pudo desbloquear ${piece.name}: $e',
        clearSuccess: true,
      );
      return false;
    }
  }
}

final avatarVmProvider = NotifierProvider<AvatarVm, AvatarState>(AvatarVm.new);
