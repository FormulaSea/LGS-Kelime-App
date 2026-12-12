import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Kutu: Söz Kutusu'nun maskotu. Uygulama ikonundaki kutunun kendisi;
/// bildiği sözcükleri kart olarak içinde saklar.
enum MascotMood { happy, sad, sleepy, party }

class Mascot extends StatelessWidget {
  final MascotMood mood;
  final double size;

  /// true ise ilk görünüşte küçükten büyüyerek gelir.
  final bool pop;
  const Mascot({super.key, this.mood = MascotMood.happy, this.size = 96, this.pop = false});

  @override
  Widget build(BuildContext context) {
    final label = switch (mood) {
      MascotMood.happy => 'Kutu gülümsüyor',
      MascotMood.sad => 'Kutu üzgün',
      MascotMood.sleepy => 'Kutu uyukluyor',
      MascotMood.party => 'Kutu kutluyor',
    };
    final paint = CustomPaint(
      size: Size.square(size),
      painter: _KutuPainter(mood),
    );
    final child = Semantics(label: label, image: true, child: paint);
    if (!pop) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(mood),
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.elasticOut,
      builder: (context, v, c) => Transform.scale(scale: v, child: c),
      child: child,
    );
  }
}

const _ink = Color(0xFF2A1A20);
const _body = Color(0xFFB4233C);
const _bodyDark = Color(0xFF8E1B30);
const _band = Color(0xFFC93A52);
const _lid = Color(0xFFE0566F);
const _lidMark = Color(0xFFF6DDE2);
const _cheek = Color(0xBFFF7EB3);
const _blue = Color(0xFF6EA8FF);
const _mint = Color(0xFF4FD1A5);
const _pinkLine = Color(0xFFF1C9D2);

class _KutuPainter extends CustomPainter {
  final MascotMood mood;
  _KutuPainter(this.mood);

