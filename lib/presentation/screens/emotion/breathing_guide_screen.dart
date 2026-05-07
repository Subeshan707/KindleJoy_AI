import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:autism_ai/core/config/theme.dart';
import 'package:autism_ai/widgets/shared_widgets.dart';
import 'package:autism_ai/presentation/providers/emotion_provider.dart';
import 'package:autism_ai/core/services/tts_service.dart';

class BreathingGuideScreen extends ConsumerStatefulWidget {
  const BreathingGuideScreen({super.key});

  @override
  ConsumerState<BreathingGuideScreen> createState() =>
      _BreathingGuideScreenState();
}

class _BreathingGuideScreenState extends ConsumerState<BreathingGuideScreen>
    with TickerProviderStateMixin {
  late AnimationController _breathCtrl;
  late Animation<double> _breathAnim;
  bool _breathingDone = false;
  int _breathPhase = 0; // 0=inhale, 1=hold, 2=exhale

  static const _phaseLabels = ['Breathe In... 🌬️', 'Hold...', 'Breathe Out... 😮‍💨'];
  static const _phaseDurations = [4000, 2000, 4000];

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
    _speakIntro();
  }

  void _speakIntro() async {
    final response = ref.read(emotionRegulationProvider).valueOrNull;
    if (response != null && response.calmingSteps.isNotEmpty) {
      await TtsService.instance
          .speak("Let's breathe together. ${response.calmingSteps.first}");
    }
  }

  void _startBreathing() async {
    for (int phase = 0; phase < 3 && mounted; phase++) {
      setState(() => _breathPhase = phase);
      _breathCtrl.duration = Duration(milliseconds: _phaseDurations[phase]);
      if (phase == 0) {
        await _breathCtrl.forward();
      } else if (phase == 2) {
        await _breathCtrl.reverse();
      } else {
        await Future.delayed(Duration(milliseconds: _phaseDurations[phase]));
      }
    }
    if (mounted) setState(() => _breathingDone = true);
  }

  @override
  void dispose() {
    _breathCtrl.dispose();
    TtsService.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final regulationState = ref.watch(emotionRegulationProvider);
    final response = regulationState.valueOrNull;

    return SensoryScaffold(
      title: 'Let\'s Calm Down 💙',
      body: regulationState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Animated breathing circle
                  Center(
                    child: AnimatedBuilder(
                      animation: _breathAnim,
                      builder: (ctx, _) => Container(
                        width: 220 * _breathAnim.value,
                        height: 220 * _breathAnim.value,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.primary.withValues(alpha: 0.5),
                              AppColors.primaryLight.withValues(alpha: 0.2),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.25),
                              blurRadius: 40 * _breathAnim.value,
                              spreadRadius: 10 * _breathAnim.value,
                            )
                          ],
                        ),
                        child: Center(
                          child: Text(
                            _breathingDone
                                ? '💙'
                                : _phaseLabels[_breathPhase],
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 36),

                  if (response != null) ...[
                    Text('Steps to feel better',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 16),
                    ...response.calmingSteps.asMap().entries.map((e) {
                      final i = e.key;
                      final step = e.value;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                              color: AppColors.primaryLight, width: 1.5),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text('${i + 1}',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700)),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(step,
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500)),
                            ),
                          ],
                        ),
                      )
                          .animate()
                          .fadeIn(delay: (i * 300 + 400).ms)
                          .slideX(begin: 0.15);
                    }),

                    const SizedBox(height: 24),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.secondary, AppColors.primary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.2),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          )
                        ],
                      ),
                      child: Column(
                        children: [
                          const Text('💬', style: TextStyle(fontSize: 32)),
                          const SizedBox(height: 8),
                          Text(
                            response.positiveReinforcement,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 1200.ms).scale(
                        begin: const Offset(0.9, 0.9)),
                  ],

                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton(
                      onPressed: () {
                        ref
                            .read(emotionRegulationProvider.notifier)
                            .reset();
                        Navigator.of(context)
                            .popUntil((r) => r.settings.name == '/home');
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success),
                      child: const Text('I feel better now 😊'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
