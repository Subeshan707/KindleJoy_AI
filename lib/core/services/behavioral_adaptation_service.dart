import 'package:autism_ai/data/models/behavioral_adaptation.dart';
import 'package:autism_ai/data/models/behavior_log.dart';
import 'package:autism_ai/core/utils/app_logger.dart';
import 'groq_service.dart';
import 'n8n_service.dart';
import 'storage_service.dart';

/// Orchestrates real-time behavioral adaptation for the learning engine.
///
/// This service does NOT generate lessons. It:
/// 1. Collects recent behavioral signals (success rate, engagement, emotion, etc.)
/// 2. Sends them to the AI (n8n first, then Groq fallback)
/// 3. Returns a [BehavioralAdaptation] that the learning provider uses to
///    configure the next module generation call.
class BehavioralAdaptationService {
  BehavioralAdaptationService._();
  static final BehavioralAdaptationService instance =
      BehavioralAdaptationService._();

  static const _tag = 'BehavioralAdaptation';

  /// The most recent adaptation result — cached so the UI can display it.
  BehavioralAdaptation? _lastAdaptation;
  BehavioralAdaptation? get lastAdaptation => _lastAdaptation;

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Gathers behavioral context from logs + profile and requests AI guidance
  /// on how to adapt the next learning session.
  ///
  /// Returns [BehavioralAdaptation.fallback] if the AI is unreachable.
  Future<BehavioralAdaptation> adapt({
    required Map<String, dynamic> childProfile,
    String? currentEmotionalState,
  }) async {
    AppLogger.info(_tag, 'adapt() called for ${childProfile['name']}');

    // Build rich behavioral context from stored logs
    final behaviorContext = _buildBehaviorContext(
      childProfile: childProfile,
      currentEmotionalState: currentEmotionalState,
    );

    AppLogger.info(_tag, 'Behavior context: $behaviorContext');

    final payload = {
      'child_profile': childProfile,
      'behavior_context': behaviorContext,
    };

    Map<String, dynamic>? json;

    // 1. Try n8n first (fast, cached on Railway)
    try {
      AppLogger.info(_tag, 'Trying n8n for behavioral adaptation...');
      json = await N8nService.instance.triggerBehavioralAdaptation(payload);
      if (json != null && json['recommended_difficulty'] != null) {
        AppLogger.success(_tag, 'n8n returned adaptation: $json');
      } else {
        AppLogger.warning(_tag, 'n8n returned empty/invalid; falling back to Groq');
        json = null;
      }
    } catch (e) {
      AppLogger.warning(_tag, 'n8n adaptation failed: $e — trying Groq');
    }

    // 2. Fallback to direct Groq
    if (json == null) {
      try {
        AppLogger.info(_tag, 'Calling Groq for behavioral adaptation...');
        json = await GroqService.instance.generateBehavioralAdaptation(
          childProfile: childProfile,
          behaviorContext: behaviorContext,
        );
        AppLogger.success(_tag, 'Groq returned adaptation: $json');
      } catch (e) {
        AppLogger.error(_tag, 'Groq adaptation also failed: $e');
        // 3. Use deterministic fallback rules
        final adaptation = _localFallback(childProfile, behaviorContext);
        _lastAdaptation = adaptation;
        return adaptation;
      }
    }

    final adaptation = BehavioralAdaptation.fromJson(json);
    _lastAdaptation = adaptation;
    AppLogger.success(_tag, 'Final adaptation: $adaptation');
    return adaptation;
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  /// Builds the behavioral context payload from the child's recent activity logs.
  Map<String, dynamic> _buildBehaviorContext({
    required Map<String, dynamic> childProfile,
    String? currentEmotionalState,
  }) {
    final profileId =
        childProfile['id'] as String? ?? 'guest';
    final logs = StorageService.instance.getLogsForProfile(profileId, days: 1);

    // --- success rate from profile or compute from recent logs ---
    final profileSuccessRate =
        (childProfile['success_rate'] as num?)?.toDouble() ?? 0.5;

    // --- engagement: time since last activity step or emotion event ---
    double recentEngagementMinutes = 10; // default
    final activityLogs = logs.where((l) =>
        l.type == BehaviorLogType.activityStep ||
        l.type == BehaviorLogType.activityCompleted);
    if (activityLogs.isNotEmpty) {
      final lastActivity = activityLogs.first; // sorted newest-first
      recentEngagementMinutes =
          DateTime.now().difference(lastActivity.timestamp).inMinutes.toDouble();
    }

    // --- emotional state: last emotion selection wins ---
    String emotionalState = currentEmotionalState ?? 'neutral';
    if (currentEmotionalState == null) {
      final emotionLogs = logs.where(
          (l) => l.type == BehaviorLogType.emotionSelected);
      if (emotionLogs.isNotEmpty) {
        emotionalState =
            emotionLogs.first.metadata['emotion'] as String? ?? 'neutral';
      }
    }

    // --- attention: ratio of completed steps vs started steps ---
    final stepsStarted = logs
        .where((l) =>
            l.type == BehaviorLogType.activityStep &&
            l.metadata['completed'] == true)
        .length;
    final activitiesCompleted =
        logs.where((l) => l.type == BehaviorLogType.activityCompleted).length;
    final attentionScore =
        stepsStarted > 0 ? (activitiesCompleted / stepsStarted).clamp(0.0, 1.0) : 0.5;

    return {
      'child_age': childProfile['age_years'] ?? 6,
      'communication_level': childProfile['communication_level'] ?? 'emerging',
      'sensory_sensitivity': childProfile['sensory_sensitivity'] ?? 3,
      'learning_speed': childProfile['learning_speed'] ?? 0.5,
      'emotional_state': emotionalState,
      'recent_engagement_minutes': recentEngagementMinutes,
      'success_rate': profileSuccessRate,
      'attention_score': attentionScore,
      'total_activities_today': activityLogs.length,
      'total_emotion_events_today':
          logs.where((l) => l.type == BehaviorLogType.emotionSelected).length,
    };
  }

  /// Deterministic rules used when both n8n and Groq are unavailable.
  /// Mirrors the decision rules from the system prompt.
  BehavioralAdaptation _localFallback(
    Map<String, dynamic> childProfile,
    Map<String, dynamic> behaviorContext,
  ) {
    AppLogger.warning(_tag, 'Using local fallback rules');
    final successRate =
        (behaviorContext['success_rate'] as num?)?.toDouble() ?? 0.5;
    final emotionalState =
        behaviorContext['emotional_state'] as String? ?? 'neutral';
    final engagement =
        (behaviorContext['recent_engagement_minutes'] as num?)?.toDouble() ?? 10;
    final sensorySensitivity =
        (behaviorContext['sensory_sensitivity'] as num?)?.toInt() ?? 3;
    final learningSpeed =
        (behaviorContext['learning_speed'] as num?)?.toDouble() ?? 0.5;

    // --- difficulty ---
    String difficulty;
    if (successRate < 0.4) {
      difficulty = 'easy';
    } else if (successRate > 0.8) {
      difficulty = 'hard';
    } else {
      difficulty = 'medium';
    }

    // --- calming ---
    final stressedStates = {'stressed', 'angry', 'overwhelmed', 'scared'};
    final needsCalming = stressedStates.contains(emotionalState.toLowerCase());

    // --- instruction style ---
    String style;
    if (sensorySensitivity >= 4) {
      style = 'minimal-text';
    } else if (learningSpeed < 0.3) {
      style = 'repetition-based';
    } else {
      style = 'visual-heavy';
    }

    // --- activity type switch if engagement drops ---
    String activityType =
        childProfile['preferred_category'] as String? ?? 'cognitive';
    if (engagement < 3) {
      // Switch to something different
      const types = ['sensory', 'motor', 'social', 'communication', 'cognitive'];
      final current = activityType;
      activityType = types.firstWhere((t) => t != current, orElse: () => 'sensory');
    }

    // --- session length ---
    int sessionMinutes;
    if (needsCalming) {
      sessionMinutes = 5;
    } else if (successRate > 0.8) {
      sessionMinutes = 15;
    } else {
      sessionMinutes = 10;
    }

    final reasoning = StringBuffer();
    if (needsCalming) {
      reasoning.write(
          'Child appears $emotionalState — a calming micro-activity will be shown first. ');
    }
    if (successRate < 0.4) {
      reasoning.write(
          'Success rate is low (${(successRate * 100).toInt()}%) — difficulty reduced with more visual support. ');
    } else if (successRate > 0.8) {
      reasoning.write(
          'Excellent progress (${(successRate * 100).toInt()}%) — slightly increasing challenge. ');
    }
    if (engagement < 3) {
      reasoning.write('Engagement dropped — switching activity type to $activityType. ');
    }
    if (reasoning.isEmpty) {
      reasoning.write('Continuing at current pace. Child is doing well.');
    }

    return BehavioralAdaptation(
      recommendedDifficulty: difficulty,
      recommendedActivityType: activityType,
      instructionStyle: style,
      sessionLengthMinutes: sessionMinutes,
      insertCalmingActivity: needsCalming,
      reasoningSummaryForCaregiver: reasoning.toString().trim(),
    );
  }
}
