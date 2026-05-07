class BreathingExercise {
  final String name;
  final int inhaleSeconds;
  final int holdSeconds;
  final int exhaleSeconds;
  final int rounds;
  final String description;

  const BreathingExercise({
    this.name = 'Belly Breathing',
    this.inhaleSeconds = 4,
    this.holdSeconds = 2,
    this.exhaleSeconds = 4,
    this.rounds = 3,
    this.description = 'Breathe in slowly, hold, then breathe out slowly.',
  });

  factory BreathingExercise.fromJson(Map<String, dynamic> json) =>
      BreathingExercise(
        name: json['name'] as String? ?? 'Belly Breathing',
        inhaleSeconds: json['inhale_seconds'] as int? ?? 4,
        holdSeconds: json['hold_seconds'] as int? ?? 2,
        exhaleSeconds: json['exhale_seconds'] as int? ?? 4,
        rounds: json['rounds'] as int? ?? 3,
        description: json['description'] as String? ?? '',
      );

  int get totalCycleDuration => inhaleSeconds + holdSeconds + exhaleSeconds;
}

class EmotionRegulationResponse {
  final List<String> calmingSteps;
  final BreathingExercise breathing;
  final String positiveReinforcement;
  final String calmingActivity;

  const EmotionRegulationResponse({
    required this.calmingSteps,
    required this.breathing,
    required this.positiveReinforcement,
    this.calmingActivity = '',
  });

  factory EmotionRegulationResponse.fromJson(Map<String, dynamic> json) {
    final rawSteps = json['calming_steps'] as List<dynamic>? ?? [];
    return EmotionRegulationResponse(
      calmingSteps: rawSteps.map((s) => s.toString()).toList(),
      breathing: json['breathing_exercise'] != null
          ? BreathingExercise.fromJson(
              Map<String, dynamic>.from(json['breathing_exercise'] as Map))
          : const BreathingExercise(),
      positiveReinforcement:
          json['positive_reinforcement'] as String? ?? 'You are doing great! 💙',
      calmingActivity: json['calming_activity'] as String? ?? '',
    );
  }

  static EmotionRegulationResponse get offline => const EmotionRegulationResponse(
        calmingSteps: [
          'Take a deep breath with me',
          'Squeeze something soft',
          'Count to five slowly',
        ],
        breathing: BreathingExercise(),
        positiveReinforcement: 'You are safe. You are loved. 💙',
        calmingActivity: 'Listen to your favourite music',
      );
}
