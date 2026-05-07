import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:confetti/confetti.dart';
import 'package:autism_ai/core/config/theme.dart';
import 'package:autism_ai/widgets/shared_widgets.dart';
import 'package:autism_ai/widgets/emotion_widgets.dart';
import 'package:autism_ai/presentation/providers/learning_provider.dart';
import 'package:autism_ai/data/models/learning_module.dart';
import 'package:autism_ai/core/services/tts_service.dart';
import 'package:autism_ai/core/services/emotion_monitor_service.dart';

class EnhancedActivityScreen extends ConsumerStatefulWidget {
  final LearningModule module;
  const EnhancedActivityScreen({super.key, required this.module});

  @override
  ConsumerState<EnhancedActivityScreen> createState() => _EnhancedActivityScreenState();
}

class _EnhancedActivityScreenState extends ConsumerState<EnhancedActivityScreen>
    with TickerProviderStateMixin {
  int _currentStep = 0;
  bool _showCelebration = false;
  int _starsEarned = 0;
  bool _stepCompleted = false;
  bool _showHint = false;
  DateTime? _stepStartTime;
  bool _showCalmingActivity = false;
  
  // Timer
  Timer? _timer;
  int _remainingSeconds = 0;
  
  // Confetti
  late ConfettiController _confettiController;
  
  // Score tracking per step
  int _correctCount = 0;
  int _wrongCount = 0;
  
  // For tap activities
  Set<int> _tappedCorrect = {};
  Set<int> _tappedWrong = {};
  
  // For drawing activities
  List<List<Offset>> _drawingStrokes = [];
  List<Offset> _currentStroke = [];
  
  // For counting activities
  int _currentCount = 0;
  Set<int> _countedIndices = {};
  
  // Adaptive difficulty tracking
  final List<int> _stepCompletionTimes = [];
  int _hintsUsed = 0;
  
  // Wrong-tap animation
  bool _showWrongFlash = false;

  // Emotion monitoring — continuous during learning
  bool _showEmotionCalming = false;
  String _distressEmotion = '';
  EmotionSessionReport? _emotionReport;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 2));

    // Start continuous emotion monitoring via front camera
    EmotionMonitorService.instance.startSession();
    EmotionMonitorService.instance.onDistressDetected = _onDistressDetected;
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final adaptation = ref.read(behavioralAdaptationProvider);
      if (adaptation != null && adaptation.insertCalmingActivity) {
        setState(() => _showCalmingActivity = true);
        TtsService.instance.speak(
            'Let\'s take a moment to relax before we start.');
      } else {
        _startStep();
        _speakIntro();
      }
    });
  }

  void _onDistressDetected(String emotion, double confidence) {
    if (_showEmotionCalming || _showCelebration || _showCalmingActivity) return;
    _timer?.cancel(); // Pause the step timer
    setState(() {
      _showEmotionCalming = true;
      _distressEmotion = emotion;
    });
  }

  void _resumeFromCalming() {
    setState(() => _showEmotionCalming = false);
    // Resume the step timer
    final step = widget.module.steps[_currentStep];
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
        if (_remainingSeconds == step.durationSeconds ~/ 2 && !_stepCompleted) {
          setState(() => _showHint = true);
        }
      } else {
        if (!_stepCompleted && step.activityType == ActivityType.instruction) {
          _completeStep();
        }
      }
    });
    TtsService.instance.speak('Let\'s continue learning!');
  }

  void _speakIntro() async {
    final intro = widget.module.introAudio ?? 
        'Let\'s start ${widget.module.activityTitle}!';
    await TtsService.instance.speak(intro);
  }

  void _startStep() {
    final step = widget.module.steps[_currentStep];
    _remainingSeconds = step.durationSeconds > 0 ? step.durationSeconds : 45;
    _stepCompleted = false;
    _showHint = false;
    _tappedCorrect = {};
    _tappedWrong = {};
    _drawingStrokes = [];
    _currentStroke = [];
    _currentCount = 0;
    _countedIndices = {};
    _correctCount = 0;
    _wrongCount = 0;
    _stepStartTime = DateTime.now();
    
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
        if (_remainingSeconds == step.durationSeconds ~/ 2 && !_stepCompleted) {
          setState(() => _showHint = true);
        }
      } else {
        if (!_stepCompleted && step.activityType == ActivityType.instruction) {
          _completeStep();
        }
      }
    });
    
    TtsService.instance.speak(step.instruction);
  }

  void _completeStep() {
    if (_stepCompleted) return;
    
    final completionTime = DateTime.now().difference(_stepStartTime!).inSeconds;
    _stepCompletionTimes.add(completionTime);
    
    setState(() {
      _stepCompleted = true;
      _starsEarned++;
    });
    
    _confettiController.play();
    final step = widget.module.steps[_currentStep];
    
    // Speak result with score
    if (_correctCount > 0 || _wrongCount > 0) {
      TtsService.instance.speak(
        'Great job! You got $_correctCount right! ${step.rewardEmoji ?? "⭐"}'
      );
    } else {
      TtsService.instance.speak('Great job! ${step.rewardEmoji ?? "⭐"}');
    }
    
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) _nextStep();
    });
  }

  void _nextStep() {
    _timer?.cancel();
    final notifier = ref.read(learningModuleProvider.notifier);
    notifier.markStepCompleted(widget.module.activityTitle, _currentStep + 1);

    if (_currentStep < widget.module.steps.length - 1) {
      setState(() => _currentStep++);
      _startStep();
    } else {
      _completeActivity();
    }
  }

  void _showHintDialog() {
    _hintsUsed++;
    final step = widget.module.steps[_currentStep];
    TtsService.instance.speak(step.hintText ?? 'You can do this!');
    setState(() => _showHint = true);
  }

  void _completeActivity() async {
    _timer?.cancel();

    // Stop emotion monitoring and get the session report
    final report = EmotionMonitorService.instance.stopSession();
    setState(() {
      _showCelebration = true;
      _emotionReport = report;
    });
    _confettiController.play();
    
    final completion = widget.module.completionAudio ?? widget.module.reinforcementPhrase;
    await TtsService.instance.speak(completion);
    
    // Speak emotion summary
    await TtsService.instance.speak(report.summaryEmoji);
    
    final avgTime = _stepCompletionTimes.isNotEmpty 
        ? _stepCompletionTimes.reduce((a, b) => a + b) / _stepCompletionTimes.length 
        : 0;
    final performance = _hintsUsed == 0 && avgTime < 20 ? 'excellent' : 
                        _hintsUsed <= 1 ? 'good' : 'needs_practice';
    
    await ref.read(learningModuleProvider.notifier).markActivityCompleted(
      performance != 'needs_practice',
    );
  }

  void _flashWrong() {
    setState(() => _showWrongFlash = true);
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _showWrongFlash = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _confettiController.dispose();
    EmotionMonitorService.instance.onDistressDetected = null;
    EmotionMonitorService.instance.releaseCamera();
    TtsService.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.module.steps;
    final step = steps[_currentStep];
    final progress = (_currentStep + 1) / steps.length;

    return SensoryScaffold(
      title: widget.module.activityTitle,
      body: Stack(
        children: [
          // Wrong-tap red flash overlay
          if (_showWrongFlash)
            Positioned.fill(
              child: Container(
                color: Colors.red.withValues(alpha: 0.15),
              ).animate().fadeIn(duration: 100.ms).then().fadeOut(duration: 300.ms),
            ),
          
          _showEmotionCalming
              ? LearningCalmingPause(
                  emotion: _distressEmotion,
                  onResume: _resumeFromCalming,
                )
              : _showCalmingActivity
              ? _CalmingInterstitial(
                  onComplete: () {
                    setState(() => _showCalmingActivity = false);
                    _startStep();
                    _speakIntro();
                  },
                )
              : _showCelebration
              ? _CelebrationView(
                  message: widget.module.reinforcementPhrase,
                  starsEarned: _starsEarned,
                  totalStars: widget.module.totalStars,
                  emotionReport: _emotionReport,
                  onGoHome: () {
                    Navigator.of(context)
                        .popUntil((r) => r.settings.name == '/home');
                  },
                )
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _ProgressHeader(
                              progress: progress,
                              currentStep: _currentStep + 1,
                              totalSteps: steps.length,
                              starsEarned: _starsEarned,
                              totalStars: widget.module.totalStars,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const LiveEmotionIndicator(),
                        ],
                      ),
                      
                      const SizedBox(height: 6),
                      
                      // Timer + Score row
                      Row(
                        children: [
                          Expanded(
                            child: _TimerBar(
                              remainingSeconds: _remainingSeconds,
                              totalSeconds: step.durationSeconds > 0
                                  ? step.durationSeconds : 45,
                            ),
                          ),
                          if (_correctCount > 0 || _wrongCount > 0) ...[
                            const SizedBox(width: 12),
                            _ScoreBadge(correct: _correctCount, wrong: _wrongCount),
                          ],
                        ],
                      ),
                      
                      const SizedBox(height: 12),
                      
                      // Main activity area
                      Expanded(
                        child: _buildActivityWidget(step),
                      ),
                      
                      // Hint button
                      if (!_stepCompleted && step.hintText != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: TextButton.icon(
                            onPressed: _showHintDialog,
                            icon: const Icon(Icons.lightbulb_outline, color: AppColors.warning),
                            label: const Text('Need help?', 
                                style: TextStyle(color: AppColors.warning)),
                          ),
                        ),
                      
                      // Hint display
                      if (_showHint && step.hintText != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.warning),
                          ),
                          child: Row(
                            children: [
                              const Text('💡', style: TextStyle(fontSize: 22)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  step.hintText!,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ).animate().fadeIn().slideY(begin: 0.2),
                      
                      // "I did it" button for instruction steps
                      if (step.activityType == ActivityType.instruction && !_stepCompleted)
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _completeStep,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: const Text('I did it! ✓', style: TextStyle(fontSize: 20)),
                          ),
                        ),
                      
                      // Completed indicator
                      if (_stepCompleted)
                        Container(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                step.rewardEmoji ?? '⭐',
                                style: const TextStyle(fontSize: 36),
                              ).animate()
                                  .scale(curve: Curves.elasticOut)
                                  .then()
                                  .shake(),
                              const SizedBox(width: 12),
                              Column(
                                children: [
                                  const Text(
                                    'Great job!',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.success,
                                    ),
                                  ),
                                  if (_correctCount > 0)
                                    Text(
                                      '$_correctCount correct${_wrongCount > 0 ? ', $_wrongCount wrong' : ''}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
          
          // Confetti overlay
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                AppColors.primary,
                AppColors.secondary,
                AppColors.accent,
                AppColors.emotionHappy,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityWidget(ActivityStep step) {
    // Log for debugging
    debugPrint('[ActivityScreen] Building widget for step ${step.stepNumber}: '
        'type=${step.activityType} instruction="${step.instruction}" '
        'tapTargets=${step.tapTargets} targetCount=${step.targetCount} '
        'drawingPrompt=${step.drawingPrompt} matchPairs=${step.matchPairs}');
    
    switch (step.activityType) {
      case ActivityType.tapTarget:
        return _TapTargetActivity(
          step: step,
          tappedCorrect: _tappedCorrect,
          tappedWrong: _tappedWrong,
          onCorrectTap: (index) {
            setState(() {
              _tappedCorrect.add(index);
              _correctCount++;
            });
            TtsService.instance.speak('Yes!');
            // Check if all correct targets found
            final targets = step.tapTargets ?? [];
            final correctEmoji = _findCorrectEmoji(step);
            final totalCorrect = targets.asMap().entries
                .where((e) => e.value == correctEmoji)
                .length;
            if (_correctCount >= totalCorrect) {
              _completeStep();
            }
          },
          onWrongTap: (index) {
            setState(() {
              _tappedWrong.add(index);
              _wrongCount++;
            });
            _flashWrong();
            TtsService.instance.speak('That\'s not the right one. Try again!');
          },
        );
      
      case ActivityType.drawing:
        return _DrawingActivity(
          step: step,
          strokes: _drawingStrokes,
          currentStroke: _currentStroke,
          onDrawStart: (point) {
            setState(() {
              _currentStroke = [point];
            });
          },
          onDraw: (point) {
            setState(() {
              _currentStroke.add(point);
            });
          },
          onDrawEnd: () {
            setState(() {
              if (_currentStroke.isNotEmpty) {
                _drawingStrokes.add(List.from(_currentStroke));
                _currentStroke = [];
              }
            });
            // Check total points across all strokes
            final totalPoints = _drawingStrokes.fold<int>(
                0, (sum, stroke) => sum + stroke.length);
            if (totalPoints > 30) {
              _completeStep();
            }
          },
          onClear: () {
            setState(() {
              _drawingStrokes.clear();
              _currentStroke.clear();
            });
          },
          onSubmit: _completeStep,
        );
      
      case ActivityType.counting:
        return _CountingActivity(
          step: step,
          currentCount: _currentCount,
          countedIndices: _countedIndices,
          onTapItem: (index) {
            if (_countedIndices.contains(index)) return;
            setState(() {
              _currentCount++;
              _countedIndices.add(index);
              _correctCount = _currentCount;
            });
            TtsService.instance.speak('$_currentCount');
            if (_currentCount >= (step.targetCount ?? 5)) {
              Future.delayed(const Duration(milliseconds: 500), () {
                if (mounted) _completeStep();
              });
            }
          },
        );
      
      case ActivityType.matching:
        return _MatchingActivity(
          step: step,
          onCorrectMatch: () {
            setState(() => _correctCount++);
          },
          onWrongMatch: () {
            setState(() => _wrongCount++);
            _flashWrong();
            TtsService.instance.speak('Not a match. Try again!');
          },
          onComplete: _completeStep,
        );
      
      case ActivityType.instruction:
      default:
        return _InstructionActivity(step: step);
    }
  }

  /// Determines which emoji/item is the correct target based on the instruction.
  String _findCorrectEmoji(ActivityStep step) {
    final targets = step.tapTargets ?? [];
    if (targets.isEmpty) return '';
    
    // Parse the instruction to find what to tap
    final instruction = step.instruction.toLowerCase();
    
    // Map color words to emoji/ball colors
    final colorMap = {
      'yellow': '🟡', 'red': '🔴', 'blue': '🔵', 'green': '🟢',
      'orange': '🟠', 'purple': '🟣', 'white': '⚪', 'black': '⚫',
      'brown': '🟤',
    };
    
    // Check if instruction mentions a color
    for (final entry in colorMap.entries) {
      if (instruction.contains(entry.key)) {
        // Find matching emoji in targets
        if (targets.contains(entry.value)) return entry.value;
      }
    }
    
    // Check if instruction mentions a specific emoji that's in targets
    for (final t in targets) {
      if (instruction.contains(t)) return t;
    }
    
    // Fallback: count emoji occurrences — the one appearing most often
    // is likely the distractor; the one matching the instruction keyword
    // or appearing less is likely the target. Use first emoji as default.
    final freq = <String, int>{};
    for (final t in targets) {
      freq[t] = (freq[t] ?? 0) + 1;
    }
    // The target is usually the one mentioned first in the targets array
    return targets.first;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SCORE BADGE
// ═══════════════════════════════════════════════════════════════════════════

class _ScoreBadge extends StatelessWidget {
  final int correct;
  final int wrong;
  const _ScoreBadge({required this.correct, required this.wrong});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.backgroundCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryLight),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('✓ $correct', style: const TextStyle(
            fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.success)),
          if (wrong > 0) ...[
            const SizedBox(width: 6),
            Text('✗ $wrong', style: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.error)),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// PROGRESS HEADER
// ═══════════════════════════════════════════════════════════════════════════

class _ProgressHeader extends StatelessWidget {
  final double progress;
  final int currentStep;
  final int totalSteps;
  final int starsEarned;
  final int totalStars;

  const _ProgressHeader({
    required this.progress,
    required this.currentStep,
    required this.totalSteps,
    required this.starsEarned,
    required this.totalStars,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Step $currentStep of $totalSteps',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
            Row(
              children: List.generate(totalStars, (i) => Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Icon(
                  i < starsEarned ? Icons.star : Icons.star_border,
                  color: i < starsEarned ? Colors.amber : AppColors.textMuted,
                  size: 24,
                ),
              )),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: AppColors.primaryLight,
            color: AppColors.primary,
            minHeight: 10,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// TIMER BAR
// ═══════════════════════════════════════════════════════════════════════════

class _TimerBar extends StatelessWidget {
  final int remainingSeconds;
  final int totalSeconds;

  const _TimerBar({
    required this.remainingSeconds,
    required this.totalSeconds,
  });

  @override
  Widget build(BuildContext context) {
    final progress = totalSeconds > 0 ? remainingSeconds / totalSeconds : 0.0;
    final isLow = remainingSeconds <= 10;
    
    return Row(
      children: [
        Icon(
          Icons.timer,
          size: 18,
          color: isLow ? AppColors.error : AppColors.textSecondary,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.backgroundSoft,
              color: isLow ? AppColors.error : AppColors.secondary,
              minHeight: 6,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '${remainingSeconds}s',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: isLow ? AppColors.error : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// INSTRUCTION ACTIVITY (read-only step)
// ═══════════════════════════════════════════════════════════════════════════

class _InstructionActivity extends StatelessWidget {
  final ActivityStep step;

  const _InstructionActivity({required this.step});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.backgroundCard,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.15),
            blurRadius: 24,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(step.emoji, style: const TextStyle(fontSize: 100))
              .animate()
              .scale(begin: const Offset(0.5, 0.5), curve: Curves.elasticOut, duration: 600.ms),
          const SizedBox(height: 24),
          Text(
            step.instruction,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(duration: 300.ms),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// TAP TARGET ACTIVITY — coloured balls / emojis on screen
// ═══════════════════════════════════════════════════════════════════════════

class _TapTargetActivity extends StatelessWidget {
  final ActivityStep step;
  final Set<int> tappedCorrect;
  final Set<int> tappedWrong;
  final Function(int) onCorrectTap;
  final Function(int) onWrongTap;

  const _TapTargetActivity({
    required this.step,
    required this.tappedCorrect,
    required this.tappedWrong,
    required this.onCorrectTap,
    required this.onWrongTap,
  });

  /// Build a grid of colorful balls from the instruction.
  /// If tap_targets has emojis like 🟡🔴🔵, use them directly.
  /// Otherwise, generate colored circle widgets from instruction keywords.
  List<_BallItem> _buildBalls() {
    final targets = step.tapTargets ?? [];
    final instruction = step.instruction.toLowerCase();

    // Determine the correct emoji/color from instruction
    final colorMap = <String, Color>{
      '🟡': Colors.yellow, '🔴': Colors.red, '🔵': Colors.blue,
      '🟢': Colors.green, '🟠': Colors.orange, '🟣': Colors.purple,
      '⚪': Colors.white, '⚫': Colors.black, '🟤': Colors.brown,
    };

    // Determine correct target
    String correctTarget = targets.isNotEmpty ? targets.first : '🟡';
    final nameToEmoji = {
      'yellow': '🟡', 'red': '🔴', 'blue': '🔵', 'green': '🟢',
      'orange': '🟠', 'purple': '🟣', 'white': '⚪', 'black': '⚫',
      'brown': '🟤',
    };
    for (final entry in nameToEmoji.entries) {
      if (instruction.contains(entry.key) && targets.contains(entry.value)) {
        correctTarget = entry.value;
        break;
      }
    }

    // If targets list is provided, use it (shuffled)
    if (targets.isNotEmpty) {
      final shuffled = List<String>.from(targets);
      final rng = Random(42); // deterministic for same step
      shuffled.shuffle(rng);
      return shuffled.asMap().entries.map((e) {
        final isCorrect = e.value == correctTarget;
        final color = colorMap[e.value] ?? Colors.grey;
        return _BallItem(
          index: e.key,
          emoji: e.value,
          color: color,
          isCorrectTarget: isCorrect,
          useColorBall: colorMap.containsKey(e.value),
        );
      }).toList();
    }

    // Fallback: generate 9 coloured balls
    final colors = [
      _BallItem(index: 0, emoji: '🟡', color: Colors.yellow, isCorrectTarget: true, useColorBall: true),
      _BallItem(index: 1, emoji: '🔴', color: Colors.red, isCorrectTarget: false, useColorBall: true),
      _BallItem(index: 2, emoji: '🔵', color: Colors.blue, isCorrectTarget: false, useColorBall: true),
      _BallItem(index: 3, emoji: '🟡', color: Colors.yellow, isCorrectTarget: true, useColorBall: true),
      _BallItem(index: 4, emoji: '🟢', color: Colors.green, isCorrectTarget: false, useColorBall: true),
      _BallItem(index: 5, emoji: '🔴', color: Colors.red, isCorrectTarget: false, useColorBall: true),
      _BallItem(index: 6, emoji: '🟡', color: Colors.yellow, isCorrectTarget: true, useColorBall: true),
      _BallItem(index: 7, emoji: '🟣', color: Colors.purple, isCorrectTarget: false, useColorBall: true),
      _BallItem(index: 8, emoji: '🔵', color: Colors.blue, isCorrectTarget: false, useColorBall: true),
    ];
    colors.shuffle(Random(42));
    return colors;
  }

  @override
  Widget build(BuildContext context) {
    final balls = _buildBalls();
    final correctTotal = balls.where((b) => b.isCorrectTarget).length;
    final found = tappedCorrect.length;

    return Column(
      children: [
        // Instruction card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.backgroundCard,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Text(step.emoji, style: const TextStyle(fontSize: 44)),
              const SizedBox(height: 6),
              Text(
                step.instruction,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Found $found of $correctTotal',
                style: const TextStyle(fontSize: 15, color: AppColors.primary,
                  fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Grid of balls
        Expanded(
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: balls.length <= 6 ? 3 : (balls.length <= 9 ? 3 : 4),
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
            ),
            itemCount: balls.length,
            itemBuilder: (ctx, i) {
              final ball = balls[i];
              final isCorrectlyTapped = tappedCorrect.contains(i);
              final isWronglyTapped = tappedWrong.contains(i);
              final isDisabled = isCorrectlyTapped || isWronglyTapped;
              
              return GestureDetector(
                onTap: isDisabled ? null : () {
                  if (ball.isCorrectTarget) {
                    onCorrectTap(i);
                  } else {
                    onWrongTap(i);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCorrectlyTapped
                        ? AppColors.success.withValues(alpha: 0.25)
                        : isWronglyTapped
                            ? AppColors.error.withValues(alpha: 0.15)
                            : Colors.transparent,
                    border: Border.all(
                      color: isCorrectlyTapped
                          ? AppColors.success
                          : isWronglyTapped
                              ? AppColors.error
                              : Colors.transparent,
                      width: 3,
                    ),
                  ),
                  child: Center(
                    child: ball.useColorBall
                        ? _ColorBallWidget(
                            color: ball.color,
                            size: 64,
                            dimmed: isWronglyTapped,
                            checked: isCorrectlyTapped,
                          )
                        : Text(
                            ball.emoji,
                            style: TextStyle(
                              fontSize: 52,
                              color: isWronglyTapped
                                  ? Colors.grey.withValues(alpha: 0.5)
                                  : null,
                            ),
                          ),
                  ),
                ),
              ).animate(delay: (i * 80).ms)
                  .scale(begin: const Offset(0, 0), curve: Curves.elasticOut, duration: 500.ms);
            },
          ),
        ),
      ],
    );
  }
}

class _BallItem {
  final int index;
  final String emoji;
  final Color color;
  final bool isCorrectTarget;
  final bool useColorBall;
  
  const _BallItem({
    required this.index,
    required this.emoji,
    required this.color,
    required this.isCorrectTarget,
    required this.useColorBall,
  });
}

/// A painted colored circle (ball) widget — more engaging than plain emojis
class _ColorBallWidget extends StatelessWidget {
  final Color color;
  final double size;
  final bool dimmed;
  final bool checked;
  
  const _ColorBallWidget({
    required this.color,
    this.size = 64,
    this.dimmed = false,
    this.checked = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                dimmed ? Colors.grey.shade400 : Color.lerp(color, Colors.white, 0.4)!,
                dimmed ? Colors.grey : color,
                dimmed ? Colors.grey.shade700 : Color.lerp(color, Colors.black, 0.2)!,
              ],
              stops: const [0.0, 0.5, 1.0],
              center: const Alignment(-0.3, -0.3),
            ),
            boxShadow: [
              BoxShadow(
                color: (dimmed ? Colors.grey : color).withValues(alpha: 0.4),
                blurRadius: 8,
                offset: const Offset(2, 4),
              ),
            ],
          ),
        ),
        // Highlight shine
        Positioned(
          top: size * 0.12,
          left: size * 0.2,
          child: Container(
            width: size * 0.22,
            height: size * 0.16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: dimmed ? 0.15 : 0.45),
            ),
          ),
        ),
        // Checkmark on correct
        if (checked)
          Icon(Icons.check, color: Colors.white, size: size * 0.5),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// DRAWING ACTIVITY — finger drawing canvas
// ═══════════════════════════════════════════════════════════════════════════

class _DrawingActivity extends StatelessWidget {
  final ActivityStep step;
  final List<List<Offset>> strokes;
  final List<Offset> currentStroke;
  final Function(Offset) onDrawStart;
  final Function(Offset) onDraw;
  final VoidCallback onDrawEnd;
  final VoidCallback onClear;
  final VoidCallback onSubmit;

  const _DrawingActivity({
    required this.step,
    required this.strokes,
    required this.currentStroke,
    required this.onDrawStart,
    required this.onDraw,
    required this.onDrawEnd,
    required this.onClear,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final totalPoints = strokes.fold<int>(0, (sum, s) => sum + s.length) 
        + currentStroke.length;
    
    return Column(
      children: [
        // Instruction
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.backgroundCard,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Text(step.emoji, style: const TextStyle(fontSize: 36)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.instruction,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    if (step.drawingPrompt != null)
                      Text(
                        'Draw: ${step.drawingPrompt}',
                        style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Canvas
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.primary, width: 3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(21),
              child: GestureDetector(
                onPanStart: (d) => onDrawStart(d.localPosition),
                onPanUpdate: (d) => onDraw(d.localPosition),
                onPanEnd: (_) => onDrawEnd(),
                child: CustomPaint(
                  painter: _MultiStrokePainter(strokes, currentStroke),
                  size: Size.infinite,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Buttons row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Clear button
            OutlinedButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.delete_outline, size: 20),
              label: const Text('Clear'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            // Done button
            ElevatedButton.icon(
              onPressed: totalPoints > 10 ? onSubmit : null,
              icon: const Icon(Icons.check, size: 20),
              label: const Text('Done!'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                disabledBackgroundColor: Colors.grey.shade300,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MultiStrokePainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final List<Offset> currentStroke;
  _MultiStrokePainter(this.strokes, this.currentStroke);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Draw completed strokes
    for (final stroke in strokes) {
      if (stroke.length < 2) continue;
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (int i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, paint);
    }
    
    // Draw current active stroke
    if (currentStroke.length >= 2) {
      final path = Path()..moveTo(currentStroke.first.dx, currentStroke.first.dy);
      for (int i = 1; i < currentStroke.length; i++) {
        path.lineTo(currentStroke[i].dx, currentStroke[i].dy);
      }
      canvas.drawPath(path, paint..color = AppColors.secondary);
    }
  }

  @override
  bool shouldRepaint(covariant _MultiStrokePainter oldDelegate) => true;
}

// ═══════════════════════════════════════════════════════════════════════════
// COUNTING ACTIVITY — tap items one by one to count
// ═══════════════════════════════════════════════════════════════════════════

class _CountingActivity extends StatelessWidget {
  final ActivityStep step;
  final int currentCount;
  final Set<int> countedIndices;
  final Function(int) onTapItem;

  const _CountingActivity({
    required this.step,
    required this.currentCount,
    required this.countedIndices,
    required this.onTapItem,
  });

  @override
  Widget build(BuildContext context) {
    final targetCount = step.targetCount ?? 5;
    
    // Scatter positions (pre-determined for consistency)
    final rng = Random(step.stepNumber * 7);
    final positions = List.generate(targetCount, (_) {
      return Offset(
        0.08 + rng.nextDouble() * 0.72,  // 8% - 80% of width
        0.05 + rng.nextDouble() * 0.70,   // 5% - 75% of height
      );
    });

    return Column(
      children: [
        // Instruction + big counter
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.backgroundCard,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.instruction,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Tap each one to count!',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ),
              // Big counter circle
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    '$currentCount',
                    style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Scattered items area
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  // Background with light grid
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.backgroundSoft,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.primaryLight, width: 2),
                    ),
                  ),
                  // Scattered items
                  ...List.generate(targetCount, (i) {
                    final pos = positions[i];
                    final isCounted = countedIndices.contains(i);
                    final itemSize = 72.0;
                    
                    return Positioned(
                      left: pos.dx * (constraints.maxWidth - itemSize),
                      top: pos.dy * (constraints.maxHeight - itemSize),
                      child: GestureDetector(
                        onTap: isCounted ? null : () => onTapItem(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: itemSize,
                          height: itemSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isCounted 
                                ? AppColors.success.withValues(alpha: 0.2)
                                : AppColors.backgroundCard,
                            border: Border.all(
                              color: isCounted ? AppColors.success : AppColors.primaryLight,
                              width: 3,
                            ),
                            boxShadow: isCounted ? [] : [
                              BoxShadow(
                                color: AppColors.shadow,
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Center(
                            child: isCounted
                                ? Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Text(step.emoji, style: const TextStyle(fontSize: 32)),
                                      Container(
                                        width: 28,
                                        height: 28,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.success,
                                        ),
                                        child: Center(
                                          child: Text(
                                            '${countedIndices.toList().indexOf(i) + 1}',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : Text(step.emoji, style: const TextStyle(fontSize: 38)),
                          ),
                        ),
                      ).animate(delay: (i * 120).ms)
                          .scale(begin: const Offset(0, 0), curve: Curves.elasticOut, duration: 600.ms),
                    );
                  }),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        // Progress text
        Text(
          '$currentCount of $targetCount counted',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// MATCHING (MEMORY) ACTIVITY — flip cards to find pairs
// ═══════════════════════════════════════════════════════════════════════════

class _MatchingActivity extends StatefulWidget {
  final ActivityStep step;
  final VoidCallback onCorrectMatch;
  final VoidCallback onWrongMatch;
  final VoidCallback onComplete;

  const _MatchingActivity({
    required this.step,
    required this.onCorrectMatch,
    required this.onWrongMatch,
    required this.onComplete,
  });

  @override
  State<_MatchingActivity> createState() => _MatchingActivityState();
}

class _MatchingActivityState extends State<_MatchingActivity> {
  int? _firstIndex;
  int? _secondIndex;
  final Set<int> _matchedIndices = {};
  bool _busy = false; // prevent tapping during flip-back delay
  late List<String> _shuffledPairs;

  @override
  void initState() {
    super.initState();
    final raw = widget.step.matchPairs ?? ['🍎', '🍎', '🍌', '🍌', '🍇', '🍇'];
    _shuffledPairs = List.from(raw);
    _shuffledPairs.shuffle(Random(widget.step.stepNumber * 13));
  }

  void _onTap(int index) {
    if (_busy) return;
    if (_matchedIndices.contains(index)) return;
    if (_firstIndex == index) return;

    setState(() {
      if (_firstIndex == null) {
        _firstIndex = index;
        TtsService.instance.speak(_shuffledPairs[index]);
      } else {
        _secondIndex = index;
        _busy = true;
        
        // Check match after brief delay
        Future.delayed(const Duration(milliseconds: 600), () {
          if (!mounted) return;
          if (_shuffledPairs[_firstIndex!] == _shuffledPairs[_secondIndex!]) {
            // Match!
            setState(() {
              _matchedIndices.add(_firstIndex!);
              _matchedIndices.add(_secondIndex!);
              _firstIndex = null;
              _secondIndex = null;
              _busy = false;
            });
            widget.onCorrectMatch();
            TtsService.instance.speak('Match!');
            
            if (_matchedIndices.length == _shuffledPairs.length) {
              Future.delayed(const Duration(milliseconds: 400), widget.onComplete);
            }
          } else {
            // No match
            widget.onWrongMatch();
            setState(() {
              _firstIndex = null;
              _secondIndex = null;
              _busy = false;
            });
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pairs = _shuffledPairs;
    final matchesFound = _matchedIndices.length ~/ 2;
    final totalPairs = pairs.length ~/ 2;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.backgroundCard,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Text(widget.step.emoji, style: const TextStyle(fontSize: 36)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.step.instruction,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                '$matchesFound/$totalPairs',
                style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: pairs.length <= 6 ? 3 : 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemCount: pairs.length,
            itemBuilder: (ctx, i) {
              final isMatched = _matchedIndices.contains(i);
              final isRevealed = i == _firstIndex || i == _secondIndex || isMatched;
              
              return GestureDetector(
                onTap: isRevealed ? null : () => _onTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  decoration: BoxDecoration(
                    color: isMatched 
                        ? AppColors.success.withValues(alpha: 0.2)
                        : isRevealed 
                            ? AppColors.primary.withValues(alpha: 0.15)
                            : AppColors.backgroundCard,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isMatched 
                          ? AppColors.success 
                          : isRevealed 
                              ? AppColors.primary
                              : AppColors.primaryLight,
                      width: 3,
                    ),
                    boxShadow: isMatched ? [] : [
                      BoxShadow(
                        color: AppColors.shadow,
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: isRevealed
                          ? Text(
                              pairs[i],
                              key: ValueKey('revealed-$i'),
                              style: TextStyle(
                                fontSize: 42,
                                color: isMatched ? null : Colors.black,
                              ),
                            )
                          : const Text(
                              '❓',
                              key: ValueKey('hidden'),
                              style: TextStyle(fontSize: 38),
                            ),
                    ),
                  ),
                ),
              ).animate(delay: (i * 60).ms)
                  .scale(begin: const Offset(0.8, 0.8), curve: Curves.easeOut, duration: 300.ms);
            },
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CELEBRATION VIEW
// ═══════════════════════════════════════════════════════════════════════════

class _CelebrationView extends StatelessWidget {
  final String message;
  final int starsEarned;
  final int totalStars;
  final EmotionSessionReport? emotionReport;
  final VoidCallback onGoHome;
  
  const _CelebrationView({
    required this.message,
    required this.starsEarned,
    required this.totalStars,
    required this.onGoHome,
    this.emotionReport,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        children: [
          const Text('🎉', style: TextStyle(fontSize: 100))
              .animate()
              .scale(curve: Curves.elasticOut, duration: 800.ms)
              .then()
              .shake(),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(totalStars, (i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Icon(
                i < starsEarned ? Icons.star : Icons.star_border,
                color: i < starsEarned ? Colors.amber : AppColors.textMuted,
                size: 40,
              ).animate(delay: (i * 200).ms)
                  .scale(curve: Curves.elasticOut),
            )),
          ),
          const SizedBox(height: 24),
          Text(
            'You earned $starsEarned stars!',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ).animate().fadeIn(delay: 600.ms),
          const SizedBox(height: 16),
          Text(
            message,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 800.ms),

          // Emotion session report
          if (emotionReport != null && emotionReport!.snapshots.isNotEmpty) ...[
            const SizedBox(height: 28),
            EmotionSessionReportCard(report: emotionReport!)
                .animate()
                .fadeIn(delay: 1000.ms)
                .slideY(begin: 0.15),
          ],

          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: onGoHome,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text('Go Home 🏠', style: TextStyle(fontSize: 20)),
            ),
          ).animate().fadeIn(delay: 1200.ms),
        ],
      ),
    );
  }
}

/// Brief calming micro-activity shown before learning when the child
/// appears stressed / overwhelmed (determined by [BehavioralAdaptationService]).
class _CalmingInterstitial extends StatefulWidget {
  final VoidCallback onComplete;
  const _CalmingInterstitial({required this.onComplete});

  @override
  State<_CalmingInterstitial> createState() => _CalmingInterstitialState();
}

class _CalmingInterstitialState extends State<_CalmingInterstitial>
    with SingleTickerProviderStateMixin {
  int _breathPhase = 0; // 0 = breathe in, 1 = hold, 2 = breathe out
  int _rounds = 0;
  static const _maxRounds = 3;
  late AnimationController _breathController;

  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _startBreathCycle();
  }

  void _startBreathCycle() {
    // Phase 0: Breathe in (4s scale up)
    setState(() => _breathPhase = 0);
    _breathController.forward(from: 0).then((_) {
      if (!mounted) return;
      // Phase 1: Hold (2s)
      setState(() => _breathPhase = 1);
      Future.delayed(const Duration(seconds: 2), () {
        if (!mounted) return;
        // Phase 2: Breathe out (4s scale down)
        setState(() => _breathPhase = 2);
        _breathController.reverse().then((_) {
          if (!mounted) return;
          _rounds++;
          if (_rounds < _maxRounds) {
            _startBreathCycle();
          } else {
            // Calming done
            TtsService.instance.speak('Great job relaxing! Let\'s begin.');
            Future.delayed(const Duration(seconds: 1), () {
              if (mounted) widget.onComplete();
            });
          }
        });
      });
    });
  }

  @override
  void dispose() {
    _breathController.dispose();
    super.dispose();
  }

  String get _label {
    switch (_breathPhase) {
      case 0:
        return 'Breathe in... 🌬️';
      case 1:
        return 'Hold... 💛';
      case 2:
        return 'Breathe out... 😌';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Let\'s relax first 🧘',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Take a few deep breaths with me',
              style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 40),
            // Breathing circle
            AnimatedBuilder(
              animation: _breathController,
              builder: (_, __) {
                final scale = 0.5 + (_breathController.value * 0.5);
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 160,
                    height: 160,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.accentPurple.withValues(alpha: 0.15),
                      border: Border.all(
                        color: AppColors.accentPurple.withValues(alpha: 0.5),
                        width: 3,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '${_rounds + 1}/$_maxRounds',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppColors.accentPurple,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 32),
            Text(
              _label,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ).animate().fadeIn(duration: 300.ms),
            const SizedBox(height: 48),
            TextButton(
              onPressed: widget.onComplete,
              child: const Text(
                'Skip →',
                style: TextStyle(color: AppColors.textMuted, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
