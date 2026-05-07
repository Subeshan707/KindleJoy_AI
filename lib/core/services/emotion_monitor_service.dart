import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'package:camera/camera.dart';
import 'package:autism_ai/core/services/groq_service.dart';
import 'package:autism_ai/core/services/behavior_logger.dart';
import 'package:autism_ai/core/utils/app_logger.dart';

/// A single emotion snapshot captured during a learning session.
class EmotionSnapshot {
  final String emotion;
  final double confidence;
  final String source; // 'camera', 'interaction', 'manual'
  final DateTime timestamp;

  const EmotionSnapshot({
    required this.emotion,
    required this.confidence,
    required this.source,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'emotion': emotion,
        'confidence': confidence,
        'source': source,
        'timestamp': timestamp.toIso8601String(),
      };
}

/// Summary report of emotions detected throughout a learning session.
class EmotionSessionReport {
  final List<EmotionSnapshot> snapshots;
  final DateTime sessionStart;
  final DateTime sessionEnd;
  int _calmingCount = 0;

  EmotionSessionReport({
    required this.snapshots,
    required this.sessionStart,
    required this.sessionEnd,
  });

  /// Dominant emotion during the session
  String get dominantEmotion {
    if (snapshots.isEmpty) return 'neutral';
    final counts = <String, int>{};
    for (final s in snapshots) {
      counts[s.emotion] = (counts[s.emotion] ?? 0) + 1;
    }
    return counts.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }

  /// Percentage of session spent in positive emotions
  double get positivePercent {
    if (snapshots.isEmpty) return 1.0;
    const positive = {'happy', 'excited', 'calm', 'neutral'};
    final positiveCount =
        snapshots.where((s) => positive.contains(s.emotion)).length;
    return positiveCount / snapshots.length;
  }

  /// Percentage of session spent in distress
  double get distressPercent {
    if (snapshots.isEmpty) return 0.0;
    const distress = {'angry', 'scared', 'overwhelmed', 'sad'};
    final distressCount =
        snapshots.where((s) => distress.contains(s.emotion)).length;
    return distressCount / snapshots.length;
  }

  /// Number of calming interventions triggered
  int get calmingInterventions => _calmingCount;
  void recordCalmingIntervention() => _calmingCount++;

  /// Emoji summary line
  String get summaryEmoji {
    final dp = distressPercent;
    if (dp == 0) return '😊 Great session!';
    if (dp < 0.2) return '🙂 Mostly happy!';
    if (dp < 0.5) return '😐 Some tough moments';
    return '😟 Challenging session';
  }

  /// All unique emotions detected
  Set<String> get uniqueEmotions => snapshots.map((s) => s.emotion).toSet();

  Map<String, dynamic> toJson() => {
        'session_start': sessionStart.toIso8601String(),
        'session_end': sessionEnd.toIso8601String(),
        'duration_seconds': sessionEnd.difference(sessionStart).inSeconds,
        'dominant_emotion': dominantEmotion,
        'positive_percent': positivePercent,
        'distress_percent': distressPercent,
        'calming_interventions': calmingInterventions,
        'unique_emotions': uniqueEmotions.toList(),
        'snapshot_count': snapshots.length,
      };
}

/// Continuous emotion monitoring during learning sessions.
///
/// Starts when a learning activity begins, continuously scans the child's
/// face via the front camera every [_scanIntervalSeconds] seconds, detects
/// emotions using Groq Vision, and builds an emotion timeline.
///
/// When distress is detected, it notifies listeners so the activity screen
/// can pause and show a calming activity.
///
/// At session end, produces an [EmotionSessionReport].
class EmotionMonitorService {
  static final EmotionMonitorService instance = EmotionMonitorService._();
  EmotionMonitorService._();

  static const _tag = 'EmotionMonitor';

  // ── Current state ─────────────────────────────────────────────────────
  String _currentEmotion = 'neutral';
  String get currentEmotion => _currentEmotion;
  double _confidence = 0.0;
  double get confidence => _confidence;

  // ── Session tracking ──────────────────────────────────────────────────
  bool _sessionActive = false;
  bool get sessionActive => _sessionActive;
  DateTime? _sessionStart;
  final List<EmotionSnapshot> _sessionSnapshots = [];
  EmotionSessionReport? _lastReport;
  EmotionSessionReport? get lastReport => _lastReport;

  // ── Camera ────────────────────────────────────────────────────────────
  CameraController? _cameraController;
  CameraController? get cameraController => _cameraController;
  Timer? _scanTimer;
  bool _isScanning = false;
  bool _cameraInitialized = false;
  bool get cameraInitialized => _cameraInitialized;

  // ── Listeners ─────────────────────────────────────────────────────────
  final List<void Function()> _listeners = [];
  void addListener(void Function() listener) => _listeners.add(listener);
  void removeListener(void Function() listener) => _listeners.remove(listener);
  void _notify() {
    for (final l in _listeners) {
      l();
    }
  }

  // ── Distress callback (activity screen registers this) ────────────────
  void Function(String emotion, double confidence)? onDistressDetected;

  // ── Config ────────────────────────────────────────────────────────────
  static const _scanIntervalSeconds = 15;
  static const _distressEmotions = {'angry', 'scared', 'overwhelmed', 'sad'};
  static const _distressConfidenceThreshold = 0.5;

  // ═══════════════════════════════════════════════════════════════════════
  // PUBLIC API
  // ═══════════════════════════════════════════════════════════════════════

