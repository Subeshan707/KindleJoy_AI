import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:camera/camera.dart';
import '../../data/models/emotion_response.dart';
import '../../core/services/groq_service.dart';
import '../../core/services/n8n_service.dart';
import '../../core/services/behavior_logger.dart';
import '../../core/services/emotion_monitor_service.dart';
import '../../core/utils/app_logger.dart';
import 'child_profile_provider.dart';

// Debug status for UI feedback
final emotionDebugStatusProvider = StateProvider<String>((ref) => '');

// Available emotions for self-selection
const List<Map<String, String>> emotionOptions = [
  {'id': 'happy', 'label': 'Happy', 'emoji': '😊'},
  {'id': 'sad', 'label': 'Sad', 'emoji': '😢'},
  {'id': 'angry', 'label': 'Angry', 'emoji': '😠'},
  {'id': 'scared', 'label': 'Scared', 'emoji': '😨'},
  {'id': 'tired', 'label': 'Tired', 'emoji': '😴'},
  {'id': 'overwhelmed', 'label': 'Too Much', 'emoji': '😵'},
];

// Currently selected emotion
final selectedEmotionProvider = StateProvider<String?>((ref) => null);

// Emotion regulation response from Groq
final emotionRegulationProvider =
    AsyncNotifierProvider<EmotionRegulationNotifier, EmotionRegulationResponse?>(
  EmotionRegulationNotifier.new,
);

