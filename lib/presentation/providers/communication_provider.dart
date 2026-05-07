import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../data/models/communication_icon.dart';
import '../../core/services/groq_service.dart';
import '../../core/services/n8n_service.dart';
import '../../core/services/tts_service.dart';
import '../../core/services/behavior_logger.dart';
import '../../core/utils/app_logger.dart';
import '../../core/config/app_config.dart';
import 'child_profile_provider.dart';

// Debug status for UI feedback
final aacDebugStatusProvider = StateProvider<String>((ref) => '');

// Selected icons state
final selectedIconsProvider =
    StateNotifierProvider<SelectedIconsNotifier, List<CommunicationIcon>>(
  (ref) => SelectedIconsNotifier(),
);

class SelectedIconsNotifier extends StateNotifier<List<CommunicationIcon>> {
  static const _tag = 'CommunicationProvider';
  SelectedIconsNotifier() : super([]);

  void addIcon(CommunicationIcon icon) {
    if (state.length >= AppConfig.maxAacSelection) {
      AppLogger.warning(_tag, 'addIcon: max selection (${AppConfig.maxAacSelection}) reached, ignoring ${icon.label}');
      return;
    }
    state = [...state, icon];
    AppLogger.info(_tag, 'addIcon: "${icon.label}" (id=${icon.id}) | total selected: ${state.length}');
    BehaviorLoggerService.instance.logAacTap(icon.id, icon.label);

    // Speak the icon label immediately on tap
    TtsService.instance.speak(icon.label);
  }

  void removeIcon(CommunicationIcon icon) {
    AppLogger.info(_tag, 'removeIcon: "${icon.label}"');
    final updated = List<CommunicationIcon>.from(state);
    updated.remove(icon);
    state = updated;
  }

  void clear() {
    AppLogger.info(_tag, 'clear: removing ${state.length} selected icon(s)');
    state = [];
  }

  String get sentenceText => state.map((i) => i.label).join(' ');
}


// Active category filter
final aacCategoryProvider = StateProvider<String>((ref) => 'needs');

// Expanded sentence from Groq
final expandedSentenceProvider =
    AsyncNotifierProvider<ExpandedSentenceNotifier, String?>(
  ExpandedSentenceNotifier.new,
);

class ExpandedSentenceNotifier extends AsyncNotifier<String?> {
  static const _tag = 'CommunicationProvider';

  @override
  Future<String?> build() async => null;

