import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'session.dart';

/// General Academic tasarım sisteminden türetilen renkler. Açık ve koyu
/// tema ile seçilebilir vurgu rengi var; renkler `C` üzerinden okunur.
class Palette {
  final bool dark;
  final Color bg, surface2, paper, line, line2, ink, muted, sl;
  final Color ok, okSoft, okMid, bad, badSoft, warn, onTone;
  const Palette({
    required this.dark,
    required this.bg,
    required this.surface2,
    required this.paper,
    required this.line,
    required this.line2,
    required this.ink,
    required this.muted,
    required this.sl,
    required this.ok,
    required this.okSoft,
    required this.okMid,
    required this.bad,
    required this.badSoft,
    required this.warn,
    required this.onTone,
  });
}

const Palette _light = Palette(
  dark: false,
  bg: Color(0xFFFAF9F7),
  surface2: Color(0xFFF0EEE9),
  paper: Color(0xFFFFFFFF),
  line: Color(0xFFE7E4DD),
  line2: Color(0xFFD4D0C7),
  ink: Color(0xFF141414),
  muted: Color(0xFF6A665E),
  sl: Color(0xFF57534C),
  ok: Color(0xFF2E7A4B),
  okSoft: Color(0xFFE6F1E9),
  okMid: Color(0xFFA9CDB5),
  bad: Color(0xFFB3261E),
  badSoft: Color(0xFFF8E7E4),
  warn: Color(0xFF9A5B0A),
  onTone: Color(0xFFFFFFFF),
);

const Palette _dark = Palette(
  dark: true,
  bg: Color(0xFF171615),
  surface2: Color(0xFF262422),
  paper: Color(0xFF201E1D),
  line: Color(0xFF34312E),
  line2: Color(0xFF4A4642),
  ink: Color(0xFFF2EFEA),
  muted: Color(0xFFA39E95),
  sl: Color(0xFFBDB7AD),
  ok: Color(0xFF6CC08B),
  okSoft: Color(0xFF1F3327),
  okMid: Color(0xFF3B6B4C),
  bad: Color(0xFFF08A80),
  badSoft: Color(0xFF3A2220),
  warn: Color(0xFFE0A458),
  onTone: Color(0xFF171615),
);

class Tone {
  final Color color;
  final Color soft;
  const Tone(this.color, this.soft);
}

class _TonePair {
  final Tone light;
  final Tone dark;
  const _TonePair(this.light, this.dark);
}

const Map<String, _TonePair> _tones = {
  'crimson': _TonePair(Tone(Color(0xFFB4233C), Color(0xFFF6DDE2)),
      Tone(Color(0xFFF27A90), Color(0xFF45222A))),
  'pink': _TonePair(Tone(Color(0xFFC2257A), Color(0xFFF8DDEC)),
      Tone(Color(0xFFF58CC2), Color(0xFF46213A))),
  'blue': _TonePair(Tone(Color(0xFF2456C7), Color(0xFFDEE6F8)),
      Tone(Color(0xFF8FB0FF), Color(0xFF1F2B4A))),
  'violet': _TonePair(Tone(Color(0xFF6B3FC2), Color(0xFFE8E0F7)),
      Tone(Color(0xFFB79CFF), Color(0xFF2E2548))),
  'teal': _TonePair(Tone(Color(0xFF0E7480), Color(0xFFD8ECEE)),
      Tone(Color(0xFF5CC7D1), Color(0xFF16363A))),
  'amber': _TonePair(Tone(Color(0xFF8A5A00), Color(0xFFF3E6C8)),
      Tone(Color(0xFFE3B25A), Color(0xFF3A2E14))),
};

/// Kullanıcının seçebileceği vurgu renkleri.
const Map<String, String> accentNames = {
  'crimson': 'Kırmızı',
  'pink': 'Pembe',
  'blue': 'Mavi',
  'violet': 'Mor',
  'teal': 'Turkuaz',
};

class C {
  static Palette _p = _light;
  static String _accent = 'crimson';

  static void apply({required bool dark, required String accent}) {
    _p = dark ? _dark : _light;
    _accent = _tones.containsKey(accent) ? accent : 'crimson';
  }

  static bool get dark => _p.dark;
  static String get accent => _accent;
  static Tone tone(String name) {
    final t = _tones[name] ?? _tones['crimson']!;
    return _p.dark ? t.dark : t.light;
  }

  /// Önizleme için: verilen vurgu renginin o anki temadaki tonu.
  static Color accentColor(String name) => tone(name).color;

