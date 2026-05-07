import 'dart:developer' as dev;

/// Central debug logger for KindleJoy.
/// Uses [dart:developer] which shows in the Flutter DevTools console
/// and `flutter run` output, but is stripped in release builds.
///
/// Usage:
///   AppLogger.info('tag', 'message');
///   AppLogger.error('tag', 'message', error, stackTrace);
class AppLogger {
  AppLogger._();

  static const bool _enabled = true; // set to false to silence all logs

  static void info(String tag, String message) {
    if (!_enabled) return;
    final msg = '[$tag] ℹ️  $message';
    print(msg);
    dev.log('ℹ️  $message', name: tag, level: 800);
  }

  static void success(String tag, String message) {
    if (!_enabled) return;
    final msg = '[$tag] ✅ $message';
    print(msg);
    dev.log('✅ $message', name: tag, level: 800);
  }

  static void warning(String tag, String message) {
    if (!_enabled) return;
    final msg = '[$tag] ⚠️  $message';
    print(msg);
    dev.log('⚠️  $message', name: tag, level: 900);
  }

  static void error(String tag, String message,
      [Object? err, StackTrace? st]) {
    if (!_enabled) return;
    final msg = '[$tag] ❌ $message${err != null ? ' | $err' : ''}';
    print(msg);
    dev.log('❌ $message${err != null ? ' | $err' : ''}',
        name: tag, level: 1000, error: err, stackTrace: st);
  }

  static void network(String tag, String method, String url,
      {int? statusCode, String? body}) {
    if (!_enabled) return;
    final status = statusCode != null ? ' → $statusCode' : '';
    final payload = body != null && body.length < 300 ? '\n   $body' : '';
    dev.log('🌐 $method $url$status$payload', name: tag, level: 800);
  }

  static void groq(String tag, String operation, {String? result}) {
    if (!_enabled) return;
    final preview = result != null && result.length < 200
        ? '\n   Response: $result'
        : result != null
            ? '\n   Response: ${result.substring(0, 200)}…'
            : '';
    dev.log('🤖 [Groq] $operation$preview', name: tag, level: 800);
  }
}
