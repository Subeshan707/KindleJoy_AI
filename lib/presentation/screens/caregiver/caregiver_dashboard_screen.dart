import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:autism_ai/core/config/theme.dart';
import 'package:autism_ai/widgets/shared_widgets.dart';
import 'package:autism_ai/presentation/providers/child_profile_provider.dart';
import 'package:autism_ai/core/services/storage_service.dart';
import 'package:autism_ai/data/models/behavior_log.dart';
import 'package:autism_ai/core/services/groq_service.dart';
import 'package:autism_ai/core/services/n8n_service.dart';
import 'package:autism_ai/core/utils/app_logger.dart';

class CaregiverDashboardScreen extends ConsumerStatefulWidget {
  const CaregiverDashboardScreen({super.key});

  @override
  ConsumerState<CaregiverDashboardScreen> createState() =>
      _CaregiverDashboardState();
}

class _CaregiverDashboardState
    extends ConsumerState<CaregiverDashboardScreen> {
  Map<String, dynamic>? _summary;
  bool _loadingSummary = false;

  Future<void> _loadAiSummary(String profileId, String name) async {
    setState(() => _loadingSummary = true);
    final logs = StorageService.instance.getLogsForProfile(profileId);
    final emotions = logs
        .where((l) => l.type == BehaviorLogType.emotionSelected)
        .map((l) => l.metadata['emotion'])
        .toList();
    final activities = logs
        .where((l) => l.type == BehaviorLogType.activityCompleted)
        .length;

    final weeklyData = {
      'emotions_selected': emotions,
      'activities_completed': activities,
      'total_log_events': logs.length,
    };

    try {
      Map<String, dynamic>? result;

      // 1️⃣ Try n8n first
      try {
        AppLogger.info('CaregiverDashboard', 'Trying n8n summary for $name | logs: ${logs.length}');
        final n8nResult = await N8nService.instance.getCaregiverSummary({
          'weekly_data': weeklyData,
          'child_name': name,
        });
        if (n8nResult != null && n8nResult['highlights'] != null) {
          AppLogger.success('CaregiverDashboard', 'n8n summary received: ${n8nResult.keys}');
          result = n8nResult;
        }
      } catch (e) {
        AppLogger.warning('CaregiverDashboard', 'n8n summary failed, falling back to Groq: $e');
      }

      // 2️⃣ Fall back to direct Groq
      if (result == null) {
        AppLogger.info('CaregiverDashboard', 'Calling Groq directly for summary for $name');
        result = await GroqService.instance.generateCaregiverSummary(
          weeklyData: weeklyData,
          childName: name,
        );
      }

      AppLogger.success('CaregiverDashboard', 'Summary received: ${result.keys}');
      setState(() => _summary = result);
    } catch (e, st) {
      AppLogger.error('CaregiverDashboard', 'generateCaregiverSummary failed', e, st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('AI summary failed: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
    setState(() => _loadingSummary = false);
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(childProfileProvider);
    final profile = profileState.valueOrNull;
    final profiles = ref.read(childProfileProvider.notifier).getAllProfiles();

    if (profile == null && profiles.isEmpty) {
      return const SensoryScaffold(
        title: 'Caregiver Dashboard',
        showBack: true,
        body: Center(
          child: Text(
            'No child profiles yet.\nCreate a profile in Child Mode.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
          ),
        ),
      );
    }

    final logs = profile != null
        ? StorageService.instance.getLogsForProfile(profile.id)
        : <BehaviorLog>[];

    final emotionCounts = <String, int>{};
    for (final log in logs) {
      if (log.type == BehaviorLogType.emotionSelected) {
        final em = log.metadata['emotion'] as String? ?? 'unknown';
        emotionCounts[em] = (emotionCounts[em] ?? 0) + 1;
      }
    }

    return SensoryScaffold(
      title: '👩‍⚕️ Caregiver',
      showBack: true,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (profiles.length > 1)
              DropdownButton<String>(
                value: profile?.id ?? profiles.first.id,
                items: profiles
                    .map((p) =>
                        DropdownMenuItem(value: p.id, child: Text(p.name)))
                    .toList(),
                onChanged: (id) async {
                  if (id != null) {
                    final selected = profiles.firstWhere((p) => p.id == id);
                    await ref
                        .read(childProfileProvider.notifier)
                        .updateProfile(selected);
                  }
                },
              ),

            if (profile != null) ...[
              Text("${profile.name}'s Progress 📊",
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Activities',
                      value: '${profile.totalActivitiesCompleted}',
                      emoji: '🎓',
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      label: 'Success Rate',
                      value: '${(profile.successRate * 100).round()}%',
                      emoji: '⭐',
                      color: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      label: 'Emotions',
                      value: '${profile.totalEmotionSelections}',
                      emoji: '😊',
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ).animate().fadeIn(delay: 100.ms),

              const SizedBox(height: 24),

              if (emotionCounts.isNotEmpty) ...[
                Text('Emotion Patterns',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                Container(
                  height: 200,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundCard,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                          color: AppColors.shadow,
                          blurRadius: 8,
                          offset: Offset(0, 4))
                    ],
                  ),
                  child: BarChart(
                    BarChartData(
                      borderData: FlBorderData(show: false),
                      gridData: const FlGridData(show: false),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final keys = emotionCounts.keys.toList();
                              if (value.toInt() >= keys.length) {
                                return const SizedBox();
                              }
                              const emojis = {
                                'happy': '😊',
                                'sad': '😢',
                                'angry': '😠',
                                'scared': '😨',
                                'tired': '😴',
                                'overwhelmed': '😵',
                              };
                              return Text(
                                  emojis[keys[value.toInt()]] ?? '?',
                                  style: const TextStyle(fontSize: 18));
                            },
                          ),
                        ),
                      ),
                      barGroups: emotionCounts.entries
                          .toList()
                          .asMap()
                          .entries
                          .map((e) => BarChartGroupData(
                                x: e.key,
                                barRods: [
                                  BarChartRodData(
                                    toY: e.value.value.toDouble(),
                                    color: AppColors.primary.withValues(alpha: 0.8),
                                    width: 28,
                                    borderRadius: BorderRadius.circular(8),
                                  )
                                ],
                              ))
                          .toList(),
                    ),
                  ),
                ).animate().fadeIn(delay: 200.ms),
              ],

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  icon: _loadingSummary
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('🤖'),
                  label: const Text('Generate AI Weekly Summary'),
                  onPressed: _loadingSummary
                      ? null
                      : () => _loadAiSummary(profile.id, profile.name),
                ),
              ),

              if (_summary != null) ...[
                const SizedBox(height: 20),
                _AiSummaryCard(summary: _summary!),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String emoji;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.emoji,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 26)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, color: color)),
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textSecondary),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _AiSummaryCard extends StatelessWidget {
  final Map<String, dynamic> summary;
  const _AiSummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final highlights = (summary['highlights'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    final recommended = (summary['recommended_activities'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.backgroundCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: AppColors.accentPurple.withValues(alpha: 0.3), width: 1.5),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadow,
              blurRadius: 10,
              offset: Offset(0, 5))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🤖 AI Weekly Summary',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const Divider(height: 20),
          if (summary['emotion_patterns'] != null) ...[
            const Text('Emotions',
                style: TextStyle(fontWeight: FontWeight.w600)),
            Text(summary['emotion_patterns'].toString()),
            const SizedBox(height: 8),
          ],
          if (summary['learning_progress'] != null) ...[
            const Text('Learning',
                style: TextStyle(fontWeight: FontWeight.w600)),
            Text(summary['learning_progress'].toString()),
            const SizedBox(height: 8),
          ],
          if (highlights.isNotEmpty) ...[
            const Text('Highlights 🌟',
                style: TextStyle(fontWeight: FontWeight.w600)),
            ...highlights.map((h) => Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(children: [
                    const Text('• '),
                    Expanded(child: Text(h))
                  ]),
                )),
            const SizedBox(height: 8),
          ],
          if (recommended.isNotEmpty) ...[
            const Text('Try Next Week',
                style: TextStyle(fontWeight: FontWeight.w600)),
            ...recommended.map((a) => Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(children: [
                    const Text('→ '),
                    Expanded(child: Text(a))
                  ]),
                )),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }
}
