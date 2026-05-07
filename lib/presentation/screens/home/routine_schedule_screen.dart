import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:autism_ai/core/config/theme.dart';
import 'package:autism_ai/widgets/shared_widgets.dart';
import 'package:autism_ai/core/services/storage_service.dart';
import 'package:autism_ai/data/models/routine_item.dart';
import 'package:autism_ai/presentation/providers/child_profile_provider.dart';

class RoutineScheduleScreen extends ConsumerStatefulWidget {
  const RoutineScheduleScreen({super.key});

  @override
  ConsumerState<RoutineScheduleScreen> createState() =>
      _RoutineScheduleScreenState();
}

class _RoutineScheduleScreenState
    extends ConsumerState<RoutineScheduleScreen> {
  List<RoutineItem> _routines = [];
  String? _profileId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final profile = ref.read(childProfileProvider).valueOrNull;
    if (profile == null) return;
    _profileId = profile.id;
    setState(() => _routines = StorageService.instance.getRoutines(profile.id));
  }

  void _toggleItem(int index) async {
    setState(() => _routines[index].isCompleted = !_routines[index].isCompleted);
    if (_profileId != null) {
      await StorageService.instance.saveRoutines(_profileId!, _routines);
    }
  }

  void _resetRoutine() async {
    for (final item in _routines) {
      item.isCompleted = false;
    }
    if (_profileId != null) {
      await StorageService.instance.saveRoutines(_profileId!, _routines);
    }
    setState(() {});
  }

  int get _completedCount => _routines.where((r) => r.isCompleted).length;

  @override
  Widget build(BuildContext context) {
    return SensoryScaffold(
      title: '📅 My Day',
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          onPressed: _resetRoutine,
          tooltip: 'Reset all',
        )
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Today's Plan",
                        style: Theme.of(context).textTheme.titleLarge),
                    Text('$_completedCount/${_routines.length} done',
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _routines.isEmpty
                        ? 0
                        : _completedCount / _routines.length,
                    backgroundColor: AppColors.primaryLight,
                    color: AppColors.success,
                    minHeight: 10,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              itemCount: _routines.length,
              itemBuilder: (ctx, i) {
                final item = _routines[i];
                return GestureDetector(
                  onTap: () => _toggleItem(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 14),
                    decoration: BoxDecoration(
                      color: item.isCompleted
                          ? AppColors.success.withValues(alpha: 0.12)
                          : AppColors.backgroundCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: item.isCompleted
                            ? AppColors.success.withValues(alpha: 0.5)
                            : AppColors.primaryLight,
                        width: item.isCompleted ? 2 : 1.5,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.shadow,
                          blurRadius: 6,
                          offset: Offset(0, 3),
                        )
                      ],
                    ),
                    child: Row(
                      children: [
                        Text(item.emoji, style: const TextStyle(fontSize: 32)),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: item.isCompleted
                                    ? AppColors.textSecondary
                                    : AppColors.textPrimary,
                                decoration: item.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            Text(
                              item.timeLabel,
                              style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                        const Spacer(),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: item.isCompleted
                                ? AppColors.success
                                : Colors.transparent,
                            border: Border.all(
                              color: item.isCompleted
                                  ? AppColors.success
                                  : AppColors.primaryLight,
                              width: 2,
                            ),
                          ),
                          child: item.isCompleted
                              ? const Icon(Icons.check_rounded,
                                  color: Colors.white, size: 18)
                              : null,
                        ),
                      ],
                    ),
                  ),
                ).animate().fadeIn(delay: (i * 50).ms).slideX(begin: 0.05);
              },
            ),
          ),

          if (_completedCount == _routines.length && _routines.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.5),
                      width: 1.5),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('🎉', style: TextStyle(fontSize: 26)),
                    SizedBox(width: 8),
                    Text('All done for today! Amazing job!',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
