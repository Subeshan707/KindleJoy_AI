import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:autism_ai/core/config/theme.dart';
import 'package:autism_ai/widgets/shared_widgets.dart';
import 'package:autism_ai/core/services/tts_service.dart';
import 'package:autism_ai/presentation/providers/child_profile_provider.dart';
import 'package:autism_ai/data/models/child_profile.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _ttsEnabled = true;
  double _ttsVolume = 0.8;
  double _ttsRate = 0.45;

  @override
  void initState() {
    super.initState();
    _ttsEnabled = TtsService.instance.isEnabled;
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(childProfileProvider);
    final profile = profileState.valueOrNull;

    return SensoryScaffold(
      title: '⚙️ Settings',
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const _SectionHeader(label: 'Child Profile'),
          if (profile != null)
            _ProfileCard(profile: profile)
          else
            const _InfoTile(
              emoji: '👶',
              label: 'No profile yet',
              subtitle: 'Create a profile in Child Mode',
            ),

          const SizedBox(height: 24),

          const _SectionHeader(label: 'Voice & Audio'),
          _ToggleTile(
            emoji: '🔊',
            label: 'Text-to-Speech',
            value: _ttsEnabled,
            onChanged: (v) {
              setState(() => _ttsEnabled = v);
              TtsService.instance.configure(enabled: v);
            },
          ),
          const SizedBox(height: 8),
          _SliderTile(
            emoji: '🔉',
            label: 'Volume',
            value: _ttsVolume,
            min: 0.1,
            max: 1.0,
            onChanged: (v) {
              setState(() => _ttsVolume = v);
              TtsService.instance.configure(volume: v);
            },
          ),
          _SliderTile(
            emoji: '⚡',
            label: 'Speech Speed',
            value: _ttsRate,
            min: 0.1,
            max: 0.8,
            onChanged: (v) {
              setState(() => _ttsRate = v);
              TtsService.instance.configure(rate: v);
            },
          ),

          const SizedBox(height: 24),

          const _SectionHeader(label: 'Communication'),
          if (profile != null) ...[
            _InfoTile(
              emoji: '📡',
              label: 'Communication Level',
              subtitle: profile.communicationLevel.name.toUpperCase(),
            ),
            _InfoTile(
              emoji: '🌡️',
              label: 'Sensory Sensitivity',
              subtitle: '${profile.sensorySensitivity}/5',
            ),
          ],

          const SizedBox(height: 24),

          const _SectionHeader(label: 'Account'),
          _ActionTile(
            emoji: '♻️',
            label: 'Reset Progress',
            color: AppColors.warning,
            onTap: () => _confirmReset(context, profile),
          ),
          _ActionTile(
            emoji: '👤',
            label: 'Add Another Profile',
            color: AppColors.primary,
            onTap: () => Navigator.of(context).pushNamed('/onboarding'),
          ),

          const SizedBox(height: 32),
          const Center(
            child: Text('KindleJoy v1.0.0',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  void _confirmReset(BuildContext context, ChildProfile? profile) {
    if (profile == null) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Reset Progress?'),
        content: const Text(
            'This will reset success rate and activity counts. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
            onPressed: () async {
              Navigator.pop(ctx);
              final reset = profile.copyWith(
                  successRate: 0.5,
                  totalActivitiesCompleted: 0,
                  totalEmotionSelections: 0);
              await ref
                  .read(childProfileProvider.notifier)
                  .updateProfile(reset);
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(label,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 1.1)),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final ChildProfile profile;
  const _ProfileCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryLight, AppColors.backgroundCard],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primaryLight, width: 1.5),
      ),
      child: Row(
        children: [
          const Text('🧒', style: TextStyle(fontSize: 40)),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(profile.name,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              Text(
                  '${profile.ageYears} years · ${profile.communicationLevel.name}',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 13)),
              Text(
                  'Difficulty: ${profile.difficultyLevel} · Success: ${(profile.successRate * 100).round()}%',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String emoji;
  final String label;
  final String subtitle;
  const _InfoTile(
      {required this.emoji, required this.label, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.backgroundCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primaryLight, width: 1),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Text(label,
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const Spacer(),
          Text(subtitle,
              style: const TextStyle(
                  fontSize: 14, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _ToggleTile extends StatelessWidget {
  final String emoji;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleTile({
    required this.emoji,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.backgroundCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primaryLight, width: 1),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Text(label,
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const Spacer(),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

class _SliderTile extends StatelessWidget {
  final String emoji;
  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  const _SliderTile({
    required this.emoji,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      decoration: BoxDecoration(
        color: AppColors.backgroundCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primaryLight, width: 1),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Text(label,
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
           Expanded(
            child: Slider(
              value: value,
              min: min,
              max: max,
              thumbColor: AppColors.primary,
              activeColor: AppColors.primary,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final String emoji;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionTile({
    required this.emoji,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 12),
            Text(label,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: color)),
            const Spacer(),
            Icon(Icons.chevron_right_rounded, color: color),
          ],
        ),
      ),
    );
  }
}
