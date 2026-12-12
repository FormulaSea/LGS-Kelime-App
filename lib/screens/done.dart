import 'package:flutter/material.dart';

import '../main.dart';
import '../mascot.dart';
import '../session.dart';
import '../sfx.dart';
import '../text.dart';
import '../theme.dart';
import '../widgets.dart';
import 'lesson.dart';

class DoneScreen extends StatefulWidget {
  final SessionSummary summary;
  const DoneScreen({super.key, required this.summary});

  @override
  State<DoneScreen> createState() => _DoneScreenState();
}

class _DoneScreenState extends State<DoneScreen> {
  bool starting = false;

  @override
  void initState() {
    super.initState();
    Sfx.play('win');
  }

  Future<void> _again() async {
    if (starting) return;
    setState(() => starting = true);
    try {
      final s = await app.startSession(widget.summary.mode);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => LessonScreen(session: s)));
    } catch (_) {
      if (mounted) {
        setState(() => starting = false);
        toast(context, 'Ders hazırlanamadı');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sum = widget.summary;
    final acc = (sum.accuracy * 100).round();
    final title = sum.accuracy >= 0.9
        ? 'Çok iyi bir ders'
        : sum.accuracy >= 0.7
            ? 'Bugünlük bu kadar'
            : 'Bitti, yarın daha iyi olur';
    final name = app.name.isEmpty ? '' : ', ${app.name}';
    final today = app.today;
    final tones = [C.crimson, C.blue, C.violet, C.teal, C.amber, C.crimson, C.blue];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(16, 24, 16, 16),
                children: [
                  Container(
                    padding: EdgeInsets.all(18),
                    decoration: BoxDecoration(
                        color: C.crimsonSoft,
                        borderRadius: BorderRadius.circular(22)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Mascot(
                              mood: sum.accuracy >= 0.6
                                  ? MascotMood.party
                                  : MascotMood.happy,
                              size: 120,
                              pop: true),
                        ),
                        SizedBox(height: 6),
                        Text('DERS TAMAM',
                            style: T.mono(11, color: C.crimson, w: FontWeight.w600)
                                .copyWith(letterSpacing: 0.6)),
                        SizedBox(height: 8),
                        Text('$title$name', style: T.display(28)),
                        SizedBox(height: 8),
                        Text(
                            '${sum.itemCount} maddeden ${sum.firstTry} tanesini ilk seferde bildin. '
                            'Serin ${sum.streak} gün.'
                            '${sum.accuracy >= 0.8 ? ' Doğruluk bonusu: +20 XP.' : ''}',
                            style: T.sans(13.5, color: C.sl)),
                      ],
                    ),
                  ),
                  SizedBox(height: 24),
                  StatRow([
                    StatCell('+${sum.xp}', 'XP', C.amber),
                    StatCell('%$acc', 'doğruluk', C.teal),
                    StatCell('${sum.minutes} dk', 'süre', C.blue),
                  ]),
                  SizedBox(height: 24),
                  Row(
                    children: [
                      Icon(Icons.local_fire_department_outlined,
                          color: C.crimson, size: 28),
                      SizedBox(width: 14),
                      for (var k = 6; k >= 0; k--)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 3),
                            child: Column(
                              children: [
                                Container(
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: (app.progress.days[numToYmd(today - k)]?.s ?? 0) > 0
                                        ? tones[6 - k]
                                        : C.line,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                    dayShort[DateTime.now()
                                            .subtract(Duration(days: k))
                                            .weekday -
                                        1],
                                    style: T.sans(11, color: C.muted)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 24),
                  if (sum.wrong.isNotEmpty) ...[
                    SectionHead('Tekrar bakılacaklar'),
                    SizedBox(height: 6),
                    for (final it in sum.wrong)
                      Container(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                            border: Border(bottom: BorderSide(color: C.line))),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                    child: Text(it.text,
                                        style: T.serif(16, w: FontWeight.w600, h: 1.3))),
                                Text('yarın tekrar', style: T.sans(12, color: C.bad)),
                              ],
                            ),
                            SizedBox(height: 2),
                            Text(it.shownMeaning,
                                style: T.sans(13.5, color: C.sl),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    SizedBox(height: 12),
                  ],
                  Text(
                      'Yarın seni ${sum.dueTomorrow} tekrar bekliyor  ·  doğru bildiklerin aralıklarla geri gelir',
                      style: T.sans(12, color: C.muted)),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PrimaryButton('Bitir', onTap: () => Navigator.of(context).pop()),
                  Center(
                    child: QuietLink(starting ? 'Hazırlanıyor' : 'Bir ders daha yap',
                        onTap: starting ? null : _again),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
