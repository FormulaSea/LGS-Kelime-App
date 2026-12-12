import 'dart:ui';

import 'package:flutter/material.dart';

import '../main.dart';
import '../mascot.dart';
import '../text.dart';
import '../theme.dart';
import '../widgets.dart';
import 'lesson.dart';

class _Area {
  final String mode;
  final String label;
  final String note; // kısa açıklama
  final IconData icon;
  final Tone tone;
  final bool big; // tamamına bakılmayacak kadar büyük liste: oran gösterilmez
  const _Area(this.mode, this.label, this.note, this.icon, this.tone,
      {this.big = false});
}

class _Section {
  final String title;
  final List<_Area> areas;
  const _Section(this.title, this.areas);
}

List<_Section> get _sections => [
      _Section('Öncelikli', [
        _Area('kitap', 'Ders kitabı listesi', '8. sınıf MEB kitabındaki sözcük, deyim ve atasözleri',
            Icons.menu_book_outlined, toneCrimson),
        _Area('lgs', 'LGS\'de sorulanlar ve eklediklerim', 'Sınavda çıkanlar ve senin eklediğin kelimeler',
            Icons.star_outline_rounded, toneAmber),
      ]),
      _Section('Anlam bilgisi', [
        _Area('cumle', 'Anlamına göre cümleler', 'Sitem, yakınma, ön yargı… 21 tür',
            Icons.chat_bubble_outline_rounded, toneViolet),
        _Area('ilke', 'Anlatım ilkeleri', 'Duruluk, özlülük, akıcılık… 10 ilke',
            Icons.edit_note_rounded, toneTeal),
      ]),
      _Section('Söz varlığı', [
        _Area('deyim', 'Deyimler', 'Önce en sık kullanılanlar', Icons.format_quote_rounded, toneBlue),
        _Area('ata', 'Atasözleri', 'Önce en sık kullanılanlar', Icons.auto_stories_outlined,
            C.tone('pink')),
        _Area('essesli', 'Eş sesli sözcükler', 'Yazılışı aynı, anlamı farklı', Icons.compare_arrows_rounded,
            toneViolet),
        _Area('yabanci', 'Yabancı kelimeler', 'Türkçe karşılıklarıyla', Icons.translate_rounded, toneAmber),
        _Area('kelime', 'Sözcükler', 'Ders kitabından başlar, TDK sözlüğüyle sürer',
            Icons.spellcheck_rounded, toneTeal,
            big: true),
      ]),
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

    final mood = doneToday
        ? MascotMood.happy
        : (p.streak > 0 && DateTime.now().hour >= 17
            ? MascotMood.sleepy
            : MascotMood.happy);
    final hello = app.name.isEmpty ? 'Hoş geldin!' : 'Hoş geldin, ${app.name}!';
    final bubble = mood == MascotMood.sleepy
        ? 'Serin ${p.streak} gün. Bugünkü dersi yapmazsan bu gece biter.'
        : why;
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 120),
      children: [
        Row(
          children: [
            Expanded(
                child: Text(trDate(DateTime.now()),
                    style: T.sans(12.5, color: C.muted))),
            _Chip(Icons.local_fire_department_outlined, '${p.streak}', toneCrimson),
            SizedBox(width: 6),
            _Chip(Icons.star_rounded, trNum(p.xp), toneAmber),
          ],
        ),
        SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Transform.translate(
                offset: Offset(0, 6), child: Mascot(mood: mood, size: 92)),
            SizedBox(width: 6),
            Expanded(
              child: Container(
                padding: EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(
                  color: C.paper,
                  borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(18),
                      topRight: Radius.circular(18),
                      bottomRight: Radius.circular(18),
                      bottomLeft: Radius.circular(6)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(hello, style: T.display(20)),
                    SizedBox(height: 4),
                    Text(bubble, style: T.sans(13, color: C.sl)),
                  ],
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 18),
        if (app.update != null) ...[
          _UpdateBanner(),
          SizedBox(height: 16),
        ],
        _NextUp(
          title: doneToday ? 'Bugünkü ders tamam' : 'Bugünün dersi',
          why: '',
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
        SectionHead('Çalışma alanları',
            trailing: weeks > 0 ? 'LGS\'ye $weeks hafta' : null),
        SizedBox(height: 4),
        Text('Bir alana dokununca yalnızca o alandan ders başlar.',
            style: T.sans(12, color: C.muted)),
        for (final sec in _sections) ...[
          SizedBox(height: 16),
          Text(sec.title.toUpperCase(),
              style: T.mono(11, w: FontWeight.w600).copyWith(letterSpacing: 0.6)),
          SizedBox(height: 4),
          for (final a in sec.areas)
            _AreaRow(
              area: a,
              learned: app.learnedIn(a.mode),
              total: app.repo.countMode(a.mode),
              due: app.dueIn(a.mode),
              onTap: () {
                if (a.mode == 'lgs' && app.repo.countMode('lgs') == 0) {
                  widget.onOpenDictionary();
                  toast(context, 'Sözlükte "Kelime ekle" ile başlayabilirsin');
                  return;
                }
                _start(a.mode);
              },
            ),
        ],
      ],
    );
  }
}

