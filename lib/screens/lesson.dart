import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../main.dart';
import '../mascot.dart';
import '../models.dart';
import '../session.dart';
import '../sfx.dart';
import '../text.dart';
import '../theme.dart';
import '../widgets.dart';
import 'done.dart';

class LessonScreen extends StatefulWidget {
  final Session session;
  const LessonScreen({super.key, required this.session});

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  Session get s => widget.session;

  String? picked; // seçenekli sorular
  bool checked = false;
  bool wasRight = false;
  List<int> built = []; // harf dizme: seçilen taş sıraları
  Item? matchSel; // eşleştirme: solda seçili madde
  final Set<String> matchDone = {};
  final Set<String> matchWrong = {};
  String? shakeId;
  bool finishing = false;
  int run = 0; // üst üste doğru sayısı

  void _resetForQuestion() {
    picked = null;
    checked = false;
    wasRight = false;
    built = [];
    matchSel = null;
    matchDone.clear();
    matchWrong.clear();
    shakeId = null;
  }

  Future<void> _next() async {
    s.i++;
    if (s.current == null) {
      if (finishing) return;
      finishing = true;
      final sum = await app.finish(s);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => DoneScreen(summary: sum)));
      return;
    }
    setState(_resetForQuestion);
  }

  void _check() {
    final q = s.current;
    if (q == null || checked) return;
    final it = q.item;
    if (it == null) return;
    bool ok;
    if (q.kind == QKind.harf) {
      ok = built.map((i) => q.tiles[i]).join() == q.word;
    } else {
      ok = picked == q.correct;
    }
    s.record(it, ok);
    if (!ok && s.requeued.add(it.id)) {
      // Aynı soru, seçenekleri karıştırılarak dersin sonunda yeniden gelir.
      s.queue.add(q.reshuffled(Random()));
    }
    if (ok) {
      HapticFeedback.lightImpact();
      Sfx.play('ok');
    } else {
      HapticFeedback.heavyImpact();
      Sfx.play('no');
    }
    setState(() {
      checked = true;
      wasRight = ok;
      run = ok ? run + 1 : 0;
    });
  }

  void _matchRight(Question q, Item right) {
    final sel = matchSel;
    if (sel == null || matchDone.contains(right.id)) return;
    if (sel.id == right.id) {
      HapticFeedback.selectionClick();
      Sfx.play('tick');
      setState(() {
        matchDone.add(right.id);
        matchSel = null;
      });
    } else {
      HapticFeedback.heavyImpact();
      Sfx.play('no');
      setState(() {
        matchWrong.add(sel.id);
        shakeId = right.id;
      });
      Future.delayed(Duration(milliseconds: 350), () {
        if (mounted) setState(() => shakeId = null);
      });
    }
  }

  void _matchContinue(Question q) {
    for (final it in q.matchLeft) {
      s.record(it, !matchWrong.contains(it.id));
    }
    _next();
  }

  Future<void> _quit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.paper,
        title: Text('Dersten çık', style: T.display(20)),
        content: Text('Bu dersteki cevapların kaydedilmez.',
            style: T.sans(13.5, color: C.sl)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Devam et', style: T.sans(13.5, w: FontWeight.w600))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Çık', style: T.sans(13.5, color: C.bad))),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final q = s.current;
    if (q == null) {
      return Scaffold(
          body: Center(child: CircularProgressIndicator(color: C.crimson)));
    }
    final tone = toneFor(q.kind);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _quit();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(4, 8, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _quit,
                      tooltip: 'Dersi kapat',
                      icon: Icon(Icons.close, color: C.sl, size: 22),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: s.queue.isEmpty ? 0 : s.i / s.queue.length,
                          minHeight: 4,
                          color: tone.color,
                          backgroundColor: C.line,
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Text('${s.i + 1} / ${s.queue.length}', style: T.mono(12)),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: q.kind == QKind.esle
                      ? _matchBody(q, tone)
                      : q.kind == QKind.harf
                          ? _lettersBody(q, tone)
                          : _choiceBody(q, tone),
                ),
              ),
              _bottom(q, tone),
            ],
          ),
        ),
      ),
    );
  }

  // ---- ortak parçalar ----

  Widget _meta(Question q) {
    final it = q.item;
    if (it == null) return SizedBox.shrink();
    final st = app.progress.items[it.id];
    final parts = <String>[
      typeLabel[it.type]!,
      if (it.lgs) 'LGS\'de soruldu' else if (tierLabel[it.tier] != null) tierLabel[it.tier]!,
      if (q.badge != null) q.badge!,
      st == null ? 'yeni' : '${st.r + st.w + 1}. karşılaşma',
    ];
    return Text(parts.join('  ·  '),
        style: T.sans(12, color: C.muted),
        maxLines: 1,
        overflow: TextOverflow.ellipsis);
  }

  Widget _head(Question q, Tone tone) => Row(
        children: [
          Kicker(
              q.kind == QKind.turBul && q.item?.type == ItemType.ilke
                  ? 'ANLATIM İLKESİ'
                  : kickerFor(q.kind),
              tone: tone),
          SizedBox(width: 10),
          Expanded(
              child: Align(alignment: Alignment.centerRight, child: _meta(q))),
        ],
      );

  Widget _stem(Question q, Tone tone) {
    final big = !q.stemIsSentence && q.kind != QKind.bosluk;
    final base = big
        ? T.serif(26, w: FontWeight.w600, h: 1.25)
        : T.serif(q.kind == QKind.bosluk ? 22 : 19, h: 1.6);
    final filled = checked ? (q.reveal ?? q.correct) : picked;
    final spans = <InlineSpan>[];
    for (final p in q.stem) {
      if (p.blank) {
        // Boşluk her zaman görünür bir kutu: renkli zemin, altında kalın çizgi.
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: Container(
            constraints: BoxConstraints(minWidth: 72),
            margin: EdgeInsets.symmetric(horizontal: 4),
            padding: EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: tone.soft,
              borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
              border: Border(bottom: BorderSide(color: tone.color, width: 2)),
            ),
            child: Text(filled ?? '\u00A0',
                textAlign: TextAlign.center,
                style: base.copyWith(
                    color: tone.color, fontWeight: FontWeight.w600, height: 1.3)),
          ),
        ));
      } else if (p.emph) {
        // Sorulan sözcük: renkli zemin ve alt çizgi.
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: tone.soft,
              border: Border(bottom: BorderSide(color: tone.color, width: 2)),
            ),
            child: Text(p.text,
                style: base.copyWith(
                    color: tone.color, fontWeight: FontWeight.w600, height: 1.3)),
          ),
        ));
      } else {
        spans.add(TextSpan(text: p.text));
      }
    }
    return Text.rich(TextSpan(children: spans), style: base);
  }

  // ---- seçenekli sorular ----

  Widget _choiceBody(Question q, Tone tone) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Sheet(
          topColor: tone.color,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _head(q, tone),
              SizedBox(height: 12),
              _stem(q, tone),
              SizedBox(height: 12),
              Text(q.ask, style: T.sans(13.5, color: C.sl)),
              if (q.hint != null && q.hint!.isNotEmpty) ...[
                SizedBox(height: 6),
                Text('İpucu: ${q.hint}', style: T.sans(12.5, color: C.muted)),
              ],
            ],
          ),
        ),
        SizedBox(height: 16),
        for (var i = 0; i < q.options.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: _Option(
              letter: 'ABCD'[i % 4],
              text: q.options[i],
              tone: tone,
              state: !checked
                  ? (picked == q.options[i] ? _Opt.selected : _Opt.idle)
                  : q.options[i] == q.correct
                      ? _Opt.right
                      : (picked == q.options[i] ? _Opt.wrong : _Opt.dim),
              onTap: checked ? null : () => setState(() => picked = q.options[i]),
            ),
          ),
      ],
    );
  }

  // ---- harf dizme ----

  Widget _lettersBody(Question q, Tone tone) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Sheet(
          topColor: tone.color,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _head(q, tone),
              SizedBox(height: 12),
              _stem(q, tone),
              SizedBox(height: 12),
              Text(q.ask, style: T.sans(13.5, color: C.sl)),
            ],
          ),
        ),
        SizedBox(height: 16),
        Container(
          constraints: BoxConstraints(minHeight: 64),
          padding: EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: C.surface2,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final i in built)
                _Tile(
                  letter: q.tiles[i],
                  bg: !checked ? tone.soft : (wasRight ? C.okSoft : C.badSoft),
                  fg: !checked ? tone.color : (wasRight ? C.ok : C.bad),
                ),
            ],
          ),
        ),
        SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < q.tiles.length; i++)
              _Tile(
                letter: q.tiles[i],
                bg: C.paper,
                fg: C.ink,
                border: true,
                faded: built.contains(i),
                onTap: checked || built.contains(i)
                    ? null
                    : () => setState(() => built = [...built, i]),
              ),
          ],
        ),
        SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: QuietLink('Son harfi geri al',
              onTap: checked || built.isEmpty
                  ? null
                  : () => setState(
                      () => built = built.sublist(0, built.length - 1))),
        ),
      ],
    );
  }

  // ---- eşleştirme ----

  Widget _matchBody(Question q, Tone tone) {
    Widget cell(Item it, bool left) {
      final done = matchDone.contains(it.id);
      final sel = left && matchSel?.id == it.id;
      final shake = !left && shakeId == it.id;
      final border = done ? C.ok : (sel ? tone.color : (shake ? C.bad : C.line2));
      final bg = done ? C.okSoft : (sel ? tone.color : (shake ? C.badSoft : C.paper));
      final fg = done ? C.ok : (sel ? C.onTone : C.ink);
      return Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Semantics(
          button: true,
          selected: sel,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: done
                ? null
                : () {
                    if (left) {
                      setState(() => matchSel = it);
                    } else {
                      _matchRight(q, it);
                    }
                  },
            child: Container(
              height: 84,
              alignment: Alignment.centerLeft,
              padding: EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: bg,
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                left ? it.text : it.shownMeaning,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: left
                    ? T.serif(15.5, w: FontWeight.w600, color: fg, h: 1.25)
                    : T.serif(13.5, color: fg, h: 1.25),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Kicker(kickerFor(q.kind), tone: tone),
        SizedBox(height: 8),
        Text('Maddeyi anlamıyla eşleştir', style: T.display(22)),
        SizedBox(height: 6),
        Text(
            '${matchDone.length} / ${q.matchLeft.length} eşleşti  ·  önce soldan seç, sonra sağdaki anlamına dokun',
            style: T.sans(12, color: C.muted)),
        SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                child: Column(
                    children: [for (final it in q.matchLeft) cell(it, true)])),
            SizedBox(width: 8),
            Expanded(
                child: Column(
                    children: [for (final it in q.matchRight) cell(it, false)])),
          ],
        ),
      ],
    );
  }

  // ---- alt alan ----

  /// Cevaptan sonra gösterilen öteki anlamlar: sorulan anlam dışındakiler,
  /// birbirinin tekrarı olanlar ayıklanmış, en çok dört tane.
  List<String> _otherMeanings(Question q, Item it) {
    if (it.concept != null) return const [];
    final ans = q.answer ?? it.shownMeaning;
    final out = <String>[];
    for (final m in [...q.otherMeanings, ...meaningsOf(it)]) {
      if (m.isEmpty || m.startsWith('bk.') || m.startsWith('(')) continue;
      if (similarMeaning(m, ans) || norm(m) == norm(ans)) continue;
      if (out.any((o) => similarMeaning(o, m) || norm(o) == norm(m))) continue;
      out.add(m);
      if (out.length >= 4) break;
    }
    return out;
  }

  Widget _bottom(Question q, Tone tone) {
    if (q.kind == QKind.esle) {
      final all = matchDone.length == q.matchLeft.length;
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: PrimaryButton(all ? 'Devam et' : 'Hepsi eşleşince devam',
            color: tone.color, onTap: all ? () => _matchContinue(q) : null),
      );
    }
    if (!checked) {
      final ready =
          q.kind == QKind.harf ? built.length == q.word.length : picked != null;
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: PrimaryButton('Kontrol et',
            color: tone.color, onTap: ready ? _check : null),
      );
    }
    final it = q.item!;
    // Yanlış seçilen kavramın tanımı: farkı görmek için.
    final wrongConcept = !wasRight && it.concept != null && picked != null
        ? app.repo.conceptByName[picked]
        : null;
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.6),
      padding: EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        color: C.paper,
        border: Border(top: BorderSide(color: C.line)),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
              color: Color.fromRGBO(20, 20, 20, 0.08),
              blurRadius: 30,
              offset: Offset(0, -10))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
          Row(
            children: [
              Mascot(
                  mood: !wasRight
                      ? MascotMood.sad
                      : (run >= 3 ? MascotMood.party : MascotMood.happy),
                  size: 64,
                  pop: true),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        !wasRight
                            ? 'Bu sefer olmadı'
                            : (run >= 3 ? 'Harika!' : 'Doğru'),
                        style: T.display(22, color: wasRight ? C.ok : C.bad)),
                    if (wasRight && run >= 3)
                      Text('$run doğru üst üste',
                          style: T.sans(12.5, color: C.sl)),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 10),
          Text.rich(
            TextSpan(children: [
              TextSpan(
                  text: it.text,
                  style: TextStyle(fontWeight: FontWeight.w600)),
              TextSpan(text: ': ${q.answer ?? it.shownMeaning}'),
            ]),
            style: T.sans(13.5),
          ),
          if (_otherMeanings(q, it).isNotEmpty) ...[
            SizedBox(height: 10),
            Text(
                it.type == ItemType.essesli
                    ? 'Eş sesli; öteki anlamları'
                    : 'Sözcüğün öteki anlamları',
                style: T.sans(12, w: FontWeight.w600, color: C.muted)),
            SizedBox(height: 4),
            for (final (i, m) in _otherMeanings(q, it).indexed)
              Padding(
                padding: EdgeInsets.only(top: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                        width: 20,
                        child: Text('${i + 1}.',
                            style: T.mono(12, color: C.muted))),
                    Expanded(
                        child: Text(m, style: T.sans(13, color: C.sl, h: 1.4))),
                  ],
                ),
              ),
          ],
          if (wrongConcept != null) ...[
            SizedBox(height: 8),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: 'Senin seçtiğin '),
                TextSpan(
                    text: wrongConcept.name,
                    style: TextStyle(fontWeight: FontWeight.w600)),
                TextSpan(text: ': ${wrongConcept.def}'),
              ]),
              style: T.sans(13, color: C.sl),
            ),
          ],
          if (q.explain != null && q.explain!.isNotEmpty) ...[
            SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                  color: tone.soft, borderRadius: BorderRadius.circular(12)),
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: 'Ayırt et: ',
                      style: TextStyle(
                          fontWeight: FontWeight.w600, color: tone.color)),
                  TextSpan(text: q.explain!),
                ]),
                style: T.sans(13, color: C.ink),
              ),
            ),
          ],
          if (!wasRight) ...[
            SizedBox(height: 8),
            Text('Yarın tekrar sorulacak  ·  bu derste bir kez daha gelecek',
                style: T.sans(12, color: C.muted)),
          ],
                ],
              ),
            ),
          ),
          SizedBox(height: 14),
          PrimaryButton('Devam et', color: tone.color, onTap: _next),
        ],
      ),
    );
  }
}

