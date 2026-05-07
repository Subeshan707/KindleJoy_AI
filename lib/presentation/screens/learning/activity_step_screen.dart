import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:autism_ai/core/config/theme.dart';
import 'package:autism_ai/widgets/shared_widgets.dart';
import 'package:autism_ai/presentation/providers/learning_provider.dart';
import 'package:autism_ai/data/models/learning_module.dart';

class ActivityStepScreen extends ConsumerStatefulWidget {
  final LearningModule module;
  const ActivityStepScreen({super.key, required this.module});

  @override
  ConsumerState<ActivityStepScreen> createState() => _ActivityStepScreenState();
}

class _ActivityStepScreenState extends ConsumerState<ActivityStepScreen> {
  int _currentStep = 0;
  bool _showCelebration = false;

  void _nextStep() {
    final notifier = ref.read(learningModuleProvider.notifier);
    notifier.markStepCompleted(widget.module.activityTitle, _currentStep + 1);

    if (_currentStep < widget.module.steps.length - 1) {
      setState(() => _currentStep++);
    } else {
      _completeActivity();
    }
  }

  void _completeActivity() async {
    setState(() => _showCelebration = true);
    await ref.read(learningModuleProvider.notifier).markActivityCompleted(true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      Navigator.of(context).popUntil((r) => r.settings.name == '/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.module.steps;
    final step = steps[_currentStep];
    final progress = (_currentStep + 1) / steps.length;

    return SensoryScaffold(
      title: widget.module.activityTitle,
      body: _showCelebration
          ? _CelebrationView(message: widget.module.reinforcementPhrase)
          : Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: AppColors.primaryLight,
                      color: AppColors.primary,
                      minHeight: 10,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Step ${_currentStep + 1} of ${steps.length}',
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 14),
                  ),

                  const Spacer(),

                  Container(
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
                      children: [
                        Text(step.emoji, style: const TextStyle(fontSize: 80))
                            .animate(key: ValueKey(_currentStep))
                            .scale(
                                begin: const Offset(0.5, 0.5),
                                curve: Curves.elasticOut,
                                duration: 600.ms),
                        const SizedBox(height: 24),
                        Text(
                          step.instruction,
                          style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary),
                          textAlign: TextAlign.center,
                        ).animate(key: ValueKey('text_$_currentStep'))
                            .fadeIn(duration: 300.ms),
                      ],
                    ),
                  ),

                  const Spacer(),

                  SizedBox(
                    width: double.infinity,
                    height: 70,
                    child: ElevatedButton(
                      onPressed: _nextStep,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _currentStep == steps.length - 1
                            ? AppColors.success
                            : AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: Text(
                        _currentStep == steps.length - 1
                            ? '✅ All Done!'
                            : 'Next Step →',
                        style: const TextStyle(fontSize: 20),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
    );
  }
}

class _CelebrationView extends StatelessWidget {
  final String message;
  const _CelebrationView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🎉', style: TextStyle(fontSize: 100))
              .animate()
              .scale(curve: Curves.elasticOut, duration: 800.ms)
              .then()
              .shake(),
          const SizedBox(height: 24),
          Text(
            message,
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(color: AppColors.primary),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 400.ms),
        ],
      ),
    );
  }
}
