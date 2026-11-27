import 'package:flutter_tts/flutter_tts.dart';
import 'package:get/get.dart';

import '../utils/app_logger.dart';

/// Read-aloud. Picks Bangla or English voice from the text itself.
class SpeechService extends GetxService {
  final FlutterTts _tts = FlutterTts();
  final RxnString speakingId = RxnString();

  static final _bangla = RegExp(r'[ঀ-৿]');

  @override
  void onInit() {
    super.onInit();
    _tts.setCompletionHandler(() => speakingId.value = null);
    _tts.setCancelHandler(() => speakingId.value = null);
    _tts.setErrorHandler((_) => speakingId.value = null);
  }

  Future<void> toggle(String id, String text) async {
    if (speakingId.value == id) return stop();
    await stop();
    try {
      final isBangla = _bangla.hasMatch(text);
      final lang = isBangla ? 'bn-BD' : 'en-US';
      final ok = await _tts.isLanguageAvailable(lang);
      await _tts.setLanguage(
        ok == true ? lang : (isBangla ? 'bn-IN' : 'en-US'),
      );
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
      speakingId.value = id;
      await _tts.speak(text);
    } catch (e) {
      AppLogger.error('TTS failed', e);
      speakingId.value = null;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
    speakingId.value = null;
  }

  @override
  void onClose() {
    _tts.stop();
    super.onClose();
  }
}
