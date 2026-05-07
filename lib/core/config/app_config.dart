// API configuration - hardcoded for reliability

class AppConfig {
  AppConfig._();

  // ── Groq Direct API ──────────────────────────────────────────────────────
  // Set with: --dart-define=GROQ_API_KEY=your_key
  static const String groqApiKey = String.fromEnvironment('GROQ_API_KEY', defaultValue: '');
  static const String groqBaseUrl = 'https://api.groq.com/openai/v1';
  static const String groqModel = 'llama-3.3-70b-versatile';        // JSON tasks
  static const String groqFastModel = 'llama-3.1-8b-instant';       // fast plain-text (AAC)
  static const String groqVisionModel = 'meta-llama/llama-4-scout-17b-16e-instruct';

  // ── n8n Unified Webhook (Railway) ─────────────────────────────────────────
  // HARDCODED - no .env dependency
  static const String n8nBaseUrl = 'https://n8n-production-1c91.up.railway.app';
  static String get n8nWebhookUrl => '$n8nBaseUrl/webhook/autism-ai';

  // ── Caregiver PIN ────────────────────────────────────────────────────────
  static const String caregiverPin = '1234';

  // ── UI Constants ─────────────────────────────────────────────────────────
  static const double minTouchTarget = 72.0;
  static const int maxIconsPerScreen = 3;
  static const int maxAacSelection = 5;
  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Duration breathingInDuration = Duration(seconds: 4);
  static const Duration breathingOutDuration = Duration(seconds: 4);

  // ── Behavior Logging ─────────────────────────────────────────────────────
  static const int logBatchSize = 10;
  static const Duration logFlushInterval = Duration(minutes: 5);

  // ── Activity ─────────────────────────────────────────────────────────────
  static const int minActivitySteps = 3;
  static const int maxActivitySteps = 5;
}
