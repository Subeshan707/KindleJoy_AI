import 'package:uuid/uuid.dart';

class RoutineItem {
  final String id;
  final String title;
  final String emoji;
  final String timeLabel;
  bool isCompleted;

  RoutineItem({
    String? id,
    required this.title,
    required this.emoji,
    required this.timeLabel,
    this.isCompleted = false,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'emoji': emoji,
        'time_label': timeLabel,
        'is_completed': isCompleted,
      };

  factory RoutineItem.fromJson(Map<String, dynamic> json) => RoutineItem(
        id: json['id'] as String,
        title: json['title'] as String,
        emoji: json['emoji'] as String,
        timeLabel: json['time_label'] as String,
        isCompleted: json['is_completed'] as bool? ?? false,
      );

  static List<RoutineItem> defaults() => [
        RoutineItem(title: 'Wake Up', emoji: '☀️', timeLabel: 'Morning'),
        RoutineItem(title: 'Breakfast', emoji: '🥣', timeLabel: '8:00 AM'),
        RoutineItem(title: 'Get Dressed', emoji: '👕', timeLabel: '8:30 AM'),
        RoutineItem(title: 'School Time', emoji: '📚', timeLabel: '9:00 AM'),
        RoutineItem(title: 'Lunch', emoji: '🍱', timeLabel: '12:00 PM'),
        RoutineItem(title: 'Play Time', emoji: '🎮', timeLabel: '3:00 PM'),
        RoutineItem(title: 'Dinner', emoji: '🍽️', timeLabel: '7:00 PM'),
        RoutineItem(title: 'Bath Time', emoji: '🛁', timeLabel: '8:00 PM'),
        RoutineItem(title: 'Bedtime', emoji: '🌙', timeLabel: '9:00 PM'),
      ];
}
