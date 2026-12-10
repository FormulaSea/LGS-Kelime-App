import 'dart:ui';

import 'package:flutter/material.dart';

import '../main.dart';
import '../text.dart';
import '../theme.dart';
import '../widgets.dart';
import 'lesson.dart';

class _Area {
  final String mode;
  final String label;
  final String letter;
  final Tone tone;
  const _Area(this.mode, this.label, this.letter, this.tone);
}

List<_Area> get _areas => [
  _Area('kitap', 'Ders kitabı listesi', 'K', toneCrimson),
  _Area('lgs', 'LGS\'de sorulanlar ve eklenenler', 'L', toneAmber),
  _Area('cumle', 'Anlamına göre cümleler', 'C', toneViolet),
  _Area('ilke', 'Anlatım ilkeleri', 'İ', toneBlue),
  _Area('kelime', 'Sözcükler', 'S', toneTeal),
  _Area('deyim', 'Deyimler', 'D', toneBlue),
  _Area('ata', 'Atasözleri', 'A', toneViolet),
  _Area('essesli', 'Eş sesliler', 'E', toneCrimson),
  _Area('yabanci', 'Yabancı kelimeler', 'Y', toneAmber),
];

class TodayScreen extends StatefulWidget {
  final VoidCallback onOpenDictionary;
  const TodayScreen({super.key, required this.onOpenDictionary});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  bool starting = false;

  Future<void> _start(String mode) async {
    if (starting) return;
    if (app.repo.countMode(mode) == 0) {
      toast(context, 'Bu alanda henüz madde yok');
      return;
    }
    setState(() => starting = true);
    try {
      final s = await app.startSession(mode);
      if (!mounted) return;
      await Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => LessonScreen(session: s)));
    } catch (e) {
      if (mounted) toast(context, 'Ders hazırlanamadı');
    } finally {
      if (mounted) setState(() => starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = app.progress;
    final due = app.dueCount;
    final rec = app.todayRec;
    final doneToday = rec != null && rec.s > 0;
    final size = app.lessonSize;
    final newCount = (size - due).clamp(0, size);
    final recent = app.recent(7);
    final weeks = app.weeksToExam;

    String why;
    if (doneToday) {
      why = 'Bugün ${rec.c} doğru yaptın. İstersen bir ders daha yap, serin güvende.';
    } else if (due > 0) {
      why = '${due > size ? size : due} tekrar, $newCount yeni madde. '
          'Tekrarlar daha önce gördüklerinden geliyor.';
    } else {
      why = '$size yeni madde. Bitirince serin uzar.';
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(trDate(DateTime.now()), style: T.sans(12, color: C.muted)),
                  SizedBox(height: 4),
                  Text(
                      app.name.isEmpty ? 'Hoş geldin' : 'Hoş geldin, ${app.name}',
                      style: T.display(28)),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                  color: C.crimsonSoft, borderRadius: BorderRadius.circular(999)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.local_fire_department_outlined,
                      size: 16, color: C.crimson),
                  SizedBox(width: 6),
                  Text('${p.streak} gün',
                      style: T.mono(12, color: C.crimson, w: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 24),
        if (app.update != null) ...[
          _UpdateBanner(),
          SizedBox(height: 16),
        ],
        _NextUp(
          title: doneToday ? 'Bugünkü ders tamam' : 'Bugünün dersi',
          why: why,
          meta: '$size madde  ·  yaklaşık ${(size * 0.8).round()} dakika',
          button: starting
              ? 'Hazırlanıyor'
              : (doneToday ? 'Bir ders daha' : 'Derse başla'),
          onStart: starting ? null : () => _start('karma'),
          onOther: widget.onOpenDictionary,
        ),
        SizedBox(height: 24),
        StatRow([
          StatCell(trNum(app.learned), 'öğrenildi', C.crimson),
          StatCell(trNum(due), 'bugün tekrar', C.blue),
          StatCell('%${recent.accuracy}', 'doğruluk', C.teal),
        ]),
        SizedBox(height: 24),
        SectionHead('Alanlar',
            trailing: weeks > 0 ? 'LGS\'ye $weeks hafta' : null),
        SizedBox(height: 8),
        for (final a in _areas)
          _AreaRow(
            area: a,
            learned: app.learnedIn(a.mode),
            total: app.repo.countMode(a.mode),
            onTap: () => _start(a.mode),
          ),
      ],
    );
  }
}

