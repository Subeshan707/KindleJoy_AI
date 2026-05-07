import 'dart:developer' as dev;

/// Types of interactive activities for enhanced learning
enum ActivityType {
  instruction,  // Just read and understand
  tapTarget,    // Tap specific areas/buttons
  drawing,      // Trace or free draw
  matching,     // Match items by dragging
  sorting,      // Sort items into categories
  counting,     // Count objects
  sequence,     // Arrange in correct order
}

class ActivityStep {
  final int stepNumber;
  final String instruction;
  final String emoji;
  final int durationSeconds;
  final ActivityType activityType;
  final String? imageUrl;           // Optional real image
  final List<String>? tapTargets;   // For tap activities
  final List<String>? matchPairs;   // For matching activities
  final int? targetCount;           // For counting activities
  final String? drawingPrompt;      // What to draw/trace
  final String? hintText;           // Help if child struggles
  final String? rewardEmoji;        // Reward for completing this step

  const ActivityStep({
    required this.stepNumber,
    required this.instruction,
    this.emoji = '⭐',
    this.durationSeconds = 30,
    this.activityType = ActivityType.instruction,
    this.imageUrl,
    this.tapTargets,
    this.matchPairs,
    this.targetCount,
    this.drawingPrompt,
    this.hintText,
    this.rewardEmoji,
  });

