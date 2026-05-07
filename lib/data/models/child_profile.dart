import 'package:uuid/uuid.dart';

enum CommunicationLevel { minimal, emerging, conversational }
enum SensorySensitivity { low, medium, high, veryHigh }

class ChildProfile {
  final String id;
  final String name;
  final int ageYears;
  final CommunicationLevel communicationLevel;
  final double learningSpeed; // 0.0-1.0
  final int sensorySensitivity; // 1-5
  double successRate; // computed from logs
  int totalActivitiesCompleted;
  int totalEmotionSelections;
  final DateTime createdAt;
  DateTime updatedAt;
  final Map<String, dynamic> preferences;

  ChildProfile({
    String? id,
    required this.name,
    required this.ageYears,
    this.communicationLevel = CommunicationLevel.emerging,
    this.learningSpeed = 0.5,
    this.sensorySensitivity = 3,
    this.successRate = 0.5,
    this.totalActivitiesCompleted = 0,
    this.totalEmotionSelections = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
    Map<String, dynamic>? preferences,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now(),
        preferences = preferences ?? {};

  String get difficultyLevel {
    if (successRate >= 0.8) return 'hard';
    if (successRate >= 0.5) return 'medium';
    return 'easy';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'age_years': ageYears,
        'communication_level': communicationLevel.name,
        'learning_speed': learningSpeed,
        'sensory_sensitivity': sensorySensitivity,
        'success_rate': successRate,
        'total_activities_completed': totalActivitiesCompleted,
        'total_emotion_selections': totalEmotionSelections,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'preferences': preferences,
      };

  factory ChildProfile.fromJson(Map<String, dynamic> json) => ChildProfile(
        id: json['id'] as String,
        name: json['name'] as String,
        ageYears: json['age_years'] as int,
        communicationLevel: CommunicationLevel.values.firstWhere(
          (e) => e.name == json['communication_level'],
          orElse: () => CommunicationLevel.emerging,
        ),
        learningSpeed: (json['learning_speed'] as num).toDouble(),
        sensorySensitivity: json['sensory_sensitivity'] as int,
        successRate: (json['success_rate'] as num).toDouble(),
        totalActivitiesCompleted: json['total_activities_completed'] as int? ?? 0,
        totalEmotionSelections: json['total_emotion_selections'] as int? ?? 0,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
        preferences: Map<String, dynamic>.from(json['preferences'] as Map? ?? {}),
      );

  ChildProfile copyWith({
    String? name,
    int? ageYears,
    CommunicationLevel? communicationLevel,
    double? learningSpeed,
    int? sensorySensitivity,
    double? successRate,
    int? totalActivitiesCompleted,
    int? totalEmotionSelections,
    Map<String, dynamic>? preferences,
  }) =>
      ChildProfile(
        id: id,
        name: name ?? this.name,
        ageYears: ageYears ?? this.ageYears,
        communicationLevel: communicationLevel ?? this.communicationLevel,
        learningSpeed: learningSpeed ?? this.learningSpeed,
        sensorySensitivity: sensorySensitivity ?? this.sensorySensitivity,
        successRate: successRate ?? this.successRate,
        totalActivitiesCompleted:
            totalActivitiesCompleted ?? this.totalActivitiesCompleted,
        totalEmotionSelections:
            totalEmotionSelections ?? this.totalEmotionSelections,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
        preferences: preferences ?? this.preferences,
      );

  /// Converts profile to the structured JSON sent to Groq/n8n
  Map<String, dynamic> toGroqContext() => {
        'name': name,
        'age_years': ageYears,
        'communication_level': communicationLevel.name,
        'learning_speed': learningSpeed,
        'sensory_sensitivity': sensorySensitivity,
        'current_difficulty': difficultyLevel,
        'success_rate': successRate,
        'total_activities': totalActivitiesCompleted,
      };
}