class _AreaRow extends StatelessWidget {
  final _Area area;
  final int learned;
  final int total;
  final int due;
  final VoidCallback onTap;
  const _AreaRow(
      {required this.area,
      required this.learned,
      required this.total,
      required this.due,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final empty = total == 0;
    final String line;
    if (empty) {
      line = 'Henüz yok  ·  sözlükten ekleyebilirsin';
    } else if (area.big) {
      line = '${trNum(learned)} öğrenildi  ·  ${trNum(total)} maddelik sözlük';
    } else {
      line = '${trNum(learned)} / ${trNum(total)} öğrenildi';
    }
    final ratio = empty || area.big ? null : (learned / total).clamp(0.0, 1.0);
    return Semantics(
      button: true,
      label: '${area.label}. $line${due > 0 ? '. $due tekrar bekliyor' : ''}',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ExcludeSemantics(
          child: Container(
            margin: EdgeInsets.only(top: 8),
            padding: EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: BoxDecoration(
                color: C.paper, borderRadius: BorderRadius.circular(18)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: area.tone.soft, borderRadius: BorderRadius.circular(12)),
                  child: Icon(area.icon, size: 20, color: area.tone.color),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                              child: Text(area.label,
                                  style: T.sans(14.5, w: FontWeight.w600))),
                          if (due > 0)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                  color: area.tone.soft,
                                  borderRadius: BorderRadius.circular(999)),
                              child: Text('$due tekrar',
                                  style: T.sans(11.5,
                                      w: FontWeight.w600, color: area.tone.color)),
                            )
                          else
                            Icon(Icons.chevron_right_rounded, size: 20, color: C.muted),
                        ],
                      ),
                      SizedBox(height: 2),
                      Text(area.note, style: T.sans(12, color: C.muted)),
                      SizedBox(height: 6),
                      Text(line, style: T.sans(12, color: C.sl)),
                      if (ratio != null) ...[
                        SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 4,
                              color: area.tone.color,
                              backgroundColor: C.line),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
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
      borderRadius: BorderRadius.circular(22),
      child: Container(
        decoration: BoxDecoration(
          color: C.paper,
          borderRadius: BorderRadius.circular(22),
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
                  if (why.isNotEmpty) ...[
                    SizedBox(height: 10),
                    Text(why, style: T.sans(13.5, color: C.sl)),
                  ],
                  SizedBox(height: 8),
                  Text(meta, style: T.sans(13, color: C.sl)),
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
        borderRadius: BorderRadius.circular(18),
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

class _Chip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Tone tone;
  const _Chip(this.icon, this.text, this.tone);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      padding: EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
          color: tone.soft, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: tone.color),
          SizedBox(width: 5),
          Text(text, style: T.mono(12.5, color: tone.color, w: FontWeight.w600)),
        ],
      ),
    );
  }
}
