import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  final FlutterTts _tts = FlutterTts();
  bool _enabled = true;
  double _volume = 0.8;
  double _rate = 0.45;
  double _pitch = 1.1;

  Future<void> init() async {
    await _tts.setLanguage('en-US');
    await _tts.setVolume(_volume);
    await _tts.setSpeechRate(_rate);
    await _tts.setPitch(_pitch);
    await _tts.awaitSpeakCompletion(true);
  }

  void configure({bool? enabled, double? volume, double? rate, double? pitch}) {
    if (enabled != null) _enabled = enabled;
    if (volume != null) {
      _volume = volume;
      _tts.setVolume(volume);
    }
    if (rate != null) {
      _rate = rate;
      _tts.setSpeechRate(rate);
    }
    if (pitch != null) {
      _pitch = pitch;
      _tts.setPitch(pitch);
    }
  }

  Future<void> speak(String text) async {
    if (!_enabled || text.isEmpty) return;
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> stop() async => await _tts.stop();

  bool get isEnabled => _enabled;
}
