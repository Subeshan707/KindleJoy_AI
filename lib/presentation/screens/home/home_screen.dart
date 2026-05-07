import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:autism_ai/core/config/theme.dart';
import 'package:autism_ai/widgets/shared_widgets.dart';
import 'package:autism_ai/presentation/providers/child_profile_provider.dart';
import 'package:autism_ai/presentation/providers/learning_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(childProfileProvider).valueOrNull;
    final name = profile?.name ?? 'Friend';

    return SensoryScaffold(
      showBack: false,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hello, $name! 👋',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(color: AppColors.primary)),
                    const SizedBox(height: 4),
                    Text('What would you like to do?',
                        style: Theme.of(context).textTheme.bodyLarge),
                  ],
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () => Navigator.of(context).pushNamed('/settings'),
                ),
              ],
            )
                .animate()
                .fadeIn(duration: 400.ms)
                .slideY(begin: -0.2),

            const SizedBox(height: 32),

            _PillarCard(
              emoji: '🎓',
              title: 'Learn',
              subtitle: "Today's activity",
              color: AppColors.primary,
              onTap: () {
                ref
                    .read(learningModuleProvider.notifier)
                    .generateModule(forceOnline: true);
                Navigator.of(context).pushNamed('/learning');
              },
            ).animate().fadeIn(delay: 100.ms, duration: 400.ms).slideX(begin: -0.2),

            const SizedBox(height: 16),

            _PillarCard(
              emoji: '💬',
              title: 'Talk',
              subtitle: 'Communication board',
              color: AppColors.secondary,
              onTap: () => Navigator.of(context).pushNamed('/communication'),
            ).animate().fadeIn(delay: 200.ms, duration: 400.ms).slideX(begin: 0.2),

            const SizedBox(height: 16),

            _PillarCard(
              emoji: '😊',
              title: 'Feel',
              subtitle: 'How am I feeling?',
              color: AppColors.accent,
              onTap: () => Navigator.of(context).pushNamed('/emotion'),
            ).animate().fadeIn(delay: 300.ms, duration: 400.ms).slideX(begin: -0.2),

            const SizedBox(height: 32),

            _QuickAccess(
              icon: '📅',
              label: 'My Routine',
              onTap: () => Navigator.of(context).pushNamed('/routine'),
            ).animate().fadeIn(delay: 400.ms, duration: 350.ms),

            const SizedBox(height: 16),

            if (profile != null)
              _ProgressCard(
                successRate: profile.successRate,
                activitiesCompleted: profile.totalActivitiesCompleted,
              ).animate().fadeIn(delay: 500.ms, duration: 350.ms),
          ],
        ),
      ),
    );
  }
}

class _PillarCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _PillarCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color.withValues(alpha: 0.18), color.withValues(alpha: 0.06)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color.withValues(alpha: 0.35), width: 2),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.12),
              blurRadius: 16,
              offset: const Offset(0, 6),
            )
          ],
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 44)),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: color.withValues(alpha: 0.9),
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 14,
                    color: color.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Icon(Icons.arrow_forward_ios_rounded, color: color, size: 20),
          ],
        ),
      ),
    );
  }
}

class _QuickAccess extends StatelessWidget {
  final String icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAccess({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.backgroundCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.primaryLight, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 8,
              offset: Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 14),
            Text(
              label,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final double successRate;
  final int activitiesCompleted;

  const _ProgressCard(
      {required this.successRate, required this.activitiesCompleted});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.accentPurple, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('My Progress 🌟',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16)),
              const SizedBox(height: 4),
              Text(
                '$activitiesCompleted activities done',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85), fontSize: 13),
              ),
            ],
          ),
          const Spacer(),
          CircularProgressIndicator(
            value: successRate,
            backgroundColor: Colors.white30,
            color: Colors.white,
            strokeWidth: 6,
          ),
          const SizedBox(width: 12),
          Text(
            '${(successRate * 100).round()}%',
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20),
          ),
        ],
      ),
    );
  }
}