  /// Açık temada zemin, vurgu renginin çok açık bir tonuna çekilir; kartlar beyaz kalır.
  static Color get bg =>
      _p.dark ? _p.bg : Color.lerp(_p.bg, tone(_accent).soft, 0.4)!;
  static Color get surface2 => _p.surface2;
  static Color get paper => _p.paper;
  static Color get line => _p.line;
  static Color get line2 => _p.line2;
  static Color get ink => _p.ink;
  static Color get muted => _p.muted;
  static Color get sl => _p.sl;
  static Color get ok => _p.ok;
  static Color get okSoft => _p.okSoft;
  static Color get okMid => _p.okMid;
  static Color get bad => _p.bad;
  static Color get badSoft => _p.badSoft;
  static Color get warn => _p.warn;

  /// Vurgu ya da ton rengi üstündeki yazı.
  static Color get onTone => _p.onTone;

  /// Seçili vurgu rengi (adı tarihsel olarak "crimson").
  static Color get crimson => tone(_accent).color;
  static Color get crimsonSoft => tone(_accent).soft;
  static Color get blue => tone('blue').color;
  static Color get violet => tone('violet').color;
  static Color get teal => tone('teal').color;
  static Color get amber => tone('amber').color;

  /// "Sıradaki" kartının buzlu örtüsü.
  static Color get veil => _p.dark
      ? const Color.fromRGBO(32, 30, 29, 0.72)
      : const Color.fromRGBO(255, 255, 255, 0.62);
}

Tone get toneCrimson => C.tone(C.accent);
Tone get toneBlue => C.tone('blue');
Tone get toneViolet => C.tone('violet');
Tone get toneTeal => C.tone('teal');
Tone get toneAmber => C.tone('amber');

/// Her soru tipinin kendi rengi var.
Tone toneFor(QKind k) {
  switch (k) {
    case QKind.bosluk:
    case QKind.cumle:
      return toneBlue;
    case QKind.hangiAnlam:
      return toneViolet;
    case QKind.esle:
    case QKind.harf:
      return toneTeal;
    case QKind.tdkAnlam:
      return toneAmber;
    case QKind.anlam:
    case QKind.kelime:
      return toneCrimson;
    case QKind.turBul:
    case QKind.tanimBul:
      return toneViolet;
    case QKind.ayirt:
    case QKind.ipucu:
      return toneAmber;
    case QKind.cumleBul:
      return toneBlue;
    case QKind.paragraf:
      return toneTeal;
  }
}

String kickerFor(QKind k) {
  switch (k) {
    case QKind.bosluk:
      return 'DEYİMDE BOŞLUK';
    case QKind.cumle:
      return 'CÜMLEDE BOŞLUK';
    case QKind.hangiAnlam:
      return 'HANGİ ANLAMDA?';
    case QKind.esle:
      return 'EŞLEŞTİR';
    case QKind.harf:
      return 'HARF DİZ';
    case QKind.tdkAnlam:
      return 'TDK SÖZLÜK';
    case QKind.anlam:
      return 'ANLAMI BUL';
    case QKind.kelime:
      return 'SÖZCÜĞÜ BUL';
    case QKind.turBul:
      return 'CÜMLENİN ANLAMI';
    case QKind.ayirt:
      return 'HANGİSİ?';
    case QKind.cumleBul:
      return 'CÜMLEYİ BUL';
    case QKind.tanimBul:
      return 'TANIM';
    case QKind.ipucu:
      return 'İPUCU';
    case QKind.paragraf:
      return 'PARAGRAF';
  }
}

class T {
  static TextStyle display(double size, {Color? color, FontWeight w = FontWeight.w500}) =>
      GoogleFonts.interTight(
          fontSize: size,
          fontWeight: w,
          color: color ?? C.ink,
          height: 1.1,
          letterSpacing: -0.02 * size);
  static TextStyle sans(double size, {Color? color, FontWeight w = FontWeight.w400, double h = 1.45}) =>
      GoogleFonts.inter(fontSize: size, fontWeight: w, color: color ?? C.ink, height: h);
  static TextStyle serif(double size, {Color? color, FontWeight w = FontWeight.w400, double h = 1.5}) =>
      GoogleFonts.sourceSerif4(
          fontSize: size, fontWeight: w, color: color ?? C.ink, height: h);
  static TextStyle mono(double size, {Color? color, FontWeight w = FontWeight.w500}) =>
      GoogleFonts.jetBrainsMono(fontSize: size, fontWeight: w, color: color ?? C.muted);
}

ThemeData buildTheme() {
  final brightness = C.dark ? Brightness.dark : Brightness.light;
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: C.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: C.crimson, brightness: brightness)
        .copyWith(primary: C.crimson, onPrimary: C.onTone, surface: C.bg, onSurface: C.ink),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
  return base.copyWith(
    textTheme: GoogleFonts.interTextTheme(base.textTheme)
        .apply(bodyColor: C.ink, displayColor: C.ink),
    dividerColor: C.line,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.paper,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: C.line2)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: C.line2)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: C.crimson, width: 2)),
    ),
  );
}
