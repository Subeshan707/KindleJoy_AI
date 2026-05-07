import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:autism_ai/core/config/theme.dart';
import 'package:autism_ai/widgets/shared_widgets.dart';
import 'package:autism_ai/presentation/providers/learning_provider.dart';
import 'package:autism_ai/data/models/learning_module.dart';
import 'package:autism_ai/data/models/behavioral_adaptation.dart';

class LearningScreen extends ConsumerStatefulWidget {
  const LearningScreen({super.key});

  @override
  ConsumerState<LearningScreen> createState() => _LearningScreenState();
}

class _LearningScreenState extends ConsumerState<LearningScreen> {
  @override
  void initState() {
    super.initState();
    // Only generate if we don't already have a module loaded
    // This prevents regenerating when coming back from activity screen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final currentState = ref.read(learningModuleProvider);
      // Only auto-generate if no module is loaded and not already loading
      if (currentState is! AsyncLoading && currentState.valueOrNull == null) {
        ref.read(learningModuleProvider.notifier).generateModule();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final moduleState = ref.watch(learningModuleProvider);
    final isLoading = moduleState is AsyncLoading;

    return SensoryScaffold(
      title: '🎓 Learning',
      actions: [
        IconButton(
          tooltip: 'New Activity',
          icon: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.refresh_rounded),
          onPressed: isLoading
              ? null
              : () => ref
                  .read(learningModuleProvider.notifier)
                  .generateModule(forceOnline: true),
        ),
      ],
      body: moduleState.when(
        loading: () => _ShimmerLoader(),
        error: (e, _) => _ErrorView(
          onRetry: () =>
              ref.read(learningModuleProvider.notifier).generateModule(forceOnline: true),
        ),
        data: (module) {
          if (module == null) return _ShimmerLoader();
          return _ModuleView(module: module);
        },
      ),
    );
  }
}

class _ShimmerLoader extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debugStatus = ref.watch(learningDebugStatusProvider);
    
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Text('🤖 Getting your activity ready...',
                style: TextStyle(fontSize: 18, color: AppColors.textSecondary)),
          ),
          const SizedBox(height: 12),
          // Debug status display
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: debugStatus.contains('ERROR') || debugStatus.contains('FALLBACK')
                    ? Colors.red.withValues(alpha: 0.1)
                    : debugStatus.contains('SUCCESS')
                        ? Colors.green.withValues(alpha: 0.1)
                        : Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: debugStatus.contains('ERROR') || debugStatus.contains('FALLBACK')
                      ? Colors.red
                      : debugStatus.contains('SUCCESS')
                          ? Colors.green
                          : Colors.blue,
                ),
              ),
              child: Text(
                debugStatus,
                style: TextStyle(
                  fontSize: 12,
                  color: debugStatus.contains('ERROR') || debugStatus.contains('FALLBACK')
                      ? Colors.red
                      : debugStatus.contains('SUCCESS')
                          ? Colors.green
                          : Colors.blue,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Shimmer.fromColors(
            baseColor: AppColors.primaryLight,
            highlightColor: Colors.white,
            child: Column(
              children: List.generate(
                3,
                (_) => Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('😔', style: TextStyle(fontSize: 60)),
          const SizedBox(height: 16),
          const Text('Could not load activity',
              style: TextStyle(fontSize: 18, color: AppColors.textSecondary)),
          const SizedBox(height: 24),
          ElevatedButton(onPressed: onRetry, child: const Text('Try Again 🔁')),
        ],
      ),
    );
  }
}

