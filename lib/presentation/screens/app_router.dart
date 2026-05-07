import 'package:flutter/material.dart';
import 'package:autism_ai/data/models/learning_module.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/home/routine_schedule_screen.dart';
import '../screens/learning/learning_screen.dart';
import '../screens/learning/enhanced_activity_screen.dart';
import '../screens/communication/communication_board_screen.dart';
import '../screens/emotion/emotion_screen.dart';
import '../screens/emotion/breathing_guide_screen.dart';
import '../screens/caregiver/caregiver_dashboard_screen.dart';
import '../screens/settings/settings_screen.dart';

Route<dynamic> onGenerateRoute(RouteSettings settings) {
  switch (settings.name) {
    case '/':
    case '/splash':
      return _fade(const SplashScreen(), settings);

    case '/onboarding':
      return _slide(const OnboardingScreen(), settings);

    case '/home':
      return _fade(const HomeScreen(), settings);

    case '/learning':
      return _slide(const LearningScreen(), settings);

    case '/activity':
      final module = settings.arguments as LearningModule?;
      if (module == null) return _slide(const LearningScreen(), settings);
      return _slide(EnhancedActivityScreen(module: module), settings);

    case '/communication':
      return _slide(const CommunicationBoardScreen(), settings);

    case '/emotion':
      return _slide(const EmotionScreen(), settings);

    case '/breathing':
      return _slide(const BreathingGuideScreen(), settings);

    case '/routine':
      return _slide(const RoutineScheduleScreen(), settings);

    case '/caregiver':
      return _slide(const CaregiverDashboardScreen(), settings);

    case '/settings':
      return _slide(const SettingsScreen(), settings);

    default:
      return _fade(const SplashScreen(), settings);
  }
}

PageRouteBuilder _fade(Widget page, RouteSettings settings) =>
    PageRouteBuilder(
      settings: settings,
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
      transitionDuration: const Duration(milliseconds: 280),
    );

PageRouteBuilder _slide(Widget page, RouteSettings settings) =>
    PageRouteBuilder(
      settings: settings,
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        final tween = Tween<Offset>(
                begin: const Offset(0.06, 0), end: Offset.zero)
            .chain(CurveTween(curve: Curves.easeOutCubic));
        return SlideTransition(
          position: animation.drive(tween),
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      transitionDuration: const Duration(milliseconds: 300),
    );
