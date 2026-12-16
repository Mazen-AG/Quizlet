import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Text-to-speech and speech recognition for the whole app.
///
/// The plugins are created only when they are first used, so screens can
/// show the voice buttons without starting anything. Tests replace
/// [instance] with a fake.
class VoiceService extends ChangeNotifier {
  VoiceService();

  static VoiceService _instance = VoiceService();
  static VoiceService get instance => _instance;
  @visibleForTesting
  static set instance(VoiceService value) => _instance = value;

  FlutterTts? _tts;
  SpeechToText? _speech;
  Future<bool>? _speechReady;
  Completer<String?>? _heard;
  bool _listening = false;
  bool _readAloud = false;

  /// Whether the question screen reads every new question by itself.
  bool get readAloud => _readAloud;
  set readAloud(bool value) {
    if (_readAloud == value) return;
    _readAloud = value;
    if (!value) unawaited(stopSpeaking());
    notifyListeners();
  }

  bool get isListening => _listening;

  Future<FlutterTts> _speaker() async {
    final existing = _tts;
    if (existing != null) return existing;
    final tts = FlutterTts();
    await tts.setLanguage('en-US');
    await tts.setSpeechRate(0.5);
    await tts.awaitSpeakCompletion(true);
    return _tts = tts;
  }

  /// Reads [text] aloud and completes when it has been spoken.
  Future<void> speak(String text) async {
    try {
      final tts = await _speaker();
      await tts.stop();
      await tts.speak(text);
    } catch (error) {
      debugPrint('Text-to-speech is unavailable: $error');
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts?.stop();
    } catch (error) {
      debugPrint('Could not stop speaking: $error');
    }
  }

  Future<bool> _startSpeech() {
    return _speechReady ??= () async {
      final speech = SpeechToText();
      _speech = speech;
      try {
        return await speech.initialize(
          onError: (error) {
            debugPrint('Speech recognition error: ${error.errorMsg}');
            _finishListening(null);
          },
          onStatus: (status) {
            if (status == 'done' || status == 'notListening') {
              // On Android the final words can arrive just after this.
              final session = _heard;
              Timer(const Duration(milliseconds: 800), () {
                if (identical(_heard, session)) _finishListening(null);
              });
            }
          },
        );
      } catch (error) {
        debugPrint('Speech recognition is unavailable: $error');
        return false;
      }
    }();
  }

  /// Listens once and returns what the player said, or null if nothing was
  /// understood. Asks for the microphone permission the first time.
  Future<String?> listenOnce({
    Duration listenFor = const Duration(seconds: 8),
  }) async {
    if (_listening) return null;
    await stopSpeaking();
    if (!await _startSpeech()) {
      _speechReady = null;
      throw const VoiceUnavailable();
    }
    final heard = Completer<String?>();
    _heard = heard;
    _listening = true;
    notifyListeners();
    try {
      await _speech!.listen(
        onResult: (result) {
          if (result.finalResult) _finishListening(result.recognizedWords);
        },
        listenFor: listenFor,
        pauseFor: const Duration(seconds: 3),
        localeId: 'en_US',
      );
    } catch (error) {
      debugPrint('Could not start listening: $error');
      _finishListening(null);
    }
    return heard.future.timeout(
      listenFor + const Duration(seconds: 2),
      onTimeout: () {
        unawaited(stopListening());
        return null;
      },
    );
  }

  Future<void> stopListening() async {
    try {
      await _speech?.stop();
    } catch (error) {
      debugPrint('Could not stop listening: $error');
    }
    _finishListening(null);
  }

  void _finishListening(String? words) {
    final heard = _heard;
    if (heard != null && !heard.isCompleted) {
      final text = words?.trim();
      heard.complete(text == null || text.isEmpty ? null : text);
    }
    if (_listening) {
      _listening = false;
      notifyListeners();
    }
  }
}

/// Thrown when the device has no speech recognition or the microphone
/// permission was refused.
class VoiceUnavailable implements Exception {
  const VoiceUnavailable();

  String get message =>
      'Voice input is not available. Check the microphone permission.';

  @override
  String toString() => message;
}
