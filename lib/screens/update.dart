import 'dart:ui';

import 'package:flutter/material.dart';

import '../main.dart';
import '../theme.dart';
import '../widgets.dart';

/// Yeni sürüm çıktığında açılışta tüm ekranı kaplayan güncelleme sayfası.
class UpdateScreen extends StatelessWidget {
  const UpdateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final info = app.update!;
    final notes = _Notes.parse(info.notes);
    final p = app.downloadProgress;
    final mb = info.size > 0 ? '${(info.size / 1048576).round()} MB' : null;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(
            tag: info.tag,
            current: app.version,
            title: notes.title,
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 16),
              children: [
                if (notes.important != null) ...[
                  Container(
                    padding: EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: C.badSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: C.bad.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.warning_amber_rounded, color: C.bad, size: 22),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(notes.important!,
                              style: T.sans(13.5, color: C.ink, h: 1.45)),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 20),
                ],
                if (notes.bullets.isNotEmpty) ...[
                  Text('NELER YENİ',
                      style: T.mono(11, w: FontWeight.w600, color: C.crimson)
                          .copyWith(letterSpacing: 0.6)),
                  SizedBox(height: 10),
                  for (final b in notes.bullets)
                    Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: EdgeInsets.only(top: 7),
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                                color: C.crimson, shape: BoxShape.circle),
                          ),
                          SizedBox(width: 12),
                          Expanded(child: Text(b, style: T.sans(14, h: 1.45))),
                        ],
                      ),
                    ),
                ],
                for (final t in notes.paragraphs)
                  Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(t, style: T.sans(13, color: C.sl)),
                  ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
                color: C.bg, border: Border(top: BorderSide(color: C.line))),
            padding: EdgeInsets.fromLTRB(20, 14, 20, 8),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (p != null) ...[
                    Text('İndiriliyor  ·  %${(p * 100).round()}',
                        style: T.sans(13, w: FontWeight.w600)),
                    SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                          value: p,
                          minHeight: 6,
                          color: C.crimson,
                          backgroundColor: C.line),
                    ),
                    SizedBox(height: 12),
                  ] else ...[
                    if (app.updateMessage != null) ...[
                      Text(app.updateMessage!,
                          textAlign: TextAlign.center,
                          style: T.sans(12.5, color: C.sl)),
                      SizedBox(height: 10),
                    ],
                    PrimaryButton(
                        mb == null ? 'İndir ve kur' : 'İndir ve kur  ·  $mb',
                        onTap: app.installUpdate),
                  ],
                  Center(
                    child: QuietLink(p != null ? 'Arka planda devam etsin' : 'Sonra',
                        onTap: app.snoozeUpdate),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String tag;
  final String current;
  final String? title;
  const _Header({required this.tag, required this.current, this.title});

  Widget _blob(Color c, double size,
          {double? left, double? right, double? top, double? bottom}) =>
      Positioned(
        left: left,
        right: right,
        top: top,
        bottom: bottom,
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 45, sigmaY: 45),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return ClipRect(
      child: Container(
        color: C.paper,
        child: Stack(
          children: [
            _blob(Color(0xD9B4233C), 220, left: -60, top: -70),
            _blob(Color(0xD9FF7EB3), 200, right: -50, top: -40),
            _blob(Color(0xD96EA8FF), 200, left: 80, bottom: -110),
            _blob(Color(0xD94FD1A5), 170, right: -40, bottom: -90),
            Container(
              color: C.veil,
              padding: EdgeInsets.fromLTRB(20, top + 36, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: C.crimson, borderRadius: BorderRadius.circular(16)),
                    child: Icon(Icons.system_update_rounded,
                        color: C.onTone, size: 30),
                  ),
                  SizedBox(height: 18),
                  Kicker('YENİ SÜRÜM HAZIR'),
                  SizedBox(height: 10),
                  Text('Söz Kutusu $tag', style: T.display(32)),
                  if (title != null) ...[
                    SizedBox(height: 8),
                    Text(title!, style: T.sans(15, color: C.sl)),
                  ],
                  SizedBox(height: 8),
                  Text(
                      current.isEmpty
                          ? 'İlerlemen korunur.'
                          : 'Şu anki sürüm $current  ·  İlerlemen korunur.',
                      style: T.sans(12.5, color: C.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// RELEASE_NOTES.md biçimi: ilk satır başlık, "ÖNEMLİ" satırı uyarı,
/// "- " ile başlayanlar madde, geri kalanlar kısa paragraf.
class _Notes {
  final String? title;
  final String? important;
  final List<String> bullets;
  final List<String> paragraphs;
  const _Notes(this.title, this.important, this.bullets, this.paragraphs);

  static _Notes parse(String raw) {
    String? title, important;
    final bullets = <String>[], paras = <String>[];
    for (final line in raw.split('\n')) {
      final t = line.trim();
      if (t.isEmpty) continue;
      if (t.startsWith('Söz Kutusu v')) continue;
      if (t.startsWith('ÖNEMLİ')) {
        important = t.replaceFirst(RegExp(r'^ÖNEMLİ[:\s]*'), '');
      } else if (t.startsWith('- ')) {
        bullets.add(t.substring(2));
      } else if (title == null && bullets.isEmpty && t.startsWith('Yeni:')) {
        title = t.replaceFirst('Yeni:', '').trim();
      } else {
        paras.add(t);
      }
    }
    return _Notes(title, important, bullets, paras);
  }
}
