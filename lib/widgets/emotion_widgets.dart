import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:autism_ai/core/config/theme.dart';
import 'package:autism_ai/core/services/emotion_monitor_service.dart';
import 'package:autism_ai/core/services/tts_service.dart';

// ═══════════════════════════════════════════════════════════════════════════
// 1) LIVE EMOTION INDICATOR — small pill shown during learning activities
// ═══════════════════════════════════════════════════════════════════════════

/// Compact live emotion pill that sits in the activity screen header.
/// Shows the currently detected emotion with a pulsing glow when scanning.
class LiveEmotionIndicator extends StatefulWidget {
  const LiveEmotionIndicator({super.key});

  @override
  State<LiveEmotionIndicator> createState() => _LiveEmotionIndicatorState();
}

class _LiveEmotionIndicatorState extends State<LiveEmotionIndicator> {
  String _emotion = 'neutral';
  double _confidence = 0.0;

  @override
  void initState() {
    super.initState();
    _emotion = EmotionMonitorService.instance.currentEmotion;
    _confidence = EmotionMonitorService.instance.confidence;
    EmotionMonitorService.instance.addListener(_onEmotionChange);
  }

  @override
  void dispose() {
    EmotionMonitorService.instance.removeListener(_onEmotionChange);
    super.dispose();
  }

  void _onEmotionChange() {
    if (!mounted) return;
    setState(() {
      _emotion = EmotionMonitorService.instance.currentEmotion;
      _confidence = EmotionMonitorService.instance.confidence;
    });
  }

  @override
  Widget build(BuildContext context) {
    final color = _emotionColor(_emotion);
    final emoji = _emotionEmoji(_emotion);
    final isActive = EmotionMonitorService.instance.sessionActive;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1.5),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.2),
                  blurRadius: 8,
                  spreadRadius: 1,
                )
              ]
            : [],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 4),
          // Pulsing dot when actively scanning
          if (isActive)
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
              ),
            ).animate(onPlay: (c) => c.repeat()).fadeIn().then().fadeOut(),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 2) CALMING PAUSE — full-screen gentle overlay during learning
// ═══════════════════════════════════════════════════════════════════════════

/// Auto-shown when the emotion monitor detects distress during learning.
/// Shows breathing animation + calming steps, then returns to the activity.
class LearningCalmingPause extends StatefulWidget {
  final String emotion;
  final VoidCallback onResume;

  const LearningCalmingPause({
    super.key,
    required this.emotion,
    required this.onResume,
  });

  @override
  State<LearningCalmingPause> createState() => _LearningCalmingPauseState();
}