  Future<void> expand({bool forceOnline = false}) async {
    final icons = ref.read(selectedIconsProvider);
    if (icons.isEmpty) {
      AppLogger.warning(_tag, 'expand() called with no icons selected');
      return;
    }

    print('[CommunicationProvider] ════════════════════════════════════');
    print('[CommunicationProvider] expand() START | icons: ${icons.map((i) => i.label).join(", ")} | forceOnline=$forceOnline');
    ref.read(aacDebugStatusProvider.notifier).state = 'Expanding sentence...';

    final profile = ref.read(childProfileProvider).valueOrNull;
    final connectivity = await Connectivity().checkConnectivity();
    AppLogger.info(_tag, 'expand() | icons: ${icons.map((i) => i.label).join(", ")} | connectivity: $connectivity');

    bool isOffline = connectivity.contains(ConnectivityResult.none) && connectivity.length == 1;
    print('[CommunicationProvider] Connectivity: $connectivity | isOffline=$isOffline');
    ref.read(aacDebugStatusProvider.notifier).state = isOffline ? 'Connectivity: OFFLINE' : 'Connectivity: ONLINE';

    if (isOffline && !forceOnline) {
      print('[CommunicationProvider] OFFLINE mode — using fallback');
      AppLogger.warning(_tag, 'Offline — using expandedText fallbacks');
      ref.read(aacDebugStatusProvider.notifier).state = 'OFFLINE — using local expansion';
      final sentence = icons.map((i) => i.expandedText ?? i.label).join('. ');
      state = AsyncData(sentence);
      AppLogger.info(_tag, 'Offline sentence: "$sentence"');
      await TtsService.instance.speak(sentence);
      print('[CommunicationProvider] expand() END (offline)');
      return;
    }

    print('[CommunicationProvider] Online mode — calling n8n then Groq...');
    ref.read(aacDebugStatusProvider.notifier).state = 'Calling n8n workflow...';

    state = const AsyncLoading();
    final iconLabels = icons.map((i) => i.label).toList();
    final childName = profile?.name ?? 'the child';
    final ageYears = profile?.ageYears ?? 7;

    try {
      String? expanded;

      // 1️⃣ Try n8n first
      try {
        print('[CommunicationProvider] Calling n8n expandAacViaN8n...');
        final n8nResult = await N8nService.instance.expandAacViaN8n({
          'selected_icons': iconLabels,
          'child_name': childName,
          'age_years': ageYears,
        });
        print('[CommunicationProvider] n8n returned: $n8nResult');
        if (n8nResult != null && n8nResult.isNotEmpty) {
          AppLogger.success(_tag, 'n8n AAC expand: "$n8nResult"');
          print('[CommunicationProvider] n8n SUCCESS!');
          ref.read(aacDebugStatusProvider.notifier).state = 'n8n SUCCESS!';
          expanded = n8nResult;
        } else {
          print('[CommunicationProvider] n8n returned empty, trying Groq...');
          ref.read(aacDebugStatusProvider.notifier).state = 'n8n empty, trying Groq...';
        }
      } catch (e) {
        print('[CommunicationProvider] n8n FAILED: $e');
        AppLogger.warning(_tag, 'n8n AAC expand failed, falling back to Groq: $e');
        ref.read(aacDebugStatusProvider.notifier).state = 'n8n failed: $e — trying Groq...';
      }

      // 2️⃣ Fall back to direct Groq
      if (expanded == null) {
        print('[CommunicationProvider] Calling Groq expandAacSentence...');
        ref.read(aacDebugStatusProvider.notifier).state = 'Calling Groq API...';
        AppLogger.info(_tag, 'Calling Groq expandAacSentence → ${iconLabels.join(", ")} for $childName');
        expanded = await GroqService.instance.expandAacSentence(
          selectedIcons: iconLabels,
          childName: childName,
          ageYears: ageYears,
        );
        print('[CommunicationProvider] Groq returned: $expanded');
        ref.read(aacDebugStatusProvider.notifier).state = 'Groq SUCCESS!';
      }

      AppLogger.success(_tag, 'Expanded sentence: "$expanded"');
      print('[CommunicationProvider] FINAL SUCCESS: "$expanded"');
      ref.read(aacDebugStatusProvider.notifier).state = 'SUCCESS: $expanded';
      state = AsyncData(expanded);
      await TtsService.instance.speak(expanded);
    } catch (e, st) {
      print('[CommunicationProvider] FATAL ERROR: $e');
      AppLogger.error(_tag, 'expand() failed — using fallback', e, st);
      ref.read(aacDebugStatusProvider.notifier).state = 'ERROR: $e — using fallback';
      final fallback = icons.map((i) => i.expandedText ?? i.label).join('. ');
      state = AsyncData(fallback);
      await TtsService.instance.speak(fallback);
    }
    print('[CommunicationProvider] expand() END');
    print('[CommunicationProvider] ════════════════════════════════════');
  }

  Future<void> speak() async {
    final icons = ref.read(selectedIconsProvider);
    if (icons.isEmpty) {
      AppLogger.warning(_tag, 'speak() called with no icons');
      return;
    }
    final text = state.valueOrNull ?? icons.map((i) => i.label).join(' ');
    AppLogger.info(_tag, 'speak(): "$text"');
    await TtsService.instance.speak(text);
  }

  void reset() {
    AppLogger.info(_tag, 'reset() — clearing expanded sentence');
    state = const AsyncData(null);
  }
}
