import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:camera/camera.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:autism_ai/core/config/theme.dart';
import 'package:autism_ai/widgets/shared_widgets.dart';
import 'package:autism_ai/presentation/providers/emotion_provider.dart';

class EmotionScreen extends ConsumerStatefulWidget {
  const EmotionScreen({super.key});

  @override
  ConsumerState<EmotionScreen> createState() => _EmotionScreenState();
}

class _EmotionScreenState extends ConsumerState<EmotionScreen> {
  bool _showCamera = false;
  CameraController? _camController;
  bool _cameraReady = false;

  @override
  void dispose() {
    _camController?.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    final cam = await ref.read(cameraProvider.future);
    if (cam == null) return;
    _camController = CameraController(cam, ResolutionPreset.medium);
    await _camController!.initialize();
    if (mounted) setState(() => _cameraReady = true);
  }

  Future<void> _captureAndAnalyze() async {
    if (_camController == null || !_cameraReady) return;
    final image = await _camController!.takePicture();
    final detected =
        await ref.read(emotionRegulationProvider.notifier).analyzeFromCamera(image);

    if (mounted) {
      if (detected != null) {
        Navigator.of(context).pushNamed('/breathing');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                '😊 Could not detect emotion clearly. Please tap how you feel!'),
          ),
        );
        setState(() => _showCamera = false);
        _camController?.dispose();
        _camController = null;
        _cameraReady = false;
      }
    }
  }

  Future<void> _selectEmotion(String emotion) async {
    await ref.read(emotionRegulationProvider.notifier).processEmotion(emotion, forceOnline: true);
    if (mounted) {
      Navigator.of(context).pushNamed('/breathing');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(emotionRegulationProvider).isLoading;

    return SensoryScaffold(
      title: '😊 How do you feel?',
      body: isLoading
          ? _EmotionLoadingView()
          : _showCamera
              ? _CameraView(
                  controller: _camController,
                  isReady: _cameraReady,
                  onCapture: _captureAndAnalyze,
                  onCancel: () {
                    _camController?.dispose();
                    setState(() {
                      _showCamera = false;
                      _cameraReady = false;
                      _camController = null;
                    });
                  },
                )
              : _SelectionView(
                  onSelectEmotion: _selectEmotion,
                  onUseCamera: () async {
                    await _initCamera();
                    if (mounted) setState(() => _showCamera = true);
                  },
                ),
    );
  }
}

class _SelectionView extends StatelessWidget {
  final ValueChanged<String> onSelectEmotion;
  final VoidCallback onUseCamera;

  const _SelectionView({
    required this.onSelectEmotion,
    required this.onUseCamera,
  });

  @override
  Widget build(BuildContext context) {
    final emotionColors = {
      'happy': AppColors.emotionHappy,
      'sad': AppColors.emotionSad,
      'angry': AppColors.emotionAngry,
      'scared': AppColors.emotionScared,
      'tired': AppColors.emotionTired,
      'overwhelmed': AppColors.emotionOverwhelmed,
    };

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text('Tap how you feel right now',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 24),

          Expanded(
            child: GridView.count(
              crossAxisCount: 3,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              children: emotionOptions.map((e) {
                return EmotionIconCard(
                  emoji: e['emoji']!,
                  label: e['label']!,
                  color: emotionColors[e['id']] ?? AppColors.primary,
                  onTap: () => onSelectEmotion(e['id']!),
                );
              }).toList(),
            ).animate().fadeIn(delay: 200.ms),
          ),

          const SizedBox(height: 20),

          GestureDetector(
            onTap: onUseCamera,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.accentPurple.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: AppColors.accentPurple.withValues(alpha: 0.5),
                    width: 1.5),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('📷', style: TextStyle(fontSize: 26)),
                  SizedBox(width: 10),
                  Text(
                    'Use Camera to Detect Emotion',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accentPurple,
                    ),
                  ),
                ],
              ),
            ),
          ).animate().fadeIn(delay: 400.ms),
        ],
      ),
    );
  }
}

class _CameraView extends StatelessWidget {
  final CameraController? controller;
  final bool isReady;
  final VoidCallback onCapture;
  final VoidCallback onCancel;

  const _CameraView({
    required this.controller,
    required this.isReady,
    required this.onCapture,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: isReady && controller != null
                  ? CameraPreview(controller!)
                  : Container(
                      color: AppColors.backgroundSoft,
                      child: const Center(child: CircularProgressIndicator()),
                    ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onCancel,
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: isReady ? onCapture : null,
                  child: const Text('📸 Scan My Face'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmotionLoadingView extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debugStatus = ref.watch(emotionDebugStatusProvider);
    
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Debug status box
          Container(
            margin: const EdgeInsets.only(bottom: 20),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.shade100,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.amber.shade700),
            ),
            child: Column(
              children: [
                const Text('🔧 DEBUG', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 4),
                Text(
                  debugStatus.isEmpty ? 'Waiting...' : debugStatus,
                  style: TextStyle(fontSize: 11, color: Colors.amber.shade900),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const Text('🤔', style: TextStyle(fontSize: 60)),
          const SizedBox(height: 16),
          const CircularProgressIndicator(),
          const SizedBox(height: 12),
          const Text(
            'Getting calming ideas for you...',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
