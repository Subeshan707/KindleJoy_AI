import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:autism_ai/core/config/theme.dart';
import 'package:autism_ai/widgets/shared_widgets.dart';
import 'package:autism_ai/presentation/providers/communication_provider.dart';
import 'package:autism_ai/data/models/communication_icon.dart';

class CommunicationBoardScreen extends ConsumerWidget {
  const CommunicationBoardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIcons = ref.watch(selectedIconsProvider);
    final category = ref.watch(aacCategoryProvider);
    final expandedState = ref.watch(expandedSentenceProvider);
    final icons = CommunicationIcon.byCategory(category);

    return SensoryScaffold(
      title: '💬 Talk',
      body: Column(
        children: [
          _SentenceStrip(
            icons: selectedIcons,
            expandedText: expandedState.valueOrNull,
            onClear: () {
              ref.read(selectedIconsProvider.notifier).clear();
              ref.read(expandedSentenceProvider.notifier).reset();
            },
            onSpeak: () => ref.read(expandedSentenceProvider.notifier).speak(),
            onExpand: () => ref.read(expandedSentenceProvider.notifier).expand(forceOnline: true),
            isLoading: expandedState.isLoading,
          ),

          const SizedBox(height: 8),

          _CategoryTabs(
            categories: CommunicationIcon.categories,
            selected: category,
            onSelect: (c) =>
                ref.read(aacCategoryProvider.notifier).state = c,
          ),

          const SizedBox(height: 8),

          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                childAspectRatio: 0.82,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: icons.length,
              itemBuilder: (ctx, i) {
                final icon = icons[i];
                final isSelected = selectedIcons.any((s) => s.id == icon.id);
                return AacIconTile(
                  emoji: icon.emoji,
                  label: icon.label,
                  isSelected: isSelected,
                  onTap: () =>
                      ref.read(selectedIconsProvider.notifier).addIcon(icon),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SentenceStrip extends StatelessWidget {
  final List<CommunicationIcon> icons;
  final String? expandedText;
  final VoidCallback onClear;
  final VoidCallback onSpeak;
  final VoidCallback onExpand;
  final bool isLoading;

  const _SentenceStrip({
    required this.icons,
    required this.expandedText,
    required this.onClear,
    required this.onSpeak,
    required this.onExpand,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (expandedText != null && expandedText!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '"$expandedText"',
                style: const TextStyle(
                  fontSize: 15,
                  fontStyle: FontStyle.italic,
                  color: AppColors.primaryDark,
                ),
              ).animate().fadeIn(),
            ),
          Row(
            children: [
              Expanded(
                child: icons.isEmpty
                    ? const Text(
                        'Tap icons to build a sentence...',
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 14),
                      )
                    : Wrap(
                        spacing: 8,
                        children: icons
                            .map((i) => Chip(
                                  label: Text('${i.emoji} ${i.label}'),
                                  backgroundColor:
                                      AppColors.primary.withValues(alpha: 0.12),
                                  side: const BorderSide(
                                      color: AppColors.primary, width: 1),
                                ))
                            .toList(),
                      ),
              ),
              if (icons.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.clear_rounded,
                      color: AppColors.error, size: 22),
                  onPressed: onClear,
                ),
            ],
          ),
          if (icons.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                _ActionBtn(
                  icon: '🔊',
                  label: 'Speak',
                  color: AppColors.secondary,
                  onTap: onSpeak,
                ),
                const SizedBox(width: 8),
                _ActionBtn(
                  icon: '✨',
                  label: isLoading ? 'Thinking...' : 'Expand',
                  color: AppColors.accentPurple,
                  onTap: isLoading ? () {} : onExpand,
                ),
              ],
            ),
          ]
        ],
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final String icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: color.withValues(alpha: 0.4), width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(icon, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: color)),
          ],
        ),
      ),
    );
  }
}

class _CategoryTabs extends StatelessWidget {
  final List<String> categories;
  final String selected;
  final ValueChanged<String> onSelect;

  const _CategoryTabs({
    required this.categories,
    required this.selected,
    required this.onSelect,
  });

  String _label(String cat) {
    const map = {
      'needs': '🙋 Needs',
      'emotions': '😊 Emotions',
      'actions': '🏃 Actions',
      'people': '👨 People',
    };
    return map[cat] ?? cat;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) {
          final cat = categories[i];
          final isActive = cat == selected;
          return GestureDetector(
            onTap: () => onSelect(cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary : AppColors.backgroundCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isActive ? AppColors.primary : AppColors.primaryLight,
                ),
              ),
              child: Text(
                _label(cat),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isActive ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
