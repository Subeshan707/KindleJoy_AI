import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/config/theme.dart';
import 'core/config/app_config.dart';
import 'core/services/storage_service.dart';
import 'core/services/tts_service.dart';
import 'presentation/screens/app_router.dart';

Future<void> main() async {
  print('\\n\\n========== KINDLEJOY APP STARTING ==========');
  WidgetsFlutterBinding.ensureInitialized();

  // Lock portrait orientation for better ASD experience
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Remove status bar overlays, keep soft UI
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  // Verify config is available (no .env needed - hardcoded)
  print('[Main] GROQ_API_KEY present: ${AppConfig.groqApiKey.isNotEmpty}');
  print('[Main] N8N_BASE_URL: ${AppConfig.n8nBaseUrl}');

  // Initialize services
  print('[Main] Initializing StorageService...');
  await StorageService.instance.init();
  print('[Main] Initializing TtsService...');
  await TtsService.instance.init();
  print('[Main] Services initialized. Starting app...');
  print('========== STARTUP COMPLETE ==========\\n');

  runApp(
    const ProviderScope(
      child: AutismAiApp(),
    ),
  );
}

class AutismAiApp extends ConsumerWidget {
  const AutismAiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'KindleJoy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: '/splash',
      onGenerateRoute: onGenerateRoute,
    );
  }
}
