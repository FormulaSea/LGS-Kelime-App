import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../main.dart';
import '../models.dart';
import '../text.dart';
import '../theme.dart';
import '../updater.dart';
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
            SizedBox(height: 12),
            TextField(
              controller: ctrl,
              minLines: 3,
              maxLines: 6,
              style: T.mono(12, color: C.ink),
              decoration: InputDecoration(labelText: 'Yedek metni'),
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
          decoration: InputDecoration(labelText: 'Ad'),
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

  Future<void> _editToken() async {
    final ctrl = TextEditingController(text: app.updateToken);
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.paper,
        title: Text('GitHub erişim anahtarı', style: T.display(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Repo özel olduğu için güncellemeleri görmek üzere salt okunur bir anahtar gerekir. '
                'Anahtar yalnızca bu cihazda saklanır. Boş bırakıp kaydedersen silinir.',
                style: T.sans(13, color: C.sl)),
            SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autocorrect: false,
              enableSuggestions: false,
              style: T.mono(12, color: C.ink),
              decoration: InputDecoration(labelText: 'github_pat_...'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Vazgeç', style: T.sans(13.5, color: C.sl))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: Text('Kaydet',
                  style: T.sans(13.5, w: FontWeight.w600, color: C.crimson))),
        ],
      ),
    );
    if (v != null) {
      app.updateToken = v;
      await app.saveSettings();
      await app.checkUpdate();
    }
  }

  String _updateLine() {
    if (app.checkingUpdate) return 'Denetleniyor';
    if (app.downloadProgress != null) {
      return 'İndiriliyor: %${(app.downloadProgress! * 100).round()}';
    }
    if (app.updateMessage != null) return app.updateMessage!;
    switch (app.updateStatus) {
      case UpdateStatus.available:
        return 'Yeni sürüm hazır: ${app.update?.tag ?? ''}';
      case UpdateStatus.upToDate:
        return 'Uygulama güncel.';
      case UpdateStatus.needsToken:
        return 'Sürümler görülemedi. Biraz sonra yeniden dene.';
      case UpdateStatus.failed:
        return 'Denetlenemedi. İnternet bağlantısını kontrol et.';
      case null:
        return 'Açılışta kendiliğinden denetlenir.';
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
      padding: EdgeInsets.fromLTRB(16, 20, 16, 120),
      children: [
        Text('Veli raporu', style: T.display(28)),
        SizedBox(height: 6),
        Text(
            '$who son 28 günün $active gününde ders yaptı. '
            'Son 7 günde ${r7.lessons} ders, en uzun seri ${p.best} gün.',
            style: T.sans(13.5, color: C.sl)),
        SizedBox(height: 20),
        StatRow([
          StatCell(trNum(app.learned), 'öğrenilen madde', C.crimson),
          StatCell('%${r7.accuracy}', 'doğruluk (7 gün)', C.teal),
          StatCell('${p.streak}', 'gün seri', C.amber),
        ]),
        SizedBox(height: 20),
        SectionHead('Son 28 gün', trailing: 'açık: 1 ders  ·  koyu: 2 ve üzeri'),
        SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 14,
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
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
        SizedBox(height: 20),
        SectionHead('En çok karıştırdıkları'),
        SizedBox(height: 4),
        if (weak.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Henüz yanlış yok.', style: T.sans(13.5, color: C.muted)),
          )
        else
          for (final it in weak)
            Container(
              constraints: BoxConstraints(minHeight: 44),
              decoration: BoxDecoration(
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
        SizedBox(height: 20),
        SectionHead('Ayarlar'),
        SizedBox(height: 12),
        Text('Ders boyu (madde)', style: T.sans(12, color: C.muted, w: FontWeight.w500)),
        SizedBox(height: 6),
        Segmented<int>(
          values: [12, 20, 30],
          labels: ['12', '20', '30'],
          selected: [12, 20, 30].contains(app.lessonSize) ? app.lessonSize : 12,
          onChanged: (v) {
            app.lessonSize = v;
            app.saveSettings();
          },
        ),
        SizedBox(height: 12),
        Text('Tema', style: T.sans(12, color: C.muted, w: FontWeight.w500)),
        SizedBox(height: 6),
        Segmented<String>(
          values: ['system', 'light', 'dark'],
          labels: ['Sistem', 'Açık', 'Koyu'],
          selected: ['system', 'light', 'dark'].contains(app.themeMode)
              ? app.themeMode
              : 'system',
          onChanged: (v) {
            app.themeMode = v;
            app.saveSettings();
          },
        ),
        SizedBox(height: 12),
        Text('Vurgu rengi', style: T.sans(12, color: C.muted, w: FontWeight.w500)),
        SizedBox(height: 6),
        Row(
          children: [
            for (final e in accentNames.entries)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: app.accent == e.key,
                  label: e.value,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      app.accent = e.key;
                      app.saveSettings();
                    },
                    child: Column(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          padding: EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: app.accent == e.key
                                    ? C.ink
                                    : Colors.transparent,
                                width: 2),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                                color: C.accentColor(e.key),
                                shape: BoxShape.circle),
                          ),
                        ),
                        SizedBox(height: 4),
                        ExcludeSemantics(
                          child: Text(e.value,
                              style: T.sans(11.5,
                                  color: app.accent == e.key ? C.ink : C.muted,
                                  w: app.accent == e.key
                                      ? FontWeight.w600
                                      : FontWeight.w400)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: 12),
        Text('Ses efektleri', style: T.sans(12, color: C.muted, w: FontWeight.w500)),
        SizedBox(height: 6),
        Segmented<bool>(
          values: [true, false],
          labels: ['Açık', 'Kapalı'],
          selected: app.sound,
          onChanged: (v) {
            app.sound = v;
            app.saveSettings();
          },
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: GhostButton('Ad: ${app.name.isEmpty ? 'yok' : app.name}', onTap: _editName)),
            SizedBox(width: 8),
            Expanded(
                child: GhostButton('LGS: ${ed.day}.${ed.month}.${ed.year}',
                    onTap: _editExam)),
          ],
        ),
        SizedBox(height: 20),
        SectionHead('Güncelleme',
            trailing: app.version.isEmpty ? null : 'sürüm ${app.version}'),
        SizedBox(height: 10),
        Text(_updateLine(), style: T.sans(13.5, color: C.sl)),
        SizedBox(height: 10),
        if (app.update != null && app.downloadProgress == null) ...[
          PrimaryButton('İndir ve kur',
              color: toneBlue.color, onTap: app.installUpdate),
          SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(
                child: GhostButton('Şimdi denetle',
                    onTap: app.checkingUpdate ? null : () => app.checkUpdate())),
            if (app.updateToken.isNotEmpty ||
                app.updateStatus == UpdateStatus.needsToken) ...[
              SizedBox(width: 8),
              Expanded(
                  child: GhostButton(
                      app.updateToken.isEmpty ? 'Anahtar gir' : 'Anahtar kayıtlı',
                      onTap: _editToken)),
            ],
          ],
        ),
        SizedBox(height: 20),
        PrimaryButton('Raporu kopyala',
            onTap: () => _copy(app.reportText(), 'Rapor kopyalandı')),
        SizedBox(height: 8),
        Row(
          children: [
            Expanded(
                child: GhostButton('Yedek al',
                    onTap: () => _copy(app.backupText(), 'Yedek kopyalandı'))),
            SizedBox(width: 8),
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