class _LearningCalmingPauseState extends State<LearningCalmingPause>
    with SingleTickerProviderStateMixin {
  late AnimationController _breathCtrl;
  late Animation<double> _breathAnim;
  int _breathPhase = 0;
  bool _breathingDone = false;
  int _cycleCount = 0;

  static const _phaseLabels = [
    'Breathe In... 🌬️',
    'Hold...',
    'Breathe Out... 😮‍💨',
  ];

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    );
    _breathAnim = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _breathCtrl, curve: Curves.easeInOut),
    );
    _startBreathing();
    TtsService.instance.speak(
      "I can see you're feeling ${widget.emotion}. Let's take a break and breathe together.",
    );
  }

  void _startBreathing() async {
    while (_cycleCount < 2 && mounted) {
      for (int phase = 0; phase < 3 && mounted; phase++) {
        setState(() => _breathPhase = phase);
        _breathCtrl.duration =
            Duration(milliseconds: phase == 1 ? 2000 : 4000);
        if (phase == 0) {
          await _breathCtrl.forward();
        } else if (phase == 2) {
          await _breathCtrl.reverse();
        } else {
          await Future.delayed(const Duration(milliseconds: 2000));
        }
      }
      _cycleCount++;
    }
    if (mounted) {
      setState(() => _breathingDone = true);
      TtsService.instance.speak('Great job! Ready to continue learning?');
    }
  }

  @override
  void dispose() {
    _breathCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = _emotionColor(widget.emotion);

    return Container(
      color: Colors.white.withValues(alpha: 0.95),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Let's Take a Break 💙",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ).animate().fadeIn(duration: 400.ms),

                const SizedBox(height: 28),

                // Breathing circle
                AnimatedBuilder(
                  animation: _breathAnim,
                  builder: (ctx, _) => Container(
                    width: 180 * _breathAnim.value,
                    height: 180 * _breathAnim.value,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          color.withValues(alpha: 0.5),
                          color.withValues(alpha: 0.15),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.2),
                          blurRadius: 30 * _breathAnim.value,
                          spreadRadius: 8 * _breathAnim.value,
                        )
                      ],
                    ),
                    child: Center(
                      child: Text(
                        _breathingDone
                            ? '💙 Ready!'
                            : _phaseLabels[_breathPhase],
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // Calming tips
                ..._calmingTips(widget.emotion).asMap().entries.map((e) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${e.key + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            e.value,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                      .animate()
                      .fadeIn(delay: (e.key * 300 + 600).ms)
                      .slideX(begin: 0.1);
                }),

                const SizedBox(height: 24),

                if (_breathingDone)
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: widget.onResume,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'I feel better! Let\'s continue 😊',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ).animate().fadeIn().scale(begin: const Offset(0.9, 0.9)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 3) SESSION EMOTION REPORT — shown at activity completion
// ═══════════════════════════════════════════════════════════════════════════

/// Widget that displays the emotion report after a learning session ends.
class EmotionSessionReportCard extends StatelessWidget {
  final EmotionSessionReport report;

  const EmotionSessionReportCard({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final duration = report.sessionEnd.difference(report.sessionStart);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _emotionColor(report.dominantEmotion).withValues(alpha: 0.12),
            Colors.white,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _emotionColor(report.dominantEmotion).withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Row(
            children: [
              const Text('📊', style: TextStyle(fontSize: 28)),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Emotion Report',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${minutes}m ${seconds}s session',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                report.summaryEmoji,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Emotion timeline badges
          if (report.uniqueEmotions.isNotEmpty) ...[
            const Text(
              'Emotions detected:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: report.uniqueEmotions.map((e) {
                final count =
                    report.snapshots.where((s) => s.emotion == e).length;
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _emotionColor(e).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _emotionColor(e).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_emotionEmoji(e),
                          style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 4),
                      Text(
                        '$count×',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _emotionColor(e),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],

          const SizedBox(height: 14),

          // Progress bars
          _ReportBar(
            label: 'Positive',
            value: report.positivePercent,
            color: const Color(0xFF4CAF50),
            emoji: '😊',
          ),
          const SizedBox(height: 6),
          _ReportBar(
            label: 'Distress',
            value: report.distressPercent,
            color: const Color(0xFFEF5350),
            emoji: '😟',
          ),

          if (report.calmingInterventions > 0) ...[
            const SizedBox(height: 12),
            Text(
              '🧘 ${report.calmingInterventions} calming break${report.calmingInterventions > 1 ? 's' : ''} taken',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReportBar extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final String emoji;

  const _ReportBar({
    required this.label,
    required this.value,
    required this.color,
    required this.emoji,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 14)),
        const SizedBox(width: 6),
        SizedBox(
          width: 55,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: value.clamp(0.0, 1.0),
              backgroundColor: color.withValues(alpha: 0.12),
              color: color,
              minHeight: 10,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${(value * 100).round()}%',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// HELPERS
// ═══════════════════════════════════════════════════════════════════════════

String _emotionEmoji(String emotion) => switch (emotion) {
      'happy' => '😊',
      'sad' => '😢',
      'angry' => '😠',
      'scared' => '😨',
      'tired' => '😴',
      'overwhelmed' => '😵',
      'excited' => '🤩',
      'calm' => '😌',
      'neutral' => '😐',
      _ => '🙂',
    };

Color _emotionColor(String emotion) => switch (emotion) {
      'happy' => const Color(0xFF4CAF50),
      'sad' => const Color(0xFF42A5F5),
      'angry' => const Color(0xFFEF5350),
      'scared' => const Color(0xFFAB47BC),
      'tired' => const Color(0xFF78909C),
      'overwhelmed' => const Color(0xFFFF7043),
      'excited' => const Color(0xFFFFB300),
      'calm' => const Color(0xFF26A69A),
      _ => AppColors.primary,
    };

List<String> _calmingTips(String emotion) => switch (emotion) {
      'angry' => [
          'Take 3 deep breaths with me',
          'Squeeze your hands tight, then let go',
          'Think of your happy place',
        ],
      'scared' => [
          'You are safe here',
          'Hold something soft and warm',
          'Count to five with me: 1, 2, 3, 4, 5',
        ],
      'overwhelmed' => [
          "Let's slow down",
          'Close your eyes for a moment',
          'Listen to one quiet sound',
        ],
      'sad' => [
          "It's okay to feel sad",
          'Take a deep breath',
          'Think of something that makes you smile',
        ],
      _ => [
          'Take a deep breath',
          'Squeeze something soft',
          'Count to five slowly',
        ],
    };
