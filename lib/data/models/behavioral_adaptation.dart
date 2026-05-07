/// Structured guidance returned by the AI behavioral adaptation engine.
/// This does NOT generate content — it tells the learning engine how to adapt.
class BehavioralAdaptation {
  final String recommendedDifficulty;
  final String recommendedActivityType;
  final String instructionStyle;
  final int sessionLengthMinutes;
  final bool insertCalmingActivity;
  final String reasoningSummaryForCaregiver;

  const BehavioralAdaptation({
    required this.recommendedDifficulty,
    required this.recommendedActivityType,
    required this.instructionStyle,
    required this.sessionLengthMinutes,
    required this.insertCalmingActivity,
    required this.reasoningSummaryForCaregiver,
  });

  factory BehavioralAdaptation.fromJson(Map<String, dynamic> json) {
    return BehavioralAdaptation(
      recommendedDifficulty:
          json['recommended_difficulty'] as String? ?? 'easy',
      recommendedActivityType:
          json['recommended_activity_type'] as String? ?? 'cognitive',
      instructionStyle:
          json['instruction_style'] as String? ?? 'visual-heavy',
      sessionLengthMinutes:
          _parseInt(json['session_length_minutes']) ?? 10,
      insertCalmingActivity:
          json['insert_calming_activity'] as bool? ?? false,
      reasoningSummaryForCaregiver:
          json['reasoning_summary_for_caregiver'] as String? ??
              'No additional notes.',
    );
  }

  Map<String, dynamic> toJson() => {
        'recommended_difficulty': recommendedDifficulty,
        'recommended_activity_type': recommendedActivityType,
        'instruction_style': instructionStyle,
        'session_length_minutes': sessionLengthMinutes,
        'insert_calming_activity': insertCalmingActivity,
        'reasoning_summary_for_caregiver': reasoningSummaryForCaregiver,
      };

  /// Fallback used when the AI call fails.
  static const BehavioralAdaptation fallback = BehavioralAdaptation(
    recommendedDifficulty: 'easy',
    recommendedActivityType: 'cognitive',
    instructionStyle: 'visual-heavy',
    sessionLengthMinutes: 10,
    insertCalmingActivity: false,
    reasoningSummaryForCaregiver:
        'Using default settings — AI adaptation was unavailable.',
  );

  /// Helper: the API may return the field as int or as a string.
  static int? _parseInt(dynamic v) {
    if (v is int) return v;
    if (v is String) return int.tryParse(v);
    if (v is double) return v.toInt();
    return null;
  }

  @override
  String toString() =>
      'BehavioralAdaptation(difficulty=$recommendedDifficulty, '
      'type=$recommendedActivityType, style=$instructionStyle, '
      'session=${sessionLengthMinutes}min, calming=$insertCalmingActivity)';
}