class _AreaRow extends StatelessWidget {
  final _Area area;
  final int learned;
  final int total;
  final VoidCallback onTap;
  const _AreaRow(
      {required this.area,
      required this.learned,
      required this.total,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: C.line))),
          child: Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: area.tone.soft, borderRadius: BorderRadius.circular(8)),
                child: ExcludeSemantics(
                  child: Text(area.letter,
                      style: T.mono(12, color: area.tone.color, w: FontWeight.w600)),
                ),
              ),
              SizedBox(width: 10),
              Expanded(child: Text(area.label, style: T.sans(13.5))),
              Text('${trNum(learned)} / ${trNum(total)}', style: T.mono(12)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tasarımın tek süslü yüzeyi: renkli bulanık lekeler üstünde buzlu kâğıt.
class _NextUp extends StatelessWidget {
  final String title;
  final String why;
  final String meta;
  final String button;
  final VoidCallback? onStart;
  final VoidCallback onOther;
  const _NextUp(
      {required this.title,
      required this.why,
      required this.meta,
      required this.button,
      required this.onStart,
      required this.onOther});

  Widget _blob(Color c, double size,
      {double? left, double? right, double? top, double? bottom}) {
    return Positioned(
      left: left,
      right: right,
      top: top,
      bottom: bottom,
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: C.paper,
          border: Border.all(color: C.line),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          children: [
            _blob(Color(0xD9B4233C), 180, left: -50, top: -60),
            _blob(Color(0xD9FF7EB3), 170, right: -40, top: -30),
            _blob(Color(0xD96EA8FF), 170, left: 60, bottom: -80),
            _blob(Color(0xD94FD1A5), 150, right: -30, bottom: -70),
            Container(
              color: C.veil,
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                      alignment: Alignment.centerLeft, child: Kicker('SIRADAKİ')),
                  SizedBox(height: 10),
                  Text(title, style: T.display(26)),
                  SizedBox(height: 10),
                  Text(why, style: T.sans(13.5, color: C.sl)),
                  SizedBox(height: 10),
                  Text(meta, style: T.sans(12, color: C.muted)),
                  SizedBox(height: 16),
                  PrimaryButton(button, onTap: onStart),
                  Center(
                      child: QuietLink('Sözlükte bir kelimeye bak', onTap: onOther)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Yeni sürüm çıktığında Bugün ekranının üstünde görünür.
class _UpdateBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final info = app.update!;
    final p = app.downloadProgress;
    return Container(
      padding: EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: toneBlue.soft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Yeni sürüm hazır: ${info.tag}',
              style: T.sans(13.5, w: FontWeight.w600)),
          SizedBox(height: 2),
          Text(
              p != null
                  ? 'İndiriliyor: %${(p * 100).round()}'
                  : (app.updateMessage ?? _note(info.notes)),
              style: T.sans(12.5, color: C.sl)),
          SizedBox(height: 10),
          if (p != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                  value: p,
                  minHeight: 4,
                  color: toneBlue.color,
                  backgroundColor: C.line),
            )
          else
            PrimaryButton('İndir ve kur',
                color: toneBlue.color, onTap: app.installUpdate),
        ],
      ),
    );
  }
}

/// Sürüm notlarında "ÖNEMLİ" ile başlayan satır varsa onu gösterir.
String _note(String notes) {
  for (final line in notes.split('\n')) {
    final t = line.trim();
    if (t.startsWith('ÖNEMLİ')) return t;
  }
  return 'İndirince Android kurulum ekranı açılır. İlerlemen korunur.';
}
