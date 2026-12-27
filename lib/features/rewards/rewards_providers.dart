import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/features/rewards/models/reward_event.dart';
import 'package:vessel_app/features/rewards/rewards_service.dart';

final rewardsServiceProvider = Provider<RewardsService>((ref) {
  final db = ref.watch(dbProvider);
  return RewardsService(db);
});

final rewardFeedProvider = StateProvider<RewardEvent?>((ref) => null);
