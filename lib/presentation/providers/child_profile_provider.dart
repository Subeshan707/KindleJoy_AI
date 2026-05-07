import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/child_profile.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/behavior_logger.dart';

final childProfileProvider =
    AsyncNotifierProvider<ChildProfileNotifier, ChildProfile?>(
  ChildProfileNotifier.new,
);

class ChildProfileNotifier extends AsyncNotifier<ChildProfile?> {
  @override
  Future<ChildProfile?> build() async {
    final id = StorageService.instance.getActiveProfileId();
    if (id == null) return null;
    final profile = StorageService.instance.getProfile(id);
    if (profile != null) {
      BehaviorLoggerService.instance.startSession(profile.id);
    }
    return profile;
  }

  Future<void> createProfile(ChildProfile profile) async {
    state = const AsyncLoading();
    await StorageService.instance.saveProfile(profile);
    await StorageService.instance.setActiveProfileId(profile.id);
    BehaviorLoggerService.instance.startSession(profile.id);
    state = AsyncData(profile);
  }

  Future<void> updateSuccessRate(bool passed) async {
    final current = state.valueOrNull;
    if (current == null) return;

    // Rolling average: weight 80% old, 20% new result
    final newRate = (current.successRate * 0.8) + ((passed ? 1.0 : 0.0) * 0.2);
    final updated = current.copyWith(
      successRate: newRate.clamp(0.0, 1.0),
      totalActivitiesCompleted:
          passed ? current.totalActivitiesCompleted + 1 : current.totalActivitiesCompleted,
    );
    await StorageService.instance.saveProfile(updated);
    state = AsyncData(updated);
  }

  Future<void> incrementEmotionSelections() async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated =
        current.copyWith(totalEmotionSelections: current.totalEmotionSelections + 1);
    await StorageService.instance.saveProfile(updated);
    state = AsyncData(updated);
  }

  Future<void> updateProfile(ChildProfile profile) async {
    await StorageService.instance.saveProfile(profile);
    state = AsyncData(profile);
  }

  List<ChildProfile> getAllProfiles() =>
      StorageService.instance.getAllProfiles();
}