  factory ActivityStep.fromJson(Map<String, dynamic> json) {
    final rawType = json['activity_type'] as String?;
    final instruction = (json['instruction'] as String? ?? '').toLowerCase();
    var tapTargets = (json['tap_targets'] as List<dynamic>?)?.cast<String>();
    var matchPairs = (json['match_pairs'] as List<dynamic>?)?.cast<String>();
    var targetCount = json['target_count'] as int?;
    var drawingPrompt = json['drawing_prompt'] as String?;

    dev.log('[ActivityStep] raw: type="$rawType" instruction="${json['instruction']}" '
        'tapTargets=$tapTargets matchPairs=$matchPairs targetCount=$targetCount '
        'drawingPrompt=$drawingPrompt', name: 'LearningModule');

    // Step 1: Parse the explicit type
    var activityType = _parseActivityType(rawType);
    dev.log('[ActivityStep] step1 parsed type: $activityType (from "$rawType")', name: 'LearningModule');

    // Step 2: Auto-detect from provided data fields (overrides "instruction")
    if (activityType == ActivityType.instruction) {
      if (tapTargets != null && tapTargets.isNotEmpty) {
        activityType = ActivityType.tapTarget;
        dev.log('[ActivityStep] step2 upgraded to tapTarget (has tap_targets)', name: 'LearningModule');
      } else if (matchPairs != null && matchPairs.isNotEmpty) {
        activityType = ActivityType.matching;
        dev.log('[ActivityStep] step2 upgraded to matching (has match_pairs)', name: 'LearningModule');
      } else if (targetCount != null && targetCount > 0) {
        activityType = ActivityType.counting;
        dev.log('[ActivityStep] step2 upgraded to counting (has target_count)', name: 'LearningModule');
      } else if (drawingPrompt != null && drawingPrompt.isNotEmpty) {
        activityType = ActivityType.drawing;
        dev.log('[ActivityStep] step2 upgraded to drawing (has drawing_prompt)', name: 'LearningModule');
      }
    }

    // Step 3: Auto-detect from instruction keywords
    if (activityType == ActivityType.instruction) {
      if (_matchesAny(instruction, ['tap ', 'tap the', 'click', 'press ', 'touch ',
          'find the', 'find all', 'pick ', 'pick the', 'select ', 'choose ',
          'point to', 'point at', 'spot the', 'identify'])) {
        activityType = ActivityType.tapTarget;
      } else if (_matchesAny(instruction, ['draw ', 'draw a', 'trace ', 'sketch',
          'write ', 'write a', 'scribble', 'doodle'])) {
        activityType = ActivityType.drawing;
      } else if (_matchesAny(instruction, ['count ', 'count the', 'how many',
          'count to', 'count up'])) {
        activityType = ActivityType.counting;
      } else if (_matchesAny(instruction, ['match ', 'match the', 'pair ',
          'find pair', 'find the pair', 'memory'])) {
        activityType = ActivityType.matching;
      } else if (_matchesAny(instruction, ['sort ', 'arrange ', 'put in order',
          'order ', 'organize'])) {
        activityType = ActivityType.sorting;
      }
      if (activityType != ActivityType.instruction) {
        dev.log('[ActivityStep] step3 upgraded to $activityType (keyword match)', name: 'LearningModule');
      }
    }

    // Step 3b: If STILL instruction and this isn't step 1, force it to an interactive type
    // based on the step number (to guarantee interactivity)
    if (activityType == ActivityType.instruction) {
      final stepNum = json['step_number'] as int? ?? 0;
      if (stepNum > 1) {
        // Force non-first steps to be interactive — pick best fit from emoji/instruction
        if (instruction.contains('color') || instruction.contains('ball') ||
            instruction.contains('object') || instruction.contains('item') ||
            instruction.contains('shape') || instruction.contains('animal') ||
            instruction.contains('fruit') || instruction.contains('emoji') ||
            instruction.contains('picture') || instruction.contains('icon')) {
          activityType = ActivityType.tapTarget;
        } else if (instruction.contains('number') || instruction.contains('many') ||
            instruction.contains('total') || instruction.contains('add')) {
          activityType = ActivityType.counting;
        } else {
          // Default: make it a tap target activity
          activityType = ActivityType.tapTarget;
        }
        dev.log('[ActivityStep] step3b FORCED step $stepNum to $activityType (was instruction)', name: 'LearningModule');
      }
    }

    // Step 4: Auto-generate missing data for detected activity types
    if (activityType == ActivityType.tapTarget && (tapTargets == null || tapTargets.isEmpty)) {
      tapTargets = _generateTapTargets(instruction, json['emoji'] as String? ?? '⭐');
    }
    if (activityType == ActivityType.counting && (targetCount == null || targetCount <= 0)) {
      targetCount = _extractCount(instruction) ?? 5;
    }
    if (activityType == ActivityType.drawing && (drawingPrompt == null || drawingPrompt.isEmpty)) {
      drawingPrompt = _extractDrawingPrompt(instruction);
    }
    if (activityType == ActivityType.matching && (matchPairs == null || matchPairs.isEmpty)) {
      matchPairs = _generateMatchPairs(json['emoji'] as String? ?? '🍎');
    }

    return ActivityStep(
      stepNumber: json['step_number'] as int? ?? 0,
      instruction: json['instruction'] as String? ?? '',
      emoji: json['emoji'] as String? ?? '⭐',
      durationSeconds: json['duration_seconds'] as int? ?? 30,
      activityType: activityType,
      imageUrl: json['image_url'] as String?,
      tapTargets: tapTargets,
      matchPairs: matchPairs,
      targetCount: targetCount,
      drawingPrompt: drawingPrompt,
      hintText: json['hint_text'] as String?,
      rewardEmoji: json['reward_emoji'] as String?,
    );
  }

  static ActivityType _parseActivityType(String? type) {
    switch (type?.toLowerCase()) {
      case 'tap_target':
      case 'taptarget':
      case 'tap':
        return ActivityType.tapTarget;
      case 'drawing':
      case 'draw':
      case 'trace':
        return ActivityType.drawing;
      case 'matching':
      case 'match':
        return ActivityType.matching;
      case 'sorting':
      case 'sort':
        return ActivityType.sorting;
      case 'counting':
      case 'count':
        return ActivityType.counting;
      case 'sequence':
      case 'order':
        return ActivityType.sequence;
      default:
        return ActivityType.instruction;
    }
  }

  static bool _matchesAny(String text, List<String> keywords) {
    return keywords.any((k) => text.contains(k));
  }

