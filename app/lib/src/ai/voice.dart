// Voice in/out behind a small interface (tests use a fake).
// Mic is never open while speaking: the screen stops listening before
// speak() and only listens again after speak() completes.
import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

abstract class VoiceIO {
  /// The phone's own Tamil speech-recognition id (e.g. ta_IN or ta-IN).
  String get tamilLocale => 'ta_IN';

  /// Returns what works on this phone.
  Future<({bool listen, bool speakTamil})> init();

  /// [onWords] gets partial text; [isFinal] true once. [onEnd] when the mic closes.
  Future<void> listen({
    required String localeId,
    required void Function(String words, bool isFinal) onWords,
    required void Function() onEnd,
  });
  Future<void> stopListening();

  /// Completes when the phone finished speaking.
  Future<void> speak(String text, {required bool tamil});
  Future<void> stopSpeaking();
}

class DeviceVoice extends VoiceIO {
  final _stt = SpeechToText();
  final _tts = FlutterTts();
  void Function()? _onEnd;
  String _tamilLocale = 'ta_IN';

  @override
  String get tamilLocale => _tamilLocale;

  @override
  Future<({bool listen, bool speakTamil})> init() async {
    var listen = false;
    try {
      listen = await _stt.initialize(
        onStatus: (s) {
          if (s == 'done' || s == 'notListening') {
            final cb = _onEnd;
            _onEnd = null;
            cb?.call();
          }
        },
        onError: (_) {
          final cb = _onEnd;
          _onEnd = null;
          cb?.call();
        },
      );
    } catch (_) {}
    if (listen) {
      // Use the recogniser's real Tamil id; a wrong id makes Android fall
      // back to English and write Tamil speech in English letters.
      try {
        final ids = [for (final l in await _stt.locales()) l.localeId];
        _tamilLocale = ids.firstWhere(
          (i) => i.toLowerCase().replaceAll('-', '_') == 'ta_in',
          orElse: () => ids.firstWhere((i) => i.toLowerCase().startsWith('ta'), orElse: () => 'ta_IN'),
        );
      } catch (_) {}
    }
    var tamil = false;
    try {
      await _tts.awaitSpeakCompletion(true);
      // isLanguageAvailable often says "no" although Google's Tamil voice
      // works, so also look at the voice list and try selecting Tamil.
      tamil = (await _tts.isLanguageAvailable('ta-IN')) == true;
      if (!tamil) {
        final langs = await _tts.getLanguages;
        if (langs is List) tamil = langs.any((l) => '$l'.toLowerCase().startsWith('ta'));
      }
      if (!tamil) tamil = (await _tts.setLanguage('ta-IN')) == 1;
      await _tts.setSpeechRate(0.5); // clear but not slow
    } catch (_) {}
    return (listen: listen, speakTamil: tamil);
  }

  @override
  Future<void> listen({
    required String localeId,
    required void Function(String words, bool isFinal) onWords,
    required void Function() onEnd,
  }) async {
    _onEnd = onEnd;
    await _stt.listen(
      onResult: (r) => onWords(r.recognizedWords, r.finalResult),
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenMode: ListenMode.dictation,
        partialResults: true,
        cancelOnError: true,
        pauseFor: const Duration(seconds: 3),
        listenFor: const Duration(seconds: 30),
      ),
    );
  }

  @override
  Future<void> stopListening() => _stt.stop();

  @override
  Future<void> speak(String text, {required bool tamil}) async {
    await _tts.setLanguage(tamil ? 'ta-IN' : 'en-IN');
    await _tts.speak(text);
  }

  @override
  Future<void> stopSpeaking() async => _tts.stop();
}
