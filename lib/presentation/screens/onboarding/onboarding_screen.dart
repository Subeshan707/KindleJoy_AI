import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:autism_ai/core/config/theme.dart';
import 'package:autism_ai/widgets/shared_widgets.dart';
import 'package:autism_ai/presentation/providers/child_profile_provider.dart';
import 'package:autism_ai/data/models/child_profile.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  // Form fields
  final _nameController = TextEditingController();
  int _selectedAge = 7;
  CommunicationLevel _commLevel = CommunicationLevel.emerging;
  int _sensorySensitivity = 3;

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage == 0 && _nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a name 😊')),
      );
      return;
    }
    if (_currentPage < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      _createProfile();
    }
  }

  void _createProfile() async {
    final profile = ChildProfile(
      name: _nameController.text.trim(),
      ageYears: _selectedAge,
      communicationLevel: _commLevel,
      sensorySensitivity: _sensorySensitivity,
    );
    await ref.read(childProfileProvider.notifier).createProfile(profile);
    if (mounted) Navigator.of(context).pushReplacementNamed('/home');
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(childProfileProvider).isLoading;

    return SensoryScaffold(
      showBack: false,
      body: Column(
        children: [
          // Progress dots
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (i) => _Dot(active: i == _currentPage)),
          ),
          const SizedBox(height: 24),

          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: (p) => setState(() => _currentPage = p),
              children: [
                _NamePage(controller: _nameController),
                _AgePage(
                  selected: _selectedAge,
                  onChanged: (v) => setState(() => _selectedAge = v),
                ),
                _CommLevelPage(
                  selected: _commLevel,
                  onChanged: (v) => setState(() => _commLevel = v),
                ),
                _SensoryPage(
                  value: _sensorySensitivity,
                  onChanged: (v) => setState(() => _sensorySensitivity = v),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(24),
            child: SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                onPressed: isLoading ? null : _next,
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(_currentPage == 3 ? 'Let\'s Start! 🌟' : 'Next →'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final bool active;
  const _Dot({required this.active});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: active ? 24 : 10,
      height: 10,
      decoration: BoxDecoration(
        color: active ? AppColors.primary : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(5),
      ),
    );
  }
}

class _NamePage extends StatelessWidget {
  final TextEditingController controller;
  const _NamePage({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('👋', style: TextStyle(fontSize: 60))
              .animate()
              .scale(curve: Curves.elasticOut),
          const SizedBox(height: 20),
          Text('What is your name?',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 24),
          TextField(
            controller: controller,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: 'My name is...',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              filled: true,
              fillColor: AppColors.backgroundCard,
            ),
          ),
        ],
      ),
    );
  }
}

class _AgePage extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;
  const _AgePage({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🎂', style: TextStyle(fontSize: 60)),
          const SizedBox(height: 20),
          Text('How old are you?',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 32),
          Center(
            child: Text('$selected years old',
                style: Theme.of(context)
                    .textTheme
                    .displayLarge
                    ?.copyWith(color: AppColors.primary)),
          ),
          const SizedBox(height: 16),
          Slider(
            value: selected.toDouble(),
            min: 3,
            max: 18,
            divisions: 15,
            activeColor: AppColors.primary,
            onChanged: (v) => onChanged(v.round()),
          ),
        ],
      ),
    );
  }
}

class _CommLevelPage extends StatelessWidget {
  final CommunicationLevel selected;
  final ValueChanged<CommunicationLevel> onChanged;
  const _CommLevelPage({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('💬', style: TextStyle(fontSize: 60)),
          const SizedBox(height: 20),
          Text('How does the child communicate?',
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center),
          const SizedBox(height: 32),
          ...CommunicationLevel.values.map((level) {
            final labels = {
              CommunicationLevel.minimal: ('🤫 Minimal', 'Uses gestures or sounds'),
              CommunicationLevel.emerging: ('💬 Emerging', 'Uses single words'),
              CommunicationLevel.conversational: ('🗣️ Conversational', 'Uses sentences'),
            };
            final (title, sub) = labels[level]!;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: () => onChanged(level),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: selected == level
                        ? AppColors.primary.withValues(alpha: 0.15)
                        : AppColors.backgroundCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected == level
                          ? AppColors.primary
                          : AppColors.primaryLight,
                      width: selected == level ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      const Spacer(),
                      Text(sub,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _SensoryPage extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const _SensoryPage({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final labels = ['Very Low', 'Low', 'Medium', 'High', 'Very High'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🌡️', style: TextStyle(fontSize: 60)),
          const SizedBox(height: 20),
          Text('Sensory sensitivity?',
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text('How sensitive is the child to sounds, lights, and touch?',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center),
          const SizedBox(height: 32),
          Text(
            labels[value - 1],
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Slider(
            value: value.toDouble(),
            min: 1,
            max: 5,
            divisions: 4,
            activeColor: AppColors.primary,
            onChanged: (v) => onChanged(v.round()),
          ),
        ],
      ),
    );
  }
}
