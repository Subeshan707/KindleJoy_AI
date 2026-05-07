import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:autism_ai/data/models/learning_module.dart';
import 'package:autism_ai/data/models/behavioral_adaptation.dart';
import '../../core/services/groq_service.dart';
import '../../core/services/n8n_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/behavior_logger.dart';
import '../../core/services/behavioral_adaptation_service.dart';
import '../../core/utils/app_logger.dart';
import 'child_profile_provider.dart';

/// Debug status for UI to show what happened during learning generation
final learningDebugStatusProvider = StateProvider<String>((ref) => 'Ready');

/// Holds the latest [BehavioralAdaptation] so the UI/caregiver can inspect it.
final behavioralAdaptationProvider =
    StateProvider<BehavioralAdaptation?>((ref) => null);

final learningModuleProvider =
    AsyncNotifierProvider<LearningModuleNotifier, LearningModule?>(
  LearningModuleNotifier.new,
);

class LearningModuleNotifier extends AsyncNotifier<LearningModule?> {
  static const _tag = 'LearningProvider';
  bool _isGenerating = false;

  @override
  Future<LearningModule?> build() async {
    // On app initialization, clear any cached offline modules
    _clearOfflineModulesFromCache();
    return null;
  }

  /// Remove any cached offline fallback modules from all profiles
  void _clearOfflineModulesFromCache() {
    final offlineTitle = LearningModule.offline.activityTitle;
    
    // Clear guest profile
    final guestCache = StorageService.instance.getCachedModule('guest');
    if (guestCache != null && guestCache['activity_title'] == offlineTitle) {
      AppLogger.info(_tag, 'Clearing cached offline module for guest');
      StorageService.instance.clearCachedModule('guest');
    }
    
    // Clear any active profile that has the offline module cached
    final activeProfileId = StorageService.instance.getActiveProfileId();
    if (activeProfileId != null) {
      final profileCache = StorageService.instance.getCachedModule(activeProfileId);
      if (profileCache != null && profileCache['activity_title'] == offlineTitle) {
        AppLogger.info(_tag, 'Clearing cached offline module for profile: $activeProfileId');
        StorageService.instance.clearCachedModule(activeProfileId);
      }
    }
  }

  /// Guest context used when no child profile has been created yet.
  /// This ensures AI is still called instead of showing a hardcoded module.
  Map<String, dynamic> get _guestProfile => {
        'name': 'Friend',
        'age_years': 6,
        'communication_level': 'emerging',
        'learning_speed': 0.5,
        'sensory_sensitivity': 3,
        'current_difficulty': 'easy',
        'success_rate': 0.5,
        'total_activities': 0,
      };

