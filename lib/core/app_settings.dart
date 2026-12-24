import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted app settings (Sprint 10).
class AppSettings {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  bool voiceAnnouncements = true;
  bool haptics = true;
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      voiceAnnouncements = prefs.getBool('voiceAnnouncements') ?? true;
      haptics = prefs.getBool('haptics') ?? true;
    } catch (_) {
      // Defaults remain if storage is unavailable.
    }
  }

  Future<void> save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('voiceAnnouncements', voiceAnnouncements);
      await prefs.setBool('haptics', haptics);
    } catch (_) {}
  }
}

/// Speaks public announcements from the HOST phone only (Sprint 10),
/// so the room hears one narrator voice, not ten.
class Announcer {
  Announcer({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  String _lastSpoken = '';
  bool _configured = false;

  /// Speaks [text] if voice is enabled and it is not a repeat.
  /// Returns true when speech was started.
  Future<bool> announce(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || trimmed == _lastSpoken) return false;
    if (!AppSettings.instance.voiceAnnouncements) return false;
    _lastSpoken = trimmed;
    try {
      if (!_configured) {
        _configured = true;
        await _tts.setLanguage('en-US');
        await _tts.setSpeechRate(0.45);
        await _tts.setPitch(0.85);
      }
      await _tts.stop();
      await _tts.speak(trimmed);
      return true;
    } catch (_) {
      return false;
    }
  }

  void reset() => _lastSpoken = '';
}
