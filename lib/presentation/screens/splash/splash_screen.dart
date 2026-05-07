import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:autism_ai/core/config/theme.dart';
import 'package:autism_ai/widgets/shared_widgets.dart';
import 'package:autism_ai/presentation/providers/child_profile_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkProfile();
  }

  void _checkProfile() async {
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    final profile = ref.read(childProfileProvider).valueOrNull;
    if (profile != null) {
      Navigator.of(context).pushReplacementNamed('/home');
    }
    // else stay on splash for mode selection
  }

  void _enterChildMode() {
    final profile = ref.read(childProfileProvider).valueOrNull;
    if (profile == null) {
      Navigator.of(context).pushNamed('/onboarding');
    } else {
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  void _enterCaregiverMode(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => _PinDialog(
        onSuccess: () {
          Navigator.of(context).pushNamed('/caregiver');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo / Brand
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.accentPurple],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(36),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      )
                    ],
                  ),
                  child: const Center(
                    child: Text('🌟', style: TextStyle(fontSize: 56)),
                  ),
                )
                    .animate()
                    .fadeIn(duration: 600.ms)
                    .scale(begin: const Offset(0.7, 0.7), curve: Curves.elasticOut),

                const SizedBox(height: 24),

                Text(
                  'KindleJoy',
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                ).animate().fadeIn(delay: 400.ms, duration: 500.ms).slideY(begin: 0.3),

                const SizedBox(height: 8),

                Text(
                  'Your caring companion 💙',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ).animate().fadeIn(delay: 600.ms, duration: 500.ms),

                const SizedBox(height: 60),

                // Mode buttons
                BigTouchButton(
                  label: 'Child Mode',
                  emoji: '🧒',
                  color: AppColors.primary,
                  size: 130,
                  onTap: _enterChildMode,
                ).animate().fadeIn(delay: 800.ms, duration: 400.ms).slideX(begin: -0.3),

                const SizedBox(height: 24),

                BigTouchButton(
                  label: 'Caregiver',
                  emoji: '👩‍⚕️',
                  color: AppColors.secondary,
                  size: 130,
                  onTap: () => _enterCaregiverMode(context),
                ).animate().fadeIn(delay: 1000.ms, duration: 400.ms).slideX(begin: 0.3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PinDialog extends StatefulWidget {
  final VoidCallback onSuccess;
  const _PinDialog({required this.onSuccess});

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _controller = TextEditingController();
  bool _error = false;

  void _submit() {
    if (_controller.text == '1234') {
      Navigator.of(context).pop();
      widget.onSuccess();
    } else {
      setState(() => _error = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text('🔐 Caregiver PIN'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 4,
            decoration: InputDecoration(
              hintText: '••••',
              errorText: _error ? 'Incorrect PIN' : null,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(onPressed: _submit, child: const Text('Enter')),
        ],
      ),
    );
  }
}
