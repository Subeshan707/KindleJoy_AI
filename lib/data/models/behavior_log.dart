enum BehaviorLogType {
  sessionEnd,
  screenVisit,
  aacIconTap,
  emotionSelected,
  activityStep,
  activityCompleted,
  breathingCompleted,
  routineItemChecked,
}

class BehaviorLog {
  final String profileId;
  final DateTime timestamp;
  final BehaviorLogType type;
  final Map<String, dynamic> metadata;

  const BehaviorLog({
    required this.profileId,
    required this.timestamp,
    required this.type,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() => {
        'profile_id': profileId,
        'timestamp': timestamp.toIso8601String(),
        'type': type.name,
        'metadata': metadata,
      };

  factory BehaviorLog.fromJson(Map<String, dynamic> json) => BehaviorLog(
        profileId: json['profile_id'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
        type: BehaviorLogType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => BehaviorLogType.screenVisit,
        ),
        metadata: Map<String, dynamic>.from(json['metadata'] as Map? ?? {}),
      );
}
