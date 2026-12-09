import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../main.dart';
import '../models.dart';
import '../text.dart';
import '../theme.dart';
import '../widgets.dart';

class ParentScreen extends StatefulWidget {
  const ParentScreen({super.key});

  @override
  State<ParentScreen> createState() => _ParentScreenState();
}

class _ParentScreenState extends State<ParentScreen> {
  Future<void> _copy(String text, String msg) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) toast(context, msg);
  }

  Future<void> _restore() async {
    final ctrl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.paper,
        title: Text('Yedek yükle', style: T.display(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Yedek metnini yapıştır. Bu cihazdaki ilerlemenin yerine geçer.',
                style: T.sans(13, color: C.sl)),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              minLines: 3,
              maxLines: 6,
              style: T.mono(12, color: C.ink),
              decoration: const InputDecoration(labelText: 'Yedek metni'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Vazgeç', style: T.sans(13.5, color: C.sl))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: Text('Yükle',
                  style: T.sans(13.5, w: FontWeight.w600, color: C.crimson))),
        ],
      ),
    );
    if (text == null || text.trim().isEmpty) return;
    final ok = await app.restore(text.trim());
    if (mounted) toast(context, ok ? 'Yedek yüklendi' : 'Yedek okunamadı');
  }

  Future<void> _reset() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.paper,
        title: Text('İlerlemeyi sıfırla', style: T.display(20)),
        content: Text(
            'Seri, XP ve tüm tekrar kayıtları silinir. Eklediğin kelimeler de gider. Bu geri alınamaz.',
            style: T.sans(13.5, color: C.sl)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Vazgeç', style: T.sans(13.5, w: FontWeight.w600))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Hepsini sil', style: T.sans(13.5, color: C.bad))),
        ],
      ),
    );
    if (yes == true) {
      await app.reset();
      if (mounted) toast(context, 'Sıfırlandı');
    }
  }

  Future<void> _editName() async {
    final ctrl = TextEditingController(text: app.name);
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.paper,
        title: Text('Öğrencinin adı', style: T.display(20)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: T.sans(15),
          decoration: const InputDecoration(labelText: 'Ad'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: Text('Kaydet',
                  style: T.sans(13.5, w: FontWeight.w600, color: C.crimson))),
        ],
      ),
    );
    if (v != null) {
      app.name = v;
      await app.saveSettings();
    }
  }

  Future<void> _editExam() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: app.examDate.isBefore(now) ? now : app.examDate,
      firstDate: now,
      lastDate: DateTime(now.year + 3),
      helpText: 'LGS tarihi',
    );
    if (d != null) {
      app.examDate = d;
      await app.saveSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = app.progress;
    final today = app.today;
    final r7 = app.recent(7);
    var active = 0;
    final levels = <int>[];
    for (var k = 27; k >= 0; k--) {
      final n = p.days[numToYmd(today - k)]?.s ?? 0;
      if (n > 0) active++;
      levels.add(n >= 2 ? 2 : n);
    }
    final weak = app.weakest(5);
    final who = app.name.isEmpty ? 'Öğrenci' : app.name;
    final ed = app.examDate;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        Text('Veli raporu', style: T.display(28)),
        const SizedBox(height: 6),
        Text(
            '$who son 28 günün $active gününde ders yaptı. '
            'Son 7 günde ${r7.lessons} ders, en uzun seri ${p.best} gün.',
            style: T.sans(13.5, color: C.sl)),
        const SizedBox(height: 20),
        StatRow([
          StatCell(trNum(app.learned), 'öğrenilen madde', C.crimson),
          StatCell('%${r7.accuracy}', 'doğruluk (7 gün)', C.teal),
          StatCell('${p.streak}', 'gün seri', C.amber),
        ]),
        const SizedBox(height: 20),
        const SectionHead('Son 28 gün', trailing: 'açık: 1 ders  ·  koyu: 2 ve üzeri'),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 14,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          children: [
            for (final l in levels)
              Container(
                decoration: BoxDecoration(
                  color: l == 2 ? C.ok : (l == 1 ? C.okMid : C.line),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        const SectionHead('En çok karıştırdıkları'),
        const SizedBox(height: 4),
        if (weak.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text('Henüz yanlış yok.', style: T.sans(13.5, color: C.muted)),
          )
        else
          for (final it in weak)
            Container(
              constraints: const BoxConstraints(minHeight: 44),
              decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: C.line))),
              child: Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                            text: it.text,
                            style: T.serif(15.5, w: FontWeight.w600, h: 1.3)),
                        TextSpan(
                            text: '  ${typeLabel[it.type]!.toLowerCase()}',
                            style: T.sans(12, color: C.muted)),
                      ]),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text('${p.items[it.id]?.w ?? 0} yanlış',
                      style: T.mono(12, color: C.bad)),
                ],
              ),
            ),
        const SizedBox(height: 20),
        const SectionHead('Ayarlar'),
        const SizedBox(height: 12),
        Text('Ders boyu (madde)', style: T.sans(12, color: C.muted, w: FontWeight.w500)),
        const SizedBox(height: 6),
        Segmented<int>(
          values: const [12, 20, 30],
          labels: const ['12', '20', '30'],
          selected: const [12, 20, 30].contains(app.lessonSize) ? app.lessonSize : 12,
          onChanged: (v) {
            app.lessonSize = v;
            app.saveSettings();
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: GhostButton('Ad: ${app.name.isEmpty ? 'yok' : app.name}', onTap: _editName)),
            const SizedBox(width: 8),
            Expanded(
                child: GhostButton('LGS: ${ed.day}.${ed.month}.${ed.year}',
                    onTap: _editExam)),
          ],
        ),
        const SizedBox(height: 20),
        PrimaryButton('Raporu kopyala',
            onTap: () => _copy(app.reportText(), 'Rapor kopyalandı')),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
                child: GhostButton('Yedek al',
                    onTap: () => _copy(app.backupText(), 'Yedek kopyalandı'))),
            const SizedBox(width: 8),
            Expanded(child: GhostButton('Yedek yükle', onTap: _restore)),
          ],
        ),
        Row(
          children: [
            Expanded(
                child: Text('İlerleme yalnızca bu cihazda saklanır.',
                    style: T.sans(12, color: C.muted))),
            QuietLink('İlerlemeyi sıfırla', onTap: _reset, color: C.bad),
          ],
        ),
      ],
    );
  }
}
