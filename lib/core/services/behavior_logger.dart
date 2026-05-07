import 'dart:async';
import '../../data/models/behavior_log.dart';
import '../config/app_config.dart';
import '../utils/app_logger.dart';
import 'storage_service.dart';
import 'n8n_service.dart';

/// Logs user interactions and flushes to n8n in batches.
class BehaviorLoggerService {
  BehaviorLoggerService._();
  static final BehaviorLoggerService instance = BehaviorLoggerService._();

  static const _tag = 'BehaviorLogger';

  final List<BehaviorLog> _buffer = [];
  Timer? _flushTimer;
  String? _activeProfileId;
  DateTime? _sessionStart;

  void startSession(String profileId) {
    _activeProfileId = profileId;
    _sessionStart = DateTime.now();
    AppLogger.info(_tag, 'Session started for profile: $profileId');
    _flushTimer = Timer.periodic(AppConfig.logFlushInterval, (_) => flush());
    AppLogger.info(_tag, 'Flush timer started (interval: ${AppConfig.logFlushInterval.inSeconds}s)');
  }

  void endSession() {
    AppLogger.info(_tag, 'Ending session for profile: $_activeProfileId');
    if (_activeProfileId != null && _sessionStart != null) {
      final dur = DateTime.now().difference(_sessionStart!).inSeconds;
      AppLogger.info(_tag, 'Session duration: ${dur}s');
      log(
        type: BehaviorLogType.sessionEnd,
        metadata: {'duration_seconds': dur},
      );
    }
    flush();
    _flushTimer?.cancel();
    _activeProfileId = null;
    _sessionStart = null;
    AppLogger.info(_tag, 'Session ended and timer cancelled');
  }

  void log({
    required BehaviorLogType type,
    Map<String, dynamic>? metadata,
  }) {
    if (_activeProfileId == null) {
      AppLogger.warning(_tag, 'log() called with no active session — ignored');
      return;
    }
    final entry = BehaviorLog(
      profileId: _activeProfileId!,
      timestamp: DateTime.now(),
      type: type,
      metadata: metadata ?? {},
    );
    _buffer.add(entry);
    StorageService.instance.saveBehaviorLog(entry);
    AppLogger.info(_tag, 'Logged: ${type.name} | metadata: $metadata | buffer size: ${_buffer.length}');

    if (_buffer.length >= AppConfig.logBatchSize) {
      AppLogger.info(_tag, 'Buffer full (${_buffer.length}), flushing now');
      flush();
    }
  }

  Future<void> flush() async {
    if (_buffer.isEmpty) {
      AppLogger.info(_tag, 'flush() called — buffer empty, nothing to send');
      return;
    }
    final toSend = List<BehaviorLog>.from(_buffer);
    _buffer.clear();
    AppLogger.info(_tag, 'Flushing ${toSend.length} log(s) to n8n…');

    final ok = await N8nService.instance.logBehavior({
      'profile_id': _activeProfileId,
      'logs': toSend.map((l) => l.toJson()).toList(),
      'batch_size': toSend.length,
    });
    AppLogger.info(_tag, 'Flush result: ${ok ? 'success' : 'failed (n8n unreachable?)'}');
  }

  // ── Convenience Loggers ───────────────────────────────────────────────────
  void logAacTap(String iconId, String iconLabel) {
    AppLogger.info(_tag, 'AAC tap: $iconLabel (id: $iconId)');
    log(type: BehaviorLogType.aacIconTap, metadata: {'icon_id': iconId, 'icon_label': iconLabel});
  }

  void logEmotionSelected(String emotion) {
    AppLogger.info(_tag, 'Emotion selected: $emotion');
    log(type: BehaviorLogType.emotionSelected, metadata: {'emotion': emotion});
  }

  void logActivityStep(String activityTitle, int stepNumber, bool completed) {
    AppLogger.info(_tag, 'Activity step: "$activityTitle" step $stepNumber | completed: $completed');
    log(
      type: BehaviorLogType.activityStep,
      metadata: {'activity': activityTitle, 'step': stepNumber, 'completed': completed},
    );
  }

  void logActivityCompleted(String activityTitle, double successRate) {
    AppLogger.info(_tag, 'Activity completed: "$activityTitle" | successRate: $successRate');
    log(
      type: BehaviorLogType.activityCompleted,
      metadata: {'activity': activityTitle, 'success_rate': successRate},
    );
  }

  void logScreenVisit(String screenName) {
    AppLogger.info(_tag, 'Screen visited: $screenName');
    log(type: BehaviorLogType.screenVisit, metadata: {'screen': screenName});
  }
}
