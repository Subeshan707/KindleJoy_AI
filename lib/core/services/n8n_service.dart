import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../utils/app_logger.dart';

/// Handles all n8n webhook calls via a single unified endpoint.
/// Each request includes a "task" field that the n8n Switch node uses to route.
class N8nService {
  N8nService._();
  static final N8nService instance = N8nService._();

  static const _tag = 'N8nService';
  final _client = http.Client();

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
      };

  /// Core method — sends any payload to the unified n8n webhook.
  /// The [task] field tells the n8n Switch node which branch to take.
  Future<Map<String, dynamic>?> _callWebhook(
    String task,
    Map<String, dynamic> payload, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final url = AppConfig.n8nWebhookUrl;
    print('[N8nService] _callWebhook task=$task');
    print('[N8nService] URL: $url');
    
    if (url.isEmpty || url.contains('your-n8n')) {
      print('[N8nService] URL not configured! Skipping n8n.');
      AppLogger.warning(_tag, '$task: n8n URL not configured, skipping');
      return null;
    }

    final body = {...payload, 'task': task};
    print('[N8nService] Making POST request...');
    AppLogger.network(_tag, 'POST', '$url (task=$task)');

    try {
      final response = await _client
          .post(Uri.parse(url), headers: _headers, body: jsonEncode(body))
          .timeout(timeout);

      print('[N8nService] Response status: ${response.statusCode}');
      print('[N8nService] Response body: ${response.body.length > 500 ? response.body.substring(0, 500) : response.body}');
      AppLogger.network(_tag, 'POST', url,
          statusCode: response.statusCode, body: response.body);

      if (response.statusCode == 200) {
        AppLogger.success(_tag, '$task → OK');
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) return decoded;
        if (decoded is List && decoded.isNotEmpty && decoded.first is Map) {
          return Map<String, dynamic>.from(decoded.first as Map);
        }
        return {'content': response.body};
      }
      print('[N8nService] Non-200 response: ${response.statusCode}');
      AppLogger.warning(_tag, '$task → HTTP ${response.statusCode}');
    } catch (e, st) {
      print('[N8nService] EXCEPTION: $e');
      AppLogger.error(_tag, '$task failed', e, st);
    }
    return null;
  }

  // ── Behavior Logging ──────────────────────────────────────────────────────
  Future<bool> logBehavior(Map<String, dynamic> behaviorData) async {
    final result = await _callWebhook('log-behavior', behaviorData,
        timeout: const Duration(seconds: 10));
    return result != null;
  }

  // ── Adaptive Learning ─────────────────────────────────────────────────────
  Future<Map<String, dynamic>?> triggerAdaptiveLearning(
      Map<String, dynamic> payload) async {
    return _callWebhook('learning', payload);
  }

  // ── Behavioral Adaptation ─────────────────────────────────────────────────
  /// Calls the n8n webhook with task='behavioral-adaptation' to get AI-driven
  /// guidance on how to adapt the learning flow based on real-time behavior.
  Future<Map<String, dynamic>?> triggerBehavioralAdaptation(
      Map<String, dynamic> payload) async {
    return _callWebhook('behavioral-adaptation', payload,
        timeout: const Duration(seconds: 15));
  }

  // ── AAC Sentence Expansion ────────────────────────────────────────────────
  Future<String?> expandAacViaN8n(Map<String, dynamic> payload) async {
    final result = await _callWebhook('aac-expand', payload,
        timeout: const Duration(seconds: 20));
    return result?['sentence'] as String?;
  }

  // ── Emotion Regulation ────────────────────────────────────────────────────
  Future<Map<String, dynamic>?> triggerEmotionSupport(
      Map<String, dynamic> payload) async {
    return _callWebhook('emotion', payload);
  }

  // ── Weekly Caregiver Summary ──────────────────────────────────────────────
  Future<Map<String, dynamic>?> getCaregiverSummary(
      Map<String, dynamic> payload) async {
    return _callWebhook('caregiver-summary', payload);
  }
}