  /// Auto-generate tap targets from instruction keywords.
  /// Tries to pick a "correct" emoji from the instruction and mix in distractors.
  static List<String> _generateTapTargets(String instruction, String emoji) {
    // Colour-word → colour emoji mapping
    const colorEmojis = {
      'yellow': '🟡', 'red': '🔴', 'blue': '🔵', 'green': '🟢',
      'orange': '🟠', 'purple': '🟣', 'white': '⚪', 'black': '⚫',
    };
    // All colour emojis for distractors
    final allColors = colorEmojis.values.toList();

    // Check if instruction mentions a colour
    for (final entry in colorEmojis.entries) {
      if (instruction.contains(entry.key)) {
        final correct = entry.value;
        final distractors = allColors.where((c) => c != correct).toList()..shuffle();
        return [
          correct, distractors[0], correct, distractors[1], correct, distractors[2],
        ]..shuffle();
      }
    }

    // Common object targets from instruction keywords
    const objectEmojis = {
      'ball': '⚽', 'star': '⭐', 'heart': '❤️', 'fish': '🐠',
      'bird': '🐦', 'dog': '🐕', 'cat': '🐱', 'flower': '🌸',
      'apple': '🍎', 'tree': '🌳', 'sun': '☀️', 'moon': '🌙',
      'circle': '⭕', 'square': '⬛', 'triangle': '🔺',
    };
    for (final entry in objectEmojis.entries) {
      if (instruction.contains(entry.key)) {
        final correct = entry.value;
        final distractors = objectEmojis.values
            .where((e) => e != correct).take(3).toList();
        return [
          correct, distractors[0], correct, distractors[1], correct, distractors[2],
        ]..shuffle();
      }
    }

    // Fallback: use the step emoji as correct, pick random distractors
    return [emoji, '🔵', emoji, '🟢', emoji, '🔴']..shuffle();
  }

  /// Extract a number from instruction text like "Count 5 blocks" → 5.
  static int? _extractCount(String instruction) {
    final match = RegExp(r'(\d+)').firstMatch(instruction);
    if (match != null) {
      final n = int.tryParse(match.group(1)!);
      if (n != null && n > 0 && n <= 20) return n;
    }
    return null;
  }

  /// Extract what to draw from instruction like "Draw a circle" → "circle".
  static String _extractDrawingPrompt(String instruction) {
    final patterns = ['draw a ', 'draw an ', 'draw the ', 'trace a ',
                      'trace an ', 'trace the ', 'sketch a ', 'draw '];
    for (final p in patterns) {
      final idx = instruction.indexOf(p);
      if (idx >= 0) {
        return instruction.substring(idx + p.length).trim();
      }
    }
    return 'shape';
  }

  /// Generate default match pairs from an emoji.
  static List<String> _generateMatchPairs(String emoji) {
    const extras = ['🍎', '🍌', '🍇', '🌸', '⭐', '🐠'];
    final pairs = <String>[emoji, emoji];
    for (final e in extras) {
      if (e != emoji && pairs.length < 8) {
        pairs.addAll([e, e]);
      }
    }
    pairs.shuffle();
    return pairs;
  }

  Map<String, dynamic> toJson() => {
        'step_number': stepNumber,
        'instruction': instruction,
        'emoji': emoji,
        'duration_seconds': durationSeconds,
        'activity_type': activityType.name,
        'image_url': imageUrl,
        'tap_targets': tapTargets,
        'match_pairs': matchPairs,
        'target_count': targetCount,
        'drawing_prompt': drawingPrompt,
        'hint_text': hintText,
        'reward_emoji': rewardEmoji,
      };
}

class LearningModule {
  final String activityTitle;
  final List<ActivityStep> steps;
  final String difficultyLevel;
  final bool visualSupportRequired;
  final String reinforcementPhrase;
  final String category;
  final DateTime generatedAt;
  final String? introAudio;          // TTS intro message
  final String? completionAudio;     // TTS completion message
  final int totalStars;              // Stars earnable in this activity
  final List<String>? skillsTaught;  // What skills this teaches
  final String? adaptiveHint;        // Hint if child struggles