  Future<void> generateModule({bool forceOnline = false}) async {
    // Prevent double concurrent generation
    if (_isGenerating) {
      print('[LearningProvider] Already generating — skipping duplicate call');
      return;
    }
    _isGenerating = true;

    print('\n========== LEARNING MODULE GENERATION START ==========');
    print('[LearningProvider] generateModule() called, forceOnline=$forceOnline');
    AppLogger.info(_tag, 'generateModule() called');
    state = const AsyncLoading();
    
    // Update debug status for UI
    ref.read(learningDebugStatusProvider.notifier).state = 'Starting...';

    final profile = ref.read(childProfileProvider).valueOrNull;
    print('[LearningProvider] Profile loaded: ${profile?.name ?? "null (using guest)"}');
    ref.read(learningDebugStatusProvider.notifier).state = 'Profile: ${profile?.name ?? "Guest"}';

    // Build context — use real profile or guest defaults
    final profileContext = profile?.toGroqContext() ?? _guestProfile;
    final profileId = profile?.id ?? 'guest';
    final profileName = profile?.name ?? 'Guest';
    AppLogger.info(_tag,
        'Profile: $profileName | difficulty: ${profileContext['current_difficulty']} | successRate: ${profileContext['success_rate']}');

    // Check connectivity — default to ONLINE if check fails
    bool isOffline = false;
    try {
      final connectivity = await Connectivity().checkConnectivity();
      print('[LearningProvider] Connectivity result: $connectivity');
      AppLogger.info(_tag, 'Connectivity: $connectivity');
      isOffline = connectivity.contains(ConnectivityResult.none) && connectivity.length == 1;
      print('[LearningProvider] isOffline=$isOffline, forceOnline=$forceOnline');
      ref.read(learningDebugStatusProvider.notifier).state = 
          isOffline ? 'Connectivity: OFFLINE' : 'Connectivity: ONLINE';
    } catch (e) {
      print('[LearningProvider] Connectivity check FAILED: $e');
      AppLogger.warning(_tag, 'Connectivity check failed — assuming online: $e');
      isOffline = false;
      ref.read(learningDebugStatusProvider.notifier).state = 'Connectivity check failed, assuming online';
    }

    // If connectivity reports offline, we normally avoid slow network calls.
    // However connectivity can be wrong on some devices; allow forcing online.
    if (isOffline && !forceOnline) {
      ref.read(learningDebugStatusProvider.notifier).state = 'OFFLINE - using cached/fallback';
      AppLogger.warning(_tag, 'Offline — checking cache for $profileId');
      final cached = StorageService.instance.getCachedModule(profileId);
      // Don't use cache if it's the offline fallback
      final offlineTitle = LearningModule.offline.activityTitle;
      if (cached != null && cached['activity_title'] != offlineTitle) {
        state = AsyncData(LearningModule.fromJson(cached));
        AppLogger.info(_tag, 'Cache hit — loaded cached module: "${cached['activity_title']}"');
      } else {
        state = AsyncData(LearningModule.offline);
        AppLogger.info(_tag, 'No valid cache — using offline fallback');
      }
      _isGenerating = false;
      return;
    }

    try {
      // ────────────────────────────────────────────────────────────────────
      // STEP 0: Behavioral Adaptation — ask AI how to adapt the session
      // ────────────────────────────────────────────────────────────────────
      ref.read(learningDebugStatusProvider.notifier).state = 'Analyzing behavior...';
      print('[LearningProvider] >>> Running behavioral adaptation...');
      
      final adaptation = await BehavioralAdaptationService.instance.adapt(
        childProfile: profileContext,
      );
      
      // Expose to UI
      ref.read(behavioralAdaptationProvider.notifier).state = adaptation;
      
      print('[LearningProvider] Adaptation result: $adaptation');
      AppLogger.info(_tag, 'Behavioral adaptation: $adaptation');
      ref.read(learningDebugStatusProvider.notifier).state = 
          'Adapted: ${adaptation.recommendedDifficulty} / ${adaptation.recommendedActivityType}';

      // ────────────────────────────────────────────────────────────────────
      // STEP 1: Apply adaptation guidance to learning history
      // ────────────────────────────────────────────────────────────────────
      final recentLogs = profile != null
          ? StorageService.instance.getLogsForProfile(profile.id)
          : [];

      // Use adaptation-recommended category instead of purely random
      final adaptedCategory = adaptation.recommendedActivityType;
      
      // Add variety seeds for randomization
      final varietySeeds = [
        'animals', 'colors', 'shapes', 'music', 'movement', 
        'nature', 'counting', 'emotions', 'daily tasks', 'games'
      ];
      final randomTheme = varietySeeds[Random().nextInt(varietySeeds.length)];

      // Get last cached module title to avoid repeats
      final cached = StorageService.instance.getCachedModule(profileId);
      final lastTitle = cached?['activity_title'] as String? ?? '';

      // Override difficulty with adaptation recommendation
      final adaptedDifficulty = adaptation.recommendedDifficulty;

      final learningHistory = {
        'total_activities': profileContext['total_activities'] ?? 0,
        'current_difficulty': adaptedDifficulty,
        'success_rate': profileContext['success_rate'] ?? 0.5,
        'preferred_category': adaptedCategory,
        'avoid_recent': lastTitle,
        'suggested_theme': randomTheme,
        'variety_seed': Random().nextInt(10000),
        // Pass adaptation metadata so AI prompt can use it
        'instruction_style': adaptation.instructionStyle,
        'session_length_minutes': adaptation.sessionLengthMinutes,
        'insert_calming_activity': adaptation.insertCalmingActivity,
      };

      // Override the profile difficulty with the adapted one
      final adaptedProfile = Map<String, dynamic>.from(profileContext);
      adaptedProfile['difficulty_level'] = adaptedDifficulty;
      adaptedProfile['current_difficulty'] = adaptedDifficulty;

      final payload = {
        'child_profile': adaptedProfile,
        'recent_behavior': _buildBehaviorContext(recentLogs.length),
        'learning_history': learningHistory,
        'behavioral_adaptation': adaptation.toJson(),
        'request_id': DateTime.now().millisecondsSinceEpoch.toString(),
      };

      Map<String, dynamic>? json;

      // ────────────────────────────────────────────────────────────────────
      // STEP 2: Generate module — n8n first, then Groq fallback
      // ────────────────────────────────────────────────────────────────────

      // Try n8n first
      try {
        ref.read(learningDebugStatusProvider.notifier).state = 'Calling n8n...';
        print('[LearningProvider] >>> Calling n8n...');
        AppLogger.info(_tag, 'Trying n8n for learning module...');
        final n8nResult =
            await N8nService.instance.triggerAdaptiveLearning(payload);
        print('[LearningProvider] n8n response: $n8nResult');
        if (n8nResult != null && n8nResult['activity_title'] != null) {
          print('[LearningProvider] n8n SUCCESS: ${n8nResult['activity_title']}');
          ref.read(learningDebugStatusProvider.notifier).state = 
              'n8n SUCCESS: ${n8nResult['activity_title']}';
          AppLogger.success(_tag,
              'n8n returned learning module: "${n8nResult['activity_title']}"');
          json = n8nResult;
        } else {
          print('[LearningProvider] n8n returned null or no activity_title');
          ref.read(learningDebugStatusProvider.notifier).state = 
              'n8n returned empty, trying Groq...';
          AppLogger.warning(_tag, 'n8n returned null or missing activity_title: $n8nResult');
        }
      } catch (e) {
        print('[LearningProvider] n8n FAILED: $e');
        ref.read(learningDebugStatusProvider.notifier).state = 
            'n8n FAILED: $e - trying Groq...';
        AppLogger.warning(_tag, 'n8n call failed, will try Groq directly: $e');
      }

      // Fall back to direct Groq
      if (json == null) {
        ref.read(learningDebugStatusProvider.notifier).state = 'Calling Groq AI...';
        print('[LearningProvider] >>> Calling Groq directly...');
        AppLogger.info(_tag, 'Calling Groq directly for learning module...');
        json = await GroqService.instance.generateLearningModule(
          childProfile: adaptedProfile,
          recentBehavior: _buildBehaviorContext(recentLogs.length),
          learningHistory: learningHistory,
        );
        print('[LearningProvider] Groq response: $json');
        ref.read(learningDebugStatusProvider.notifier).state = 
            'Groq SUCCESS: ${json['activity_title']}';
        AppLogger.success(_tag, 'Groq returned: activity="${json['activity_title']}"');
      }

      final module = LearningModule.fromJson(json);
      ref.read(learningDebugStatusProvider.notifier).state = 
          'SUCCESS: ${module.activityTitle}';
      AppLogger.success(_tag,
          'Module ready: "${module.activityTitle}" difficulty=${module.difficultyLevel}');
      // Only cache AI-generated modules, never cache offline fallback
      if (module.activityTitle != LearningModule.offline.activityTitle) {
        await StorageService.instance.cacheModule(profileId, module.toJson());
      }
      state = AsyncData(module);
    } catch (e, st) {
      print('[LearningProvider] EXCEPTION CAUGHT: $e');
      print('[LearningProvider] Stack trace: $st');
      ref.read(learningDebugStatusProvider.notifier).state = 
          'ERROR: $e';
      AppLogger.error(
          _tag, 'generateModule failed — falling back to cache/offline', e, st);
      final cached = StorageService.instance.getCachedModule(profileId);
      // Only use cache if it's not the offline fallback module
      if (cached != null && 
          cached['activity_title'] != LearningModule.offline.activityTitle) {
        print('[LearningProvider] Using cached module: ${cached['activity_title']}');
        ref.read(learningDebugStatusProvider.notifier).state = 
            'FALLBACK: Using cached ${cached['activity_title']}';
        state = AsyncData(LearningModule.fromJson(cached));
      } else {
        print('[LearningProvider] FALLING BACK TO OFFLINE MODULE (circle draw)');
        ref.read(learningDebugStatusProvider.notifier).state = 
            'FALLBACK: Offline mode (circle activity)';
        state = AsyncData(LearningModule.offline);
      }
    }
    _isGenerating = false;
    print('========== LEARNING MODULE GENERATION END ==========\n');
  }

  void markStepCompleted(String activityTitle, int stepNumber) {
    AppLogger.info(
        _tag, 'markStepCompleted: "$activityTitle" step $stepNumber');
    BehaviorLoggerService.instance
        .logActivityStep(activityTitle, stepNumber, true);
  }

  Future<void> markActivityCompleted(bool passed) async {
    final module = state.valueOrNull;
    if (module == null) {
      AppLogger.warning(
          _tag, 'markActivityCompleted called but no module in state');
      return;
    }
    AppLogger.info(_tag,
        'markActivityCompleted: "${module.activityTitle}" passed=$passed');
    BehaviorLoggerService.instance
        .logActivityCompleted(module.activityTitle, passed ? 1.0 : 0.5);
    await ref.read(childProfileProvider.notifier).updateSuccessRate(passed);
  }

  Map<String, dynamic> _buildBehaviorContext(int logCount) => {
        'recent_log_count': logCount,
        'session_active': true,
        'timestamp': DateTime.now().toIso8601String(),
      };
}
