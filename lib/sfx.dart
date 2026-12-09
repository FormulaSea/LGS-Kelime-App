import 'package:audioplayers/audioplayers.dart';

/// Kısa ses efektleri: ok (doğru), no (yanlış), tick (eşleşme), win (ders sonu).
class Sfx {
  static bool enabled = true;
  static final Map<String, AudioPlayer> _players = {};

  static Future<void> play(String name) async {
    if (!enabled) return;
    try {
      final p = _players.putIfAbsent(name, () => AudioPlayer());
      await p.stop();
      await p.play(AssetSource('sfx/$name.wav'));
    } catch (_) {
      // Ses çalınamazsa ders akışı etkilenmesin.
    }
  }
}
