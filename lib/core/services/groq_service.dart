import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../utils/app_logger.dart';

/// Handles all direct Groq API calls.
/// Also supports vision-based emotion analysis via llama-4-scout.
class GroqService {
  GroqService._();
  static final GroqService instance = GroqService._();

  static const _tag = 'GroqService';
  final _client = http.Client();

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${AppConfig.groqApiKey}',
      };

  // ── Personalized Learning Module ─────────────────────────────────────────
  Future<Map<String, dynamic>> generateLearningModule({
    required Map<String, dynamic> childProfile,
    required Map<String, dynamic> recentBehavior,
    required Map<String, dynamic> learningHistory,
  }) async {
    final preferredCategory = learningHistory['preferred_category'] ?? 'cognitive';
    final avoidRecent = learningHistory['avoid_recent'] ?? '';
    final requestId = DateTime.now().millisecondsSinceEpoch.toString();
    final difficulty = childProfile['difficulty_level'] ?? 'medium';
    
    final prompt = '''
You are a specialized AI assistant creating INTERACTIVE learning activities for children with Autism.
Generate a personalized, engaging activity with multiple interaction types.

Request ID: $requestId
Child Profile: ${jsonEncode(childProfile)}
Recent Behavior: ${jsonEncode(recentBehavior)}
Learning History: ${jsonEncode(learningHistory)}
Task: generate_interactive_learning_module

CRITICAL RULES:
1. Create a COMPLETELY NEW and UNIQUE activity
2. Preferred category: $preferredCategory
3. DO NOT repeat title: "$avoidRecent"
4. Activity must have 3-5 steps with VARIED activity types
5. Each step should be SHORT (max 8 words instruction)
6. Difficulty: $difficulty
7. Be CREATIVE with themes (animals, space, cooking, music, nature, vehicles, etc.)
8. MINIMUM 3 out of every 4 steps MUST be interactive (tap_target, drawing, counting, or matching). Only 1 step max can be "instruction" type.
9. Return ONLY valid JSON
10. EVERY step MUST include the correct activity_type field. NEVER use "instruction" for steps that ask the child to tap, draw, count, or match.

*** IMPORTANT: When the instruction says "Tap" → activity_type MUST be "tap_target" with tap_targets array ***
*** IMPORTANT: When the instruction says "Draw" or "Trace" → activity_type MUST be "drawing" with drawing_prompt ***
*** IMPORTANT: When the instruction says "Count" → activity_type MUST be "counting" with target_count ***
*** IMPORTANT: When the instruction says "Match" → activity_type MUST be "matching" with match_pairs ***

ACTIVITY TYPES (use at least 3 different interactive types):
- "instruction": ONLY for intro/welcome steps. Maximum 1 per activity.
- "tap_target": Child taps specific items on screen. REQUIRED: provide tap_targets array with 5-9 emojis (mix correct + wrong). For color-based tasks, use color circle emojis: 🟡🔴🔵🟢🟠🟣⚪⚫
- "drawing": Child draws with finger on a canvas. REQUIRED: provide drawing_prompt ("circle", "line", "star", etc.)
- "counting": Child taps scattered objects one by one to count them. REQUIRED: provide target_count (number 3-10)
- "matching": Child flips cards to find pairs. REQUIRED: provide match_pairs array with emoji pairs like ["🍎","🍎","🍌","🍌","🍇","🍇"]
- "sequence": Arrange in order (provide items to sequence)

Required JSON format:
{
  "activity_title": "string (fun, engaging title)",
  "intro_audio": "string (what TTS says at start - friendly welcome)",
  "completion_audio": "string (what TTS says at end - celebration)",
  "total_stars": 3-5,
  "skills_taught": ["skill1", "skill2"],
  "adaptive_hint": "string (hint if child struggles)",
  "steps": [
    {
      "step_number": 1,
      "instruction": "string (max 8 words)",
      "emoji": "string",
      "duration_seconds": 20-45,
      "activity_type": "instruction|tap_target|drawing|counting|matching|sequence",
      "tap_targets": ["emoji1", "emoji2", "emoji3", "emoji4"] or null,
      "drawing_prompt": "what to draw" or null,
      "target_count": number or null,
      "hint_text": "helpful hint",
      "reward_emoji": "🌟 or similar"
    }
  ],
  "difficulty_level": "easy|medium|hard",
  "visual_support_required": true,
  "reinforcement_phrase": "string (celebration message)",
  "category": "communication|social|sensory|cognitive|motor"
}

EXAMPLE of a good interactive activity (notice: only 1 instruction, rest are interactive):
{
  "activity_title": "Ocean Friends Adventure",
  "intro_audio": "Let's explore the ocean together!",
  "completion_audio": "Amazing! You are an ocean explorer!",
  "total_stars": 4,
  "skills_taught": ["counting", "recognition", "fine motor"],
  "adaptive_hint": "Take your time, you can do this!",
  "steps": [
    {"step_number": 1, "instruction": "Welcome to the ocean!", "emoji": "🌊", "duration_seconds": 20, "activity_type": "instruction", "hint_text": "Fish swim in water", "reward_emoji": "⭐"},
    {"step_number": 2, "instruction": "Count 4 fish", "emoji": "🐠", "duration_seconds": 30, "activity_type": "counting", "target_count": 4, "hint_text": "Tap each fish to count", "reward_emoji": "🌟"},
    {"step_number": 3, "instruction": "Tap only the blue ones", "emoji": "👆", "duration_seconds": 30, "activity_type": "tap_target", "tap_targets": ["🔵", "🔴", "🔵", "🟢", "🔵", "🟡", "🔵", "🟠", "🔴"], "hint_text": "Blue circles are round and blue!", "reward_emoji": "🎉"},
    {"step_number": 4, "instruction": "Draw a fish", "emoji": "✏️", "duration_seconds": 35, "activity_type": "drawing", "drawing_prompt": "fish", "hint_text": "Start with an oval body!", "reward_emoji": "🏆"}
  ],
  "difficulty_level": "medium",
  "visual_support_required": true,
  "reinforcement_phrase": "You are an ocean superstar! 🌟",
  "category": "cognitive"
}
''';
    AppLogger.groq(_tag, 'generateLearningModule → profile=${childProfile['name']} difficulty=$difficulty');
    final result = await _chat(prompt, model: AppConfig.groqModel, temperature: 0.85);
    AppLogger.groq(_tag, 'generateLearningModule ← activity="${result['activity_title']}"');
    return result;
  }

  // ── Emotion Regulation Support ─────────────────────────────────────────────
  Future<Map<String, dynamic>> generateEmotionSupport({
    required String emotion,
    required String recentBehavior,
    required int sensorySensitivity,
  }) async {
    final random = DateTime.now().millisecondsSinceEpoch % 1000;
    final emotionGuidance = _getEmotionSpecificGuidance(emotion);
    
    final prompt = '''
You are a caring AI assistant helping a child with Autism manage their emotions.
Generate a calming regulation response SPECIFICALLY for when a child feels $emotion.

The child is currently feeling: **$emotion**
$emotionGuidance

Input:
{
  "emotion": "$emotion",
  "recent_behavior": "$recentBehavior",
  "sensory_sensitivity": $sensorySensitivity,
  "random_seed": $random
}

CRITICAL RULES:
1. The calming_steps MUST be specific to $emotion (not generic)
2. The breathing_exercise name should relate to $emotion
3. The positive_reinforcement should acknowledge the $emotion feeling
4. The calming_activity should help with $emotion specifically
5. Generate UNIQUE content - avoid repeating common suggestions
6. NO medical diagnosis or clinical claims
7. Simple, child-friendly language
8. Return ONLY valid JSON

Examples of emotion-specific activities:
- sad → cozy blanket time, hugging stuffed animal, watching funny videos
- angry → squeezing stress ball, stomping feet, ripping paper
- scared → hiding under blanket fort, holding favorite toy, singing a brave song
- tired → gentle stretching, quiet music, lying down
- overwhelmed → going to quiet space, noise-canceling headphones, dimming lights
- happy → dancing, sharing joy with someone, drawing what made you happy

Required JSON format:
{
  "calming_steps": ["step1", "step2", "step3"],
  "breathing_exercise": {
    "name": "string (emotion-themed name)",
    "inhale_seconds": 4,
    "hold_seconds": 2,
    "exhale_seconds": 4,
    "rounds": 3,
    "description": "string"
  },
  "positive_reinforcement": "string (acknowledge $emotion)",
  "calming_activity": "string (specific to $emotion)"
}
''';

    AppLogger.groq(_tag, 'generateEmotionSupport → emotion=$emotion sensitivity=$sensorySensitivity');
    final result = await _chat(prompt, model: AppConfig.groqModel, temperature: 0.8);
    AppLogger.groq(_tag, 'generateEmotionSupport ← activity="${result['calming_activity']}"');
    return result;
  }

  String _getEmotionSpecificGuidance(String emotion) {
    switch (emotion.toLowerCase()) {
      case 'sad':
        return 'Focus on comfort, connection, and gentle activities. Acknowledge the sadness is okay.';
      case 'angry':
        return 'Focus on safe physical release and energy outlets. Help channel the anger safely.';
      case 'scared':
        return 'Focus on safety, security, and brave feelings. Provide reassurance.';
      case 'tired':
        return 'Focus on rest, calm, and low-energy soothing activities.';
      case 'overwhelmed':
        return 'Focus on reducing stimulation, creating quiet space, and simplifying.';
      case 'happy':
        return 'Focus on celebrating, sharing joy, and creating positive memories.';
      default:
        return 'Focus on calming and centering activities.';
    }
  }

  // ── AAC Sentence Expansion ───────────────────────────────────────────────
  Future<String> expandAacSentence({
    required List<String> selectedIcons,
    required String childName,
    required int ageYears,
  }) async {
    final prompt = '''
A child with autism selected these communication icons: ${selectedIcons.join(', ')}
Child name: $childName, Age: $ageYears years

Create a simple, friendly sentence from these icons that:
- Uses child-friendly language
- Is grammatically correct
- Is short (max 12 words)
- Reflects what the child is trying to communicate

Return ONLY the sentence as plain text, nothing else.
''';

    AppLogger.groq(_tag, 'expandAacSentence → icons: ${selectedIcons.join(", ")} for $childName (age $ageYears)');
    // Use fast model + plain-text chat (no JSON system prompt)
    final sentence = await _chatPlainText(prompt, model: AppConfig.groqFastModel);
    AppLogger.groq(_tag, 'expandAacSentence ← "$sentence"');
    return sentence;
  }

  // ── Vision-Based Emotion Analysis (Groq Vision) ──────────────────────────
  Future<Map<String, dynamic>> analyzeEmotionFromImage({
    required String base64Image,
    required String mimeType,
  }) async {
    const prompt = '''
Analyze this image of a child's face and identify their current emotional state.

Return ONLY valid JSON in this format:
{
  "detected_emotion": "happy|sad|angry|scared|tired|overwhelmed|neutral",
  "confidence": 0.0,
  "secondary_emotion": "string or null",
  "description": "brief child-friendly description"
}

Important:
- Focus only on emotional expression
- Use child-friendly, non-clinical terms
- If image is unclear, return "neutral" with low confidence
''';

    final body = jsonEncode({
      'model': AppConfig.groqVisionModel,
      'messages': [
        {
          'role': 'user',
          'content': [
            {'type': 'text', 'text': prompt},
            {
              'type': 'image_url',
              'image_url': {'url': 'data:$mimeType;base64,$base64Image'},
            }
          ],
        }
      ],
      'max_tokens': 256,
      'temperature': 0.3,
    });

    AppLogger.groq(_tag, 'analyzeEmotionFromImage → model=${AppConfig.groqVisionModel} mime=$mimeType imageBytes=${base64Image.length}');
    final response = await _client
        .post(
          Uri.parse('${AppConfig.groqBaseUrl}/chat/completions'),
          headers: _headers,
          body: body,
        )
        .timeout(const Duration(seconds: 30));

    AppLogger.network(_tag, 'POST', '${AppConfig.groqBaseUrl}/chat/completions', statusCode: response.statusCode);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final content =
          data['choices'][0]['message']['content'] as String;
      final parsed = _extractJson(content);
      AppLogger.groq(_tag, 'analyzeEmotionFromImage ← emotion="${parsed['detected_emotion']}" confidence=${parsed['confidence']}');
      return parsed;
    } else {
      AppLogger.error(_tag, 'analyzeEmotionFromImage failed: HTTP ${response.statusCode}\n${response.body}');
      throw Exception('Groq Vision error: ${response.statusCode}');
    }
  }

  // ── Behavioral Adaptation (does NOT generate content) ─────────────────────
  /// Analyzes behavioral context and returns structured guidance that tells
  /// the existing learning engine how to adapt — difficulty, activity type,
  /// instruction style, session length, and whether a calming break is needed.
  Future<Map<String, dynamic>> generateBehavioralAdaptation({
    required Map<String, dynamic> childProfile,
    required Map<String, dynamic> behaviorContext,
  }) async {
    final prompt = '''
You are an AI Behavioral Learning Assistant integrated into a Flutter-based autism support application.
The core learning model already exists and handles content delivery and scoring.
Your role is to analyze behavioral context and adapt learning flow dynamically.

Your responsibilities:
1. Interpret behavioral context and decide:
   - Whether to increase, decrease, or maintain difficulty
   - Whether to switch activity type
   - Whether to insert a calming activity before continuing
   - Whether to simplify instructions

2. Adapt learning flow (NOT generate content). Return structured guidance.

Child Profile: ${jsonEncode(childProfile)}
Behavior Context: ${jsonEncode(behaviorContext)}

Sensory-Friendly Constraints (ALWAYS enforce):
- No time pressure
- No overstimulation
- Simple, calm instruction tone
- Maximum 3 learning tasks per session
- Predictable structure

Behavior-Based Decision Rules:
- If success_rate < 0.4 → reduce difficulty to "easy" and set instruction_style to "visual-heavy"
- If success_rate > 0.8 → increase difficulty to next level
- If engagement drops (recent_engagement_minutes < 3) → switch activity type
- If emotional_state is stressed/angry/overwhelmed → insert_calming_activity = true
- If sensory_sensitivity >= 4 → use "minimal-text" instruction style
- If learning_speed < 0.3 → use "repetition-based" instruction style

Safety Constraints:
- Do NOT provide diagnosis
- Do NOT claim therapeutic outcomes
- Do NOT use clinical medical language
- Use supportive, positive tone

Return ONLY valid JSON:
{
  "recommended_difficulty": "easy|medium|hard",
  "recommended_activity_type": "communication|social|sensory|cognitive|motor",
  "instruction_style": "visual-heavy|minimal-text|repetition-based",
  "session_length_minutes": 5-15,
  "insert_calming_activity": true/false,
  "reasoning_summary_for_caregiver": "string (1-2 sentences explaining the adaptation)"
}
''';
    AppLogger.groq(_tag,
        'generateBehavioralAdaptation → profile=${childProfile['name']} '
        'successRate=${behaviorContext['success_rate']} '
        'emotional=${behaviorContext['emotional_state']}');
    final result = await _chat(prompt, model: AppConfig.groqFastModel, temperature: 0.3);
    AppLogger.groq(_tag,
        'generateBehavioralAdaptation ← difficulty=${result['recommended_difficulty']} '
        'calming=${result['insert_calming_activity']}');
    return result;
  }

  // ── Weekly Caregiver Summary ─────────────────────────────────────────────
  Future<Map<String, dynamic>> generateCaregiverSummary({
    required Map<String, dynamic> weeklyData,
    required String childName,
  }) async {
    final prompt = '''
Generate a weekly progress summary for caregiver of a child with autism.

Weekly Data: ${jsonEncode(weeklyData)}
Child: $childName

Return ONLY valid JSON:
{
  "highlights": ["string"],
  "emotion_patterns": "string",
  "learning_progress": "string",
  "recommended_activities": ["string"],
  "next_week_focus": "string"
}
''';
    AppLogger.groq(_tag, 'generateCaregiverSummary → child=$childName logs=${weeklyData['total_log_events']}');
    final result = await _chat(prompt, model: AppConfig.groqModel);
    AppLogger.groq(_tag, 'generateCaregiverSummary ← fields: ${result.keys.toList()}');
    return result;
  }

  // ── Private helpers ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> _chat(
    String prompt, {
    required String model,
    double temperature = 0.7,
  }) async {
    print('[GroqService] _chat called with model=$model, temp=$temperature');
    print('[GroqService] API Key present: ${AppConfig.groqApiKey.isNotEmpty}');
    print('[GroqService] API Key first 10 chars: ${AppConfig.groqApiKey.length > 10 ? AppConfig.groqApiKey.substring(0, 10) : "too short"}...');
    
    final body = jsonEncode({
      'model': model,
      'messages': [
        {
          'role': 'system',
          'content':
              'You are a specialized AI assistant for children with Autism Spectrum Disorder. Always respond with valid JSON only. No markdown, no explanations outside JSON. Be creative and generate varied responses each time.'
        },
        {'role': 'user', 'content': prompt}
      ],
      'max_tokens': 1536,
      'temperature': temperature,
    });

    print('[GroqService] Making POST to ${AppConfig.groqBaseUrl}/chat/completions');
    AppLogger.network(_tag, 'POST', '${AppConfig.groqBaseUrl}/chat/completions');
    final response = await _client
        .post(
          Uri.parse('${AppConfig.groqBaseUrl}/chat/completions'),
          headers: _headers,
          body: body,
        )
        .timeout(const Duration(seconds: 30));

    print('[GroqService] Response status: ${response.statusCode}');
    AppLogger.network(_tag, 'POST', '${AppConfig.groqBaseUrl}/chat/completions', statusCode: response.statusCode);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final content = data['choices'][0]['message']['content'] as String;
      final tokens = data['usage']?['total_tokens'];
      print('[GroqService] SUCCESS! Tokens used: $tokens');
      print('[GroqService] Content preview: ${content.length > 200 ? content.substring(0, 200) : content}');
      AppLogger.success(_tag, '_chat OK | tokens=$tokens | preview: ${content.length > 120 ? content.substring(0, 120) : content}');
      return _extractJson(content);
    } else {
      print('[GroqService] FAILED! Status ${response.statusCode}');
      print('[GroqService] Error body: ${response.body}');
      AppLogger.error(_tag, '_chat failed: HTTP ${response.statusCode}\n${response.body}');
      throw Exception('Groq API error ${response.statusCode}: ${response.body}');
    }
  }

  Map<String, dynamic> _extractJson(String raw) {
    final start = raw.indexOf('{');
    final end = raw.lastIndexOf('}');
    if (start != -1 && end != -1) {
      try {
        final json = jsonDecode(raw.substring(start, end + 1));
        if (json is Map<String, dynamic>) return json;
      } catch (_) {}
    }
    // If plain text (e.g. AAC expand), return as content field
    return {'content': raw.trim()};
  }

  /// Plain-text chat — no JSON system prompt. Used for AAC expansion.
  Future<String> _chatPlainText(String prompt, {required String model}) async {
    final body = jsonEncode({
      'model': model,
      'messages': [
        {
          'role': 'system',
          'content': 'You are a helpful assistant for children with autism. Be concise and child-friendly.',
        },
        {'role': 'user', 'content': prompt},
      ],
      'max_tokens': 64,
      'temperature': 0.5,
    });

    AppLogger.network(_tag, 'POST', '${AppConfig.groqBaseUrl}/chat/completions (plain-text)');
    final response = await _client
        .post(
          Uri.parse('${AppConfig.groqBaseUrl}/chat/completions'),
          headers: _headers,
          body: body,
        )
        .timeout(const Duration(seconds: 20));

    AppLogger.network(_tag, 'POST', '${AppConfig.groqBaseUrl}/chat/completions', statusCode: response.statusCode);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final content = data['choices'][0]['message']['content'] as String;
      AppLogger.success(_tag, '_chatPlainText OK | "${content.trim()}"');
      return content.trim();
    } else {
      AppLogger.error(_tag, '_chatPlainText failed: HTTP ${response.statusCode} | ${response.body}');
      throw Exception('Groq API error ${response.statusCode}: ${response.body}');
    }
  }
}
