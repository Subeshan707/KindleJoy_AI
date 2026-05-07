import 'package:hive_flutter/hive_flutter.dart';
import '../../data/models/child_profile.dart';
import '../../data/models/behavior_log.dart';
import '../../data/models/routine_item.dart';
import '../utils/app_logger.dart';

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  static const _tag = 'StorageService';
  static const String _profilesBox = 'childProfiles';
  static const String _logsBox = 'behaviorLogs';
  static const String _routinesBox = 'routines';
  static const String _cachedModulesBox = 'cachedModules';
  static const String _settingsBox = 'settings';

  Future<void> init() async {
    AppLogger.info(_tag, 'Initializing Hive…');
    await Hive.initFlutter();
    await Hive.openBox(_profilesBox);
    await Hive.openBox(_logsBox);
    await Hive.openBox(_routinesBox);
    await Hive.openBox(_cachedModulesBox);
    await Hive.openBox(_settingsBox);
    AppLogger.success(_tag, 'All Hive boxes opened successfully');
  }

  // ── Child Profiles ────────────────────────────────────────────────────────
  Future<void> saveProfile(ChildProfile profile) async {
    AppLogger.info(_tag, 'saveProfile: id=${profile.id} name=${profile.name}');
    final box = Hive.box(_profilesBox);
    await box.put(profile.id, profile.toJson());
    AppLogger.success(_tag, 'Profile saved: ${profile.id}');
  }

  ChildProfile? getProfile(String id) {
    AppLogger.info(_tag, 'getProfile: id=$id');
    final box = Hive.box(_profilesBox);
    final data = box.get(id);
    if (data != null) {
      AppLogger.success(_tag, 'Profile found: $id');
      return ChildProfile.fromJson(Map<String, dynamic>.from(data as Map));
    }
    AppLogger.warning(_tag, 'Profile NOT found: $id');
    return null;
  }

  List<ChildProfile> getAllProfiles() {
    final box = Hive.box(_profilesBox);
    final profiles = box.values
        .map((e) => ChildProfile.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    AppLogger.info(_tag, 'getAllProfiles → ${profiles.length} profile(s)');
    return profiles;
  }

  Future<void> deleteProfile(String id) async {
    AppLogger.info(_tag, 'deleteProfile: id=$id');
    await Hive.box(_profilesBox).delete(id);
    AppLogger.success(_tag, 'Profile deleted: $id');
  }

  // ── Behavior Logs ─────────────────────────────────────────────────────────
  Future<void> saveBehaviorLog(BehaviorLog log) async {
    final box = Hive.box(_logsBox);
    await box.add(log.toJson());
    // Note: no AppLogger here — this is called from BehaviorLogger which already logs
  }

  List<BehaviorLog> getRecentLogs({int limit = 50}) {
    final box = Hive.box(_logsBox);
    final all = box.values
        .map((e) => BehaviorLog.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    all.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    final result = all.take(limit).toList();
    AppLogger.info(_tag, 'getRecentLogs → returning ${result.length} of ${all.length} log(s)');
    return result;
  }

  List<BehaviorLog> getLogsForProfile(String profileId, {int days = 7}) {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    final result = getRecentLogs(limit: 200)
        .where((l) => l.profileId == profileId && l.timestamp.isAfter(cutoff))
        .toList();
    AppLogger.info(_tag, 'getLogsForProfile: profile=$profileId last ${days}d → ${result.length} log(s)');
    return result;
  }

  // ── Routines ──────────────────────────────────────────────────────────────
  Future<void> saveRoutines(String profileId, List<RoutineItem> routines) async {
    AppLogger.info(_tag, 'saveRoutines: profile=$profileId items=${routines.length}');
    final box = Hive.box(_routinesBox);
    await box.put(profileId, routines.map((r) => r.toJson()).toList());
    AppLogger.success(_tag, 'Routines saved for profile: $profileId');
  }

  List<RoutineItem> getRoutines(String profileId) {
    final box = Hive.box(_routinesBox);
    final data = box.get(profileId);
    if (data == null) {
      AppLogger.info(_tag, 'getRoutines: no saved routines for $profileId → returning defaults');
      return RoutineItem.defaults();
    }
    final items = (data as List)
        .map((e) => RoutineItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    AppLogger.info(_tag, 'getRoutines: profile=$profileId → ${items.length} routine item(s)');
    return items;
  }

  // ── Cached Modules (offline) ──────────────────────────────────────────────
  Future<void> cacheModule(String profileId, Map<String, dynamic> module) async {
    AppLogger.info(_tag, 'cacheModule: profile=$profileId');
    await Hive.box(_cachedModulesBox).put(profileId, module);
    AppLogger.success(_tag, 'Module cached for profile: $profileId');
  }

  Map<String, dynamic>? getCachedModule(String profileId) {
    final data = Hive.box(_cachedModulesBox).get(profileId);
    if (data == null) {
      AppLogger.info(_tag, 'getCachedModule: no cache found for $profileId');
      return null;
    }
    AppLogger.info(_tag, 'getCachedModule: cache HIT for $profileId');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<void> clearCachedModule(String profileId) async {
    AppLogger.info(_tag, 'clearCachedModule: profile=$profileId');
    await Hive.box(_cachedModulesBox).delete(profileId);
    AppLogger.success(_tag, 'Cache cleared for profile: $profileId');
  }

  // ── Settings ──────────────────────────────────────────────────────────────
  Future<void> saveSetting(String key, dynamic value) async {
    AppLogger.info(_tag, 'saveSetting: $key = $value');
    await Hive.box(_settingsBox).put(key, value);
  }

  T? getSetting<T>(String key, {T? defaultValue}) {
    final val = (Hive.box(_settingsBox).get(key) as T?) ?? defaultValue;
    AppLogger.info(_tag, 'getSetting: $key = $val');
    return val;
  }

  String? getActiveProfileId() => getSetting<String>('activeProfileId');
  Future<void> setActiveProfileId(String id) => saveSetting('activeProfileId', id);
}