  LearningModule({
    required this.activityTitle,
    required this.steps,
    this.difficultyLevel = 'medium',
    this.visualSupportRequired = true,
    this.reinforcementPhrase = 'Great job! You did amazing! 🌟',
    this.category = 'cognitive',
    DateTime? generatedAt,
    this.introAudio,
    this.completionAudio,
    this.totalStars = 5,
    this.skillsTaught,
    this.adaptiveHint,
  }) : generatedAt = generatedAt ?? DateTime.now();

  factory LearningModule.fromJson(Map<String, dynamic> json) {
    final rawSteps = json['steps'] as List<dynamic>? ?? [];
    dev.log('[LearningModule] Parsing ${rawSteps.length} steps from JSON', name: 'LearningModule');
    for (int i = 0; i < rawSteps.length; i++) {
      final s = rawSteps[i] as Map;
      dev.log('[LearningModule] RAW step ${i + 1}: '
          'activity_type="${s['activity_type']}" '
          'instruction="${s['instruction']}" '
          'tap_targets=${s['tap_targets']} '
          'target_count=${s['target_count']} '
          'drawing_prompt=${s['drawing_prompt']} '
          'match_pairs=${s['match_pairs']}', name: 'LearningModule');
    }
    return LearningModule(
      activityTitle: json['activity_title'] as String? ?? 'Learning Activity',
      steps: rawSteps
          .map((s) => ActivityStep.fromJson(Map<String, dynamic>.from(s as Map)))
          .toList(),
      difficultyLevel: json['difficulty_level'] as String? ?? 'medium',
      visualSupportRequired: json['visual_support_required'] as bool? ?? true,
      reinforcementPhrase:
          json['reinforcement_phrase'] as String? ?? 'Great job! 🌟',
      category: json['category'] as String? ?? 'cognitive',
      introAudio: json['intro_audio'] as String?,
      completionAudio: json['completion_audio'] as String?,
      totalStars: json['total_stars'] as int? ?? 5,
      skillsTaught: (json['skills_taught'] as List<dynamic>?)?.cast<String>(),
      adaptiveHint: json['adaptive_hint'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'activity_title': activityTitle,
        'steps': steps.map((s) => s.toJson()).toList(),
        'difficulty_level': difficultyLevel,
        'visual_support_required': visualSupportRequired,
        'reinforcement_phrase': reinforcementPhrase,
        'category': category,
        'generated_at': generatedAt.toIso8601String(),
        'intro_audio': introAudio,
        'completion_audio': completionAudio,
        'total_stars': totalStars,
        'skills_taught': skillsTaught,
        'adaptive_hint': adaptiveHint,
      };

  static LearningModule get offline => LearningModule(
        activityTitle: 'Let\'s Practice Shapes!',
        steps: [
          const ActivityStep(
            stepNumber: 1, 
            instruction: 'Look at the circle', 
            emoji: '⭕',
            activityType: ActivityType.instruction,
            hintText: 'A circle is round like a ball!',
            rewardEmoji: '⭐',
          ),
          const ActivityStep(
            stepNumber: 2, 
            instruction: 'Tap all the circles you see', 
            emoji: '👆',
            activityType: ActivityType.tapTarget,
            tapTargets: ['⭕', '⬛', '⭕', '🔺', '⭕'],
            hintText: 'Circles are round!',
            rewardEmoji: '🌟',
          ),
          const ActivityStep(
            stepNumber: 3, 
            instruction: 'Draw your own circle', 
            emoji: '✏️',
            activityType: ActivityType.drawing,
            drawingPrompt: 'circle',
            hintText: 'Start at the top and go around!',
            rewardEmoji: '🎉',
          ),
        ],
        difficultyLevel: 'easy',
        reinforcementPhrase: 'Wonderful! You are a star! ⭐',
        category: 'cognitive',
        introAudio: 'Let\'s learn about shapes today! We will look at circles.',
        completionAudio: 'Amazing work! You learned all about circles!',
        totalStars: 3,
        skillsTaught: ['Shape recognition', 'Fine motor skills', 'Following instructions'],
        adaptiveHint: 'Take your time. You can do this!',
      );
}