class EmotionRegulationNotifier
    extends AsyncNotifier<EmotionRegulationResponse?> {
  static const _tag = 'EmotionProvider';

  @override
  Future<EmotionRegulationResponse?> build() async => null;

  Future<void> processEmotion(String emotion, {bool forceOnline = false}) async {
    print('[EmotionProvider] ═══════════════════════════════════════════');
    print('[EmotionProvider] processEmotion START: emotion="$emotion" forceOnline=$forceOnline');
    AppLogger.info(_tag, 'processEmotion: "$emotion"');
    state = const AsyncLoading();
    ref.read(selectedEmotionProvider.notifier).state = emotion;
    ref.read(emotionDebugStatusProvider.notifier).state = 'Processing: $emotion';

    // Sync with the always-on emotion monitor
    EmotionMonitorService.instance.setManualEmotion(emotion);

    final profile = ref.read(childProfileProvider).valueOrNull;
    BehaviorLoggerService.instance.logEmotionSelected(emotion);
    final sensitivity = profile?.sensorySensitivity ?? 3;
    print('[EmotionProvider] Profile: ${profile?.name ?? "none"} | sensitivity: $sensitivity');
    AppLogger.info(_tag, 'Profile: ${profile?.name ?? "none"} | sensitivity: $sensitivity');

    if (profile != null) {
      await ref.read(childProfileProvider.notifier).incrementEmotionSelections();
    }

    // Check connectivity — default to ONLINE if forceOnline or check fails
    bool isOffline = false;
    try {
      final connectivity = await Connectivity().checkConnectivity();
      print('[EmotionProvider] Connectivity result: $connectivity');
      AppLogger.info(_tag, 'Connectivity: $connectivity');
      isOffline = connectivity.contains(ConnectivityResult.none) && connectivity.length == 1;
      ref.read(emotionDebugStatusProvider.notifier).state = 
          isOffline ? 'Connectivity: OFFLINE' : 'Connectivity: ONLINE';
    } catch (e) {
      print('[EmotionProvider] Connectivity check FAILED: $e');
      AppLogger.warning(_tag, 'Connectivity check failed — assuming online: $e');
      isOffline = false;
      ref.read(emotionDebugStatusProvider.notifier).state = 'Connectivity check failed, assuming online';
    }
    print('[EmotionProvider] isOffline=$isOffline, forceOnline=$forceOnline');

    if (isOffline && !forceOnline) {
      print('[EmotionProvider] OFFLINE mode — using offline EmotionRegulationResponse');
      AppLogger.warning(_tag, 'Offline — using offline EmotionRegulationResponse');
      ref.read(emotionDebugStatusProvider.notifier).state = 'OFFLINE — using static response';
      state = AsyncData(EmotionRegulationResponse.offline);
      return;
    }

    ref.read(emotionDebugStatusProvider.notifier).state = 'Online mode — calling n8n...';
    print('[EmotionProvider] Online mode — trying n8n then Groq...');

    try {
      Map<String, dynamic>? json;

      // 1️⃣ Try n8n first
      try {
        print('[EmotionProvider] Calling n8n triggerEmotionSupport...');
        ref.read(emotionDebugStatusProvider.notifier).state = 'Calling n8n workflow...';
        final n8nResult = await N8nService.instance.triggerEmotionSupport({
          'emotion': emotion,
          'recent_behavior': 'Child selected emotion via app',
          'sensory_sensitivity': sensitivity,
        });
        print('[EmotionProvider] n8n returned: $n8nResult');
        if (n8nResult != null && n8nResult['calming_steps'] != null) {
          AppLogger.success(_tag, 'n8n returned emotion support: calmingActivity="${n8nResult['calming_activity']}"');
          print('[EmotionProvider] n8n SUCCESS: calmingActivity="${n8nResult['calming_activity']}"');
          ref.read(emotionDebugStatusProvider.notifier).state = 'n8n SUCCESS!';
          json = n8nResult;
        } else {
          print('[EmotionProvider] n8n returned null or no calming_steps');
          ref.read(emotionDebugStatusProvider.notifier).state = 'n8n returned incomplete data, trying Groq...';
        }
      } catch (e) {
        print('[EmotionProvider] n8n FAILED: $e');
        AppLogger.warning(_tag, 'n8n emotion support failed, falling back to Groq: $e');
        ref.read(emotionDebugStatusProvider.notifier).state = 'n8n failed: $e — trying Groq...';
      }

      // 2️⃣ Fall back to direct Groq
      if (json == null) {
        print('[EmotionProvider] Calling Groq generateEmotionSupport...');
        ref.read(emotionDebugStatusProvider.notifier).state = 'Calling Groq API...';
        AppLogger.info(_tag, 'Calling Groq generateEmotionSupport for emotion="$emotion"');
        json = await GroqService.instance.generateEmotionSupport(
          emotion: emotion,
          recentBehavior: 'Child selected emotion via app',
          sensorySensitivity: sensitivity,
        );
        print('[EmotionProvider] Groq returned: $json');
        ref.read(emotionDebugStatusProvider.notifier).state = 'Groq SUCCESS!';
      }

      AppLogger.success(_tag, 'Emotion support generated: calmingActivity="${json['calming_activity']}"');
      print('[EmotionProvider] FINAL SUCCESS: calmingActivity="${json['calming_activity']}"');
      ref.read(emotionDebugStatusProvider.notifier).state = 'SUCCESS: ${json['calming_activity']}';
      state = AsyncData(EmotionRegulationResponse.fromJson(json));
    } catch (e, st) {
      print('[EmotionProvider] FATAL ERROR: $e');
      print('[EmotionProvider] Stack trace: $st');
      AppLogger.error(_tag, 'processEmotion failed — using offline fallback', e, st);
      ref.read(emotionDebugStatusProvider.notifier).state = 'ERROR: $e — using offline fallback';
      state = AsyncData(EmotionRegulationResponse.offline);
    }
    print('[EmotionProvider] processEmotion END');
    print('[EmotionProvider] ═══════════════════════════════════════════');
  }

  // ── Facial Emotion Recognition via Groq Vision ────────────────────────
  Future<String?> analyzeFromCamera(XFile imageFile) async {
    AppLogger.info(_tag, 'analyzeFromCamera: ${imageFile.path}');
    try {
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);
      final ext = imageFile.path.split('.').last.toLowerCase();
      final mime = ext == 'jpg' || ext == 'jpeg' ? 'image/jpeg' : 'image/png';
      AppLogger.info(_tag, 'Image: ${bytes.length} bytes | mime=$mime | base64Len=${base64Image.length}');

      final result = await GroqService.instance.analyzeEmotionFromImage(
        base64Image: base64Image,
        mimeType: mime,
      );

      final detectedEmotion = result['detected_emotion'] as String?;
      final confidence = result['confidence'];
      AppLogger.info(_tag, 'analyzeFromCamera result: emotion=$detectedEmotion confidence=$confidence');

      if (detectedEmotion != null && detectedEmotion != 'neutral') {
        AppLogger.info(_tag, 'Non-neutral emotion detected — triggering processEmotion("$detectedEmotion")');
        await processEmotion(detectedEmotion);
        return detectedEmotion;
      }
      AppLogger.info(_tag, 'Detected "neutral" or null — not triggering emotion processing');
    } catch (e, st) {
      AppLogger.error(_tag, 'analyzeFromCamera failed', e, st);
    }
    return null;
  }

  void reset() {
    AppLogger.info(_tag, 'reset() called');
    state = const AsyncData(null);
  }
}


// ── Camera availability state — always prefer front camera ────────────────
final cameraProvider =
    FutureProvider<CameraDescription?>((ref) async {
  try {
    final cameras = await availableCameras();
    if (cameras.isEmpty) return null;
    // Prefer the front (selfie) camera for emotion detection
    return cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );
  } catch (_) {
    return null;
  }
});
