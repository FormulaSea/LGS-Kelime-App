import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'session.dart';

/// General Academic tasarım sisteminin Light teması; vurgu Crimson.
class C {
  static const bg = Color(0xFFFAF9F7);
  static const surface2 = Color(0xFFF0EEE9);
  static const paper = Color(0xFFFFFFFF);
  static const line = Color(0xFFE7E4DD);
  static const line2 = Color(0xFFD4D0C7);
  static const ink = Color(0xFF141414);
  static const muted = Color(0xFF6A665E);
  static const sl = Color(0xFF57534C);
  static const ok = Color(0xFF2E7A4B);
  static const okSoft = Color(0xFFE6F1E9);
  static const okMid = Color(0xFFA9CDB5);
  static const bad = Color(0xFFB3261E);
  static const badSoft = Color(0xFFF8E7E4);
  static const warn = Color(0xFF9A5B0A);

  static const crimson = Color(0xFFB4233C);
  static const crimsonSoft = Color(0xFFF6DDE2);
  static const blue = Color(0xFF2456C7);
  static const blueSoft = Color(0xFFDEE6F8);
  static const violet = Color(0xFF6B3FC2);
  static const violetSoft = Color(0xFFE8E0F7);
  static const teal = Color(0xFF0E7480);
  static const tealSoft = Color(0xFFD8ECEE);
  static const amber = Color(0xFF8A5A00);
  static const amberSoft = Color(0xFFF3E6C8);
  static const pink = Color(0xFFFF7EB3);
  static const sky = Color(0xFF6EA8FF);
  static const mint = Color(0xFF4FD1A5);
}

class Tone {
  final Color color;
  final Color soft;
  const Tone(this.color, this.soft);
}

const toneCrimson = Tone(C.crimson, C.crimsonSoft);
const toneBlue = Tone(C.blue, C.blueSoft);
const toneViolet = Tone(C.violet, C.violetSoft);
const toneTeal = Tone(C.teal, C.tealSoft);
const toneAmber = Tone(C.amber, C.amberSoft);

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
  }
}

class T {
  static TextStyle display(double size, {Color color = C.ink, FontWeight w = FontWeight.w500}) =>
      GoogleFonts.interTight(
          fontSize: size, fontWeight: w, color: color, height: 1.1, letterSpacing: -0.02 * size);
  static TextStyle sans(double size, {Color color = C.ink, FontWeight w = FontWeight.w400, double h = 1.45}) =>
      GoogleFonts.inter(fontSize: size, fontWeight: w, color: color, height: h);
  static TextStyle serif(double size, {Color color = C.ink, FontWeight w = FontWeight.w400, double h = 1.5}) =>
      GoogleFonts.sourceSerif4(fontSize: size, fontWeight: w, color: color, height: h);
  static TextStyle mono(double size, {Color color = C.muted, FontWeight w = FontWeight.w500}) =>
      GoogleFonts.jetBrainsMono(fontSize: size, fontWeight: w, color: color);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: C.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: C.crimson,
      brightness: Brightness.light,
    ).copyWith(primary: C.crimson, surface: C.bg, onSurface: C.ink),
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
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: C.line2)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: C.line2)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: C.crimson, width: 2)),
    ),
  );
}