class _ModuleView extends ConsumerWidget {
  final LearningModule module;
  const _ModuleView({required this.module});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adaptation = ref.watch(behavioralAdaptationProvider);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  module.activityTitle,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _diffColor(module.difficultyLevel).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: _diffColor(module.difficultyLevel), width: 1.5),
                ),
                child: Text(
                  module.difficultyLevel.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _diffColor(module.difficultyLevel),
                  ),
                ),
              ),
            ],
          ).animate().fadeIn(duration: 300.ms),

          const SizedBox(height: 12),

          // ── Behavioral Adaptation Card ──
          if (adaptation != null) _AdaptationCard(adaptation: adaptation),
          
          // Skills taught
          if (module.skillsTaught != null && module.skillsTaught!.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.secondary),
              ),
              child: Row(
                children: [
                  const Text('🎯', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Skills: ${module.skillsTaught!.join(", ")}',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          
          Text('Steps to follow 👇',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),

          Expanded(
            child: ListView.builder(
              itemCount: module.steps.length,
              itemBuilder: (ctx, i) {
                final step = module.steps[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.primaryLight, width: 1.5),
                    boxShadow: const [
                      BoxShadow(
                          color: AppColors.shadow,
                          blurRadius: 8,
                          offset: Offset(0, 4))
                    ],
                  ),
                  child: Row(
                      children: [
                        Text(step.emoji, style: const TextStyle(fontSize: 36)),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text('Step ${step.stepNumber}',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary)),
                                  const SizedBox(width: 8),
                                  if (step.activityType != ActivityType.instruction)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: _activityTypeColor(step.activityType),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        _activityTypeLabel(step.activityType),
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              Text(step.instruction,
                                  style: const TextStyle(
                                      fontSize: 16, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ],
                    ),
                ).animate().fadeIn(delay: (i * 100).ms).slideX(begin: 0.1);
              },
            ),
          ),

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pushNamed(
                '/activity',
                arguments: module,
              ),
              child: const Text('Start Activity! 🚀'),
            ),
          ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.3),
        ],
      ),
    );
  }

  Color _diffColor(String d) {
    switch (d) {
      case 'hard':
        return AppColors.error;
      case 'medium':
        return AppColors.warning;
      default:
        return AppColors.success;
    }
  }

  Color _activityTypeColor(ActivityType type) {
    switch (type) {
      case ActivityType.tapTarget:
        return AppColors.primary;
      case ActivityType.drawing:
        return AppColors.accentPurple;
      case ActivityType.counting:
        return AppColors.secondary;
      case ActivityType.matching:
        return AppColors.accent;
      case ActivityType.sorting:
        return AppColors.warning;
      case ActivityType.sequence:
        return AppColors.primaryDark;
      default:
        return AppColors.textSecondary;
    }
  }

  String _activityTypeLabel(ActivityType type) {
    switch (type) {
      case ActivityType.tapTarget:
        return 'TAP';
      case ActivityType.drawing:
        return 'DRAW';
      case ActivityType.counting:
        return 'COUNT';
      case ActivityType.matching:
        return 'MATCH';
      case ActivityType.sorting:
        return 'SORT';
      case ActivityType.sequence:
        return 'ORDER';
      default:
        return '';
    }
  }
}

/// Compact card showing how the AI adapted this session based on behavior.
class _AdaptationCard extends StatelessWidget {
  final BehavioralAdaptation adaptation;
  const _AdaptationCard({required this.adaptation});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: adaptation.insertCalmingActivity
            ? AppColors.accentPurple.withValues(alpha: 0.08)
            : AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: adaptation.insertCalmingActivity
              ? AppColors.accentPurple.withValues(alpha: 0.4)
              : AppColors.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                adaptation.insertCalmingActivity ? '🧘' : '🧠',
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'AI Behavioral Adaptation',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              // Style badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  adaptation.instructionStyle.replaceAll('-', ' ').toUpperCase(),
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Calming notice
          if (adaptation.insertCalmingActivity)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.accentPurple.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Text('💜', style: TextStyle(fontSize: 14)),
                  SizedBox(width: 6),
                  Text(
                    'A calming moment will be included',
                    style: TextStyle(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      color: AppColors.accentPurple,
                    ),
                  ),
                ],
              ),
            ),
          // Caregiver reasoning
          Text(
            adaptation.reasoningSummaryForCaregiver,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          // Meta badges row
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _badge('⏱ ${adaptation.sessionLengthMinutes}min'),
              _badge('📊 ${adaptation.recommendedDifficulty}'),
              _badge('📂 ${adaptation.recommendedActivityType}'),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: 150.ms).slideY(begin: -0.05);
  }

  Widget _badge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.backgroundCard,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.primaryLight),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
      ),
    );
  }
}