  /// Start a learning session — initializes front camera and begins scanning.
  Future<void> startSession() async {
    if (_sessionActive) return;

    AppLogger.info(_tag, 'Starting emotion monitoring session');
    _sessionActive = true;
    _sessionStart = DateTime.now();
    _sessionSnapshots.clear();
    _currentEmotion = 'neutral';
    _confidence = 0.0;

    await _initFrontCamera();
    _startContinuousScan();

    _notify();
    dev.log('[EmotionMonitor] Session started. Camera=$_cameraInitialized',
        name: _tag);
  }

  /// Stop the learning session — produces a report.
  EmotionSessionReport stopSession() {
    AppLogger.info(_tag, 'Stopping emotion monitoring session');
    _scanTimer?.cancel();
    _sessionActive = false;

    final report = EmotionSessionReport(
      snapshots: List.unmodifiable(_sessionSnapshots),
      sessionStart: _sessionStart ?? DateTime.now(),
      sessionEnd: DateTime.now(),
    );
    _lastReport = report;

    AppLogger.info(_tag,
        'Session report: dominant=${report.dominantEmotion}, '
        'positive=${(report.positivePercent * 100).round()}%, '
        'distress=${(report.distressPercent * 100).round()}%, '
        'snapshots=${report.snapshots.length}');

    _notify();
    return report;
  }

  /// Force a single emotion scan right now (e.g., at step transitions).
  Future<void> scanNow() async {
    if (!_sessionActive) return;
    await _performCameraScan();
  }

  /// Dispose camera resources — call when leaving learning entirely.
  void releaseCamera() {
    _scanTimer?.cancel();
    _cameraController?.dispose();
    _cameraController = null;
    _cameraInitialized = false;
    _sessionActive = false;
    AppLogger.info(_tag, 'Camera released');
  }

  // ═══════════════════════════════════════════════════════════════════════
  // CAMERA
  // ═══════════════════════════════════════════════════════════════════════

  Future<void> _initFrontCamera() async {
    if (_cameraInitialized && _cameraController != null) return;

    try {
      final cameras = await availableCameras();
      final frontCam = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.isNotEmpty
            ? cameras.first
            : throw Exception('No camera available'),
      );

      _cameraController = CameraController(
        frontCam,
        ResolutionPreset.low,
        enableAudio: false,
      );
      await _cameraController!.initialize();
      _cameraInitialized = true;
      AppLogger.success(_tag, 'Front camera initialized for learning session');
    } catch (e) {
      AppLogger.warning(_tag, 'Camera init failed: $e');
      _cameraController = null;
      _cameraInitialized = false;
    }
  }

  void _startContinuousScan() {
    _scanTimer?.cancel();
    _scanTimer = Timer.periodic(
      const Duration(seconds: _scanIntervalSeconds),
      (_) => _performCameraScan(),
    );
    // Initial scan after 3 seconds
    Future.delayed(const Duration(seconds: 3), _performCameraScan);
  }

  Future<void> _performCameraScan() async {
    if (!_sessionActive || _isScanning) return;
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    _isScanning = true;
    try {
      final image = await _cameraController!.takePicture();
      final bytes = await image.readAsBytes();
      if (bytes.isEmpty) return;

      final base64Image = base64Encode(bytes);
      final ext = image.path.split('.').last.toLowerCase();
      final mime = ext == 'jpg' || ext == 'jpeg' ? 'image/jpeg' : 'image/png';

      final result = await GroqService.instance.analyzeEmotionFromImage(
        base64Image: base64Image,
        mimeType: mime,
      );

      final detected = result['detected_emotion'] as String?;
      final conf = (result['confidence'] as num?)?.toDouble() ?? 0.0;

      if (detected != null && detected.isNotEmpty) {
        _recordEmotion(detected, conf, source: 'camera');
      }
    } catch (e) {
      dev.log('[EmotionMonitor] Camera scan error: $e', name: _tag);
    } finally {
      _isScanning = false;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // EMOTION RECORDING
  // ═══════════════════════════════════════════════════════════════════════

  void _recordEmotion(String emotion, double conf, {required String source}) {
    final previous = _currentEmotion;
    _currentEmotion = emotion.toLowerCase();
    _confidence = conf;

    final snapshot = EmotionSnapshot(
      emotion: _currentEmotion,
      confidence: conf,
      source: source,
      timestamp: DateTime.now(),
    );
    _sessionSnapshots.add(snapshot);

    dev.log(
        '[EmotionMonitor] $previous → $_currentEmotion '
        '(conf=$conf, source=$source, total=${_sessionSnapshots.length})',
        name: _tag);

    // Log to behavior logger
    BehaviorLoggerService.instance.logEmotionSelected(_currentEmotion);

    // Check for distress — notify the activity screen
    if (_distressEmotions.contains(_currentEmotion) &&
        conf >= _distressConfidenceThreshold) {
      AppLogger.warning(
          _tag, 'Distress detected: $_currentEmotion (conf=$conf)');
      onDistressDetected?.call(_currentEmotion, conf);
    }

    _notify();
  }

  /// Called from the activity screen when interaction patterns suggest emotion.
  void recordInteractionEmotion(String emotion, double confidence) {
    if (!_sessionActive) return;
    _recordEmotion(emotion, confidence, source: 'interaction');
  }

  /// Called when the child manually selects an emotion.
  void setManualEmotion(String emotion) {
    _recordEmotion(emotion, 1.0, source: 'manual');
  }

  /// Whether the child is currently in distress.
  bool get isInDistress =>
      _distressEmotions.contains(_currentEmotion) &&
      _confidence >= _distressConfidenceThreshold;
}