enum _Opt { idle, selected, right, wrong, dim }

class _Option extends StatelessWidget {
  final String letter;
  final String text;
  final Tone tone;
  final _Opt state;
  final VoidCallback? onTap;
  const _Option(
      {required this.letter,
      required this.text,
      required this.tone,
      required this.state,
      this.onTap});

  @override
  Widget build(BuildContext context) {
    Color border = C.line2, bg = C.paper, fg = C.ink;
    String? note;
    switch (state) {
      case _Opt.selected:
        border = tone.color;
        bg = tone.color;
        fg = C.onTone;
        break;
      case _Opt.right:
        border = C.ok;
        bg = C.okSoft;
        note = 'Doğru';
        break;
      case _Opt.wrong:
        border = C.bad;
        bg = C.badSoft;
        note = 'Senin cevabın';
        break;
      case _Opt.dim:
        fg = C.muted;
        break;
      case _Opt.idle:
        break;
    }
    final noteColor = state == _Opt.right ? C.ok : C.bad;
    return Semantics(
      button: true,
      selected: state == _Opt.selected,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: BoxConstraints(minHeight: 52),
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Text(letter,
                  style: T.mono(12,
                      w: FontWeight.w600,
                      color: note != null ? noteColor : fg)),
              SizedBox(width: 12),
              Expanded(child: Text(text, style: T.serif(16, color: fg, h: 1.35))),
              if (note != null) ...[
                SizedBox(width: 8),
                Text(note,
                    style: T.sans(12, w: FontWeight.w600, color: noteColor)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final String letter;
  final Color bg;
  final Color fg;
  final bool border;
  final bool faded;
  final VoidCallback? onTap;
  const _Tile(
      {required this.letter,
      required this.bg,
      required this.fg,
      this.border = false,
      this.faded = false,
      this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: letter,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Opacity(
          opacity: faded ? 0.25 : 1,
          child: Container(
            width: 44,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              border: border ? Border.all(color: C.line2) : null,
              borderRadius: BorderRadius.circular(12),
            ),
            child: ExcludeSemantics(
              child: Text(letter,
                  style: T.display(22, color: fg)),
            ),
          ),
        ),
      ),
    );
  }
}