  Paint _fill(Color c) => Paint()
    ..color = c
    ..isAntiAlias = true;
  Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  void _rrect(Canvas c, double x, double y, double w, double h, double r, Paint p) =>
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), p);

  void _rotated(Canvas c, double deg, double cx, double cy, void Function() draw) {
    c.save();
    c.translate(cx, cy);
    c.rotate(deg * math.pi / 180);
    c.translate(-cx, -cy);
    draw();
    c.restore();
  }

  void _star(Canvas c, double cx, double cy, Color col) {
    final p = Path()
      ..moveTo(cx, cy - 9)
      ..lineTo(cx + 3, cy - 3)
      ..lineTo(cx + 9, cy)
      ..lineTo(cx + 3, cy + 3)
      ..lineTo(cx, cy + 9)
      ..lineTo(cx - 3, cy + 3)
      ..lineTo(cx - 9, cy)
      ..lineTo(cx - 3, cy - 3)
      ..close();
    c.drawPath(p, _fill(col));
  }

  void _z(Canvas c, String t, double x, double baseline, double fs) {
    final tp = TextPainter(
      text: TextSpan(
          text: t,
          style: TextStyle(
              color: const Color(0xFF6B3FC2), fontSize: fs, fontWeight: FontWeight.w700)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(x, baseline - fs * 0.85));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = canvas;
    c.save();
    c.scale(size.width / 200, size.height / 200);

    // gölge
    c.drawOval(Rect.fromCenter(center: const Offset(100, 188), width: 104, height: 14),
        _fill(const Color(0x14000000)));

    // kapaktan fırlayan kartlar
    if (mood == MascotMood.happy || mood == MascotMood.party) {
      final y = mood == MascotMood.party ? 14.0 : 26.0;
      _rotated(c, -16, 83, y + 32, () => _rrect(c, 66, y + 6, 34, 52, 9, _fill(_blue)));
      _rotated(c, 14, 117, y + 32, () => _rrect(c, 100, y + 6, 34, 52, 9, _fill(_mint)));
      _rrect(c, 84, y - 4, 32, 54, 9, _fill(Colors.white));
      _rrect(c, 84, y - 4, 32, 54, 9, _stroke(_pinkLine, 2));
      _rrect(c, 92, y + 6, 16, 5, 2.5, _fill(_body));
      _rrect(c, 92, y + 16, 12, 4, 2, _fill(_pinkLine));
    }
    if (mood == MascotMood.party) {
      _star(c, 34, 40, const Color(0xFFF5B83D));
      _star(c, 166, 46, _blue);
      _star(c, 28, 96, _mint);
      _star(c, 172, 100, const Color(0xFFFF7EB3));
    }

    // kollar
    final arm = _stroke(_body, 12);
    if (mood == MascotMood.party) {
      c.drawPath(Path()..moveTo(44, 118)..quadraticBezierTo(24, 100, 26, 80), arm);
      c.drawPath(Path()..moveTo(156, 118)..quadraticBezierTo(176, 100, 174, 80), arm);
    } else if (mood == MascotMood.happy) {
      c.drawPath(Path()..moveTo(156, 128)..quadraticBezierTo(178, 116, 176, 96), arm);
    }

    // ayaklar, gövde, kuşak
    _rrect(c, 62, 166, 24, 16, 8, _fill(_bodyDark));
    _rrect(c, 114, 166, 24, 16, 8, _fill(_bodyDark));
    _rrect(c, 40, 78, 120, 98, 30, _fill(_body));
    _rrect(c, 52, 148, 96, 16, 8, _fill(_band));

    // kapak
    final lidDeg = switch (mood) {
      MascotMood.happy => -10.0,
      MascotMood.party => -28.0,
      _ => 0.0,
    };
    _rotated(c, lidDeg, 46, 80, () {
      _rrect(c, 30, 62, 140, 30, 15, _fill(_lid));
      _rrect(c, 88, 70, 24, 8, 4, _fill(_lidMark));
    });

    // yüz
    final ink = _fill(_ink);
    final white = _fill(Colors.white);
    switch (mood) {
      case MascotMood.happy:
      case MascotMood.party:
        for (final x in [78.0, 122.0]) {
          c.drawOval(Rect.fromCenter(center: Offset(x, 118), width: 18, height: 22), ink);
          c.drawCircle(Offset(x + 3, 113), 3.2, white);
        }
        final mouth = Path()..moveTo(88, 134)..quadraticBezierTo(100, 148, 112, 134);
        if (mood == MascotMood.party) {
          c.drawPath(Path.from(mouth)..close(), _fill(const Color(0xFFFF7EB3)));
        }
        c.drawPath(mouth, _stroke(_ink, 4.5));
        break;
      case MascotMood.sad:
        for (final x in [78.0, 122.0]) {
          c.drawOval(Rect.fromCenter(center: Offset(x, 120), width: 16, height: 18), ink);
          c.drawCircle(Offset(x + 2, 117), 2.6, white);
        }
        c.drawLine(const Offset(68, 104), const Offset(86, 110), _stroke(_ink, 4));
        c.drawLine(const Offset(132, 104), const Offset(114, 110), _stroke(_ink, 4));
        c.drawPath(Path()..moveTo(90, 142)..quadraticBezierTo(100, 134, 110, 142),
            _stroke(_ink, 4.5));
        c.drawPath(
            Path()
              ..moveTo(128, 130)
              ..quadraticBezierTo(132, 138, 128, 142)
              ..quadraticBezierTo(124, 138, 128, 130)
              ..close(),
            _fill(_blue));
        break;
      case MascotMood.sleepy:
        for (final x in [78.0, 122.0]) {
          c.drawPath(Path()..moveTo(x - 9, 120)..quadraticBezierTo(x, 126, x + 9, 120),
              _stroke(_ink, 4));
        }
        c.drawOval(Rect.fromCenter(center: const Offset(100, 140), width: 12, height: 8), ink);
        _z(c, 'z', 150, 58, 22);
        _z(c, 'z', 166, 38, 16);
        break;
    }

    // yanaklar
    c.drawOval(Rect.fromCenter(center: const Offset(64, 134), width: 18, height: 10), _fill(_cheek));
    c.drawOval(Rect.fromCenter(center: const Offset(136, 134), width: 18, height: 10), _fill(_cheek));

    c.restore();
  }

  @override
  bool shouldRepaint(_KutuPainter old) => old.mood != mood;
}
