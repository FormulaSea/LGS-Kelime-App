import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelime_avi/models.dart';
import 'package:kelime_avi/repository.dart';
import 'package:kelime_avi/session.dart';
import 'package:kelime_avi/text.dart';
import 'package:kelime_avi/updater.dart';

void main() {
  test('Türkçe küçük harf ve anahtar', () {
    expect(trLower('IŞIK İĞNE'), 'ışık iğne');
    expect(norm('Göz atmak!'), 'göz atmak');
    expect(coreOf('Bel bağlamak (birine)'), 'Bel bağlamak');
    expect(coreOf('Aba altından sopa / değnek göstermek'),
        'Aba altından sopa göstermek');
    expect(trNum(97738), '97.738');
    expect(Repository.letterOf('Şeker'), 's2');
    expect(Repository.letterOf('ılık'), 'i2');
    expect(Repository.letterOf('İnce'), 'i');
  });

  test('sürüm karşılaştırma', () {
    expect(compareVersions('v0.2.0', '0.1.1'), greaterThan(0));
    expect(compareVersions('v0.1.10', '0.1.9'), greaterThan(0));
    expect(compareVersions('v0.2.0', '0.2.0+3'), 0);
    expect(compareVersions('v0.1.1', '0.2.0'), lessThan(0));
  });

  group('içerik ve ders', () {
    late Repository repo;

    setUpAll(() async {
      repo = Repository((p) => File(p).readAsString());
      await repo.load([]);
    });

    test('tüm kaynaklar yüklenir', () {
      expect(repo.items.length, greaterThan(97000));
      expect(repo.countMode('kitap'), greaterThan(100));
      expect(repo.countMode('deyim'), greaterThan(2500));
      expect(repo.countMode('ata'), greaterThan(1000));
      expect(repo.byId.length, repo.items.length);
    });

    test('TDK anlamı harf dosyasından gelir', () async {
      final it = repo.items.firstWhere((i) => i.lazy && i.text == 'jaguar');
      await repo.ensureTdk([it]);
      expect(it.lazy, isFalse);
      expect(it.tdk, isNotNull);
      expect(it.meaning, contains('Kedigillerden'));
    });

    test('ders kurulur, her sorunun doğru cevabı seçeneklerde', () async {
      for (final mode in ['karma', 'kitap', 'deyim', 'kelime', 'essesli', 'cumle', 'ilke']) {
        final p = Progress();
        final s =
            await SessionBuilder(repo, p, Random(7)).build(mode, 12, today: 100);
        expect(s.items.length, min(12, repo.countMode(mode)), reason: mode);
        expect(s.queue.length, greaterThanOrEqualTo(12), reason: mode);
        for (final q in s.queue) {
          if (q.kind == QKind.esle) {
            expect(q.matchLeft.length, 5);
            expect(q.matchRight.toSet(), q.matchLeft.toSet());
          } else if (q.kind == QKind.harf) {
            expect(q.tiles.join().length, q.word.length);
          } else {
            final blanks = q.stem.where((p) => p.blank).length;
            final emphs = q.stem.where((p) => p.emph).toList();
            if (q.kind == QKind.cumle || q.kind == QKind.bosluk) {
              expect(blanks, 1, reason: '$mode ${q.kind} ${q.item?.text}');
              expect(q.reveal, isNotEmpty);
            }
            if (q.kind == QKind.hangiAnlam) {
              expect(emphs.length, 1, reason: '$mode ${q.item?.text}');
              expect(emphs.single.text.trim(), isNotEmpty);
            }
            expect(q.stem.where((p) => !p.blank).every((p) => p.text.isNotEmpty),
                isTrue,
                reason: '$mode ${q.kind} ${q.item?.text}');
            expect(q.options.length,
                greaterThanOrEqualTo(q.kind == QKind.ayirt ? 2 : 3),
                reason: '$mode ${q.kind} ${q.item?.text}');
            expect(q.options.contains(q.correct), isTrue,
                reason: '$mode ${q.kind} ${q.item?.text}');
            expect(q.options.toSet().length, q.options.length,
                reason: '$mode ${q.kind} ${q.item?.text}');
          }
        }
      }
    });

    test('her bağlam sorusunda boşluk ya da vurgulu sözcük var', () {
      final b = SessionBuilder(repo, Progress(), Random(5));
      var cumle = 0, hangi = 0;
      for (final it in repo.items.where((i) => i.tdk != null)) {
        final kinds = b.kindsFor(it).toSet();
        if (kinds.contains(QKind.cumle)) {
          final q = b.makeQuestion(it, QKind.cumle, repo.items);
          if (q.kind == QKind.cumle) {
            cumle++;
            expect(q.stem.where((p) => p.blank).length, 1, reason: it.text);
            expect(q.options.contains(q.correct), isTrue, reason: it.text);
          }
        }
        if (kinds.contains(QKind.hangiAnlam)) {
          final q = b.makeQuestion(it, QKind.hangiAnlam, repo.items);
          if (q.kind == QKind.hangiAnlam) {
            hangi++;
            final e = q.stem.where((p) => p.emph).toList();
            expect(e.length, 1, reason: it.text);
            expect(e.single.text, isNotEmpty, reason: it.text);
          }
        }
      }
      expect(cumle, greaterThan(100));
      expect(hangi, greaterThan(20));
    });

    test('kavram verisi: 31 kavram, yeterli örnek, tekrarsız cümle', () {
      expect(repo.concepts.length, 31);
      expect(repo.countMode('cumle'), 21);
      expect(repo.countMode('ilke'), 10);
      final seen = <String, String>{};
      for (final c in repo.concepts) {
        expect(c.examples.length, greaterThanOrEqualTo(6), reason: c.id);
        expect(c.tip, isNotEmpty, reason: c.id);
        for (final id in [...c.contrast, ...c.avoid]) {
          expect(repo.conceptById.containsKey(id), isTrue, reason: '${c.id} -> $id');
          expect(repo.conceptById[id]!.group, c.group, reason: '${c.id} -> $id');
        }
        for (final e in c.examples) {
          expect(seen.containsKey(e.text), isFalse,
              reason: '${e.text} hem ${seen[e.text]} hem ${c.id}');
          seen[e.text] = c.id;
        }
      }
    });

    test('kavram soruları: her tip, her kavram, doğru cevap tek ve seçeneklerde', () {
      final b = SessionBuilder(repo, Progress(), Random(9));
      for (final it in repo.items.where((i) => i.concept != null)) {
        for (final k in conceptKinds) {
          for (var r = 0; r < 6; r++) {
            final q = b.makeQuestion(it, k, repo.items);
            final why = '${it.text} ${q.kind}';
            expect(conceptKinds.contains(q.kind), isTrue, reason: why);
            expect(q.options.contains(q.correct), isTrue, reason: why);
            expect(q.options.toSet().length, q.options.length, reason: why);
            expect(q.options.length,
                greaterThanOrEqualTo(q.kind == QKind.ayirt ? 2 : 3),
                reason: why);
            expect(q.stem.every((p) => p.text.isNotEmpty), isTrue, reason: why);
            // çeldirici kavram adı, kaçınılacaklar listesinde olmamalı
            for (final o in q.options) {
              final oc = repo.conceptByName[o];
              if (oc != null && oc != it.concept) {
                expect(it.concept!.avoid.contains(oc.id), isFalse, reason: '$why $o');
                expect(oc.group, it.concept!.group, reason: '$why $o');
              }
            }
          }
        }
      }
    });

    test('soru içinde anlam tutarlı: cevap ekranı sorulan anlamı gösterir', () async {
      final b = SessionBuilder(repo, Progress(), Random(11));
      final dag = repo.items.firstWhere(
          (i) => i.type == ItemType.essesli && i.core == 'dağ');
      for (var r = 0; r < 30; r++) {
        final q = b.makeQuestion(dag, QKind.anlam, repo.items);
        expect(q.answer, q.correct);
        expect(dag.meanings.contains(q.correct), isTrue);
        expect(q.otherMeanings.any((m) => similarMeaning(m, q.correct)), isFalse);
      }
      final sample = repo.items
          .where((i) => i.concept == null && !i.lazy && i.meaning.isNotEmpty)
          .toList()
        ..shuffle(Random(3));
      final checked = sample.take(1500).toList();
      await repo.ensureTdk(checked);
      var n = 0;
      for (final it in checked) {
        for (final k in b.kindsFor(it).toSet()) {
          final q = b.makeQuestion(it, k, repo.items);
          if (q.kind == QKind.esle) continue;
          final why = '${it.text} ${q.kind}';
          expect(q.answer, isNotNull, reason: why);
          expect(q.answer, isNotEmpty, reason: why);
          if (q.kind == QKind.anlam ||
              q.kind == QKind.tdkAnlam ||
              q.kind == QKind.hangiAnlam) {
            expect(q.answer, q.correct, reason: why);
            for (final o in q.options) {
              if (o == q.correct) continue;
              expect(similarMeaning(o, q.correct), isFalse, reason: '$why: $o');
              if (q.kind != QKind.hangiAnlam) {
                expect(meaningsOf(it).any((m) => similarMeaning(m, o)), isFalse,
                    reason: '$why: $o');
              }
            }
          }
          if (q.kind == QKind.kelime) {
            expect(q.stem.single.text, q.answer, reason: why);
            for (final o in q.options.where((o) => o != q.correct)) {
              final other = repo.items.firstWhere((x) => x.text == o);
              expect(meaningsOf(other).any((m) => similarMeaning(m, q.answer!)),
                  isFalse,
                  reason: '$why: $o');
            }
          }
          expect(q.options.any((o) => o.startsWith('bk.')), isFalse, reason: why);
          n++;
        }
      }
      expect(n, greaterThan(2000));
    });

    test('benzer anlam ölçüsü', () {
      expect(similarMeaning('"Yürü" komutu', 'Askerlikte yürü komutu'), isTrue);
      expect(similarMeaning('Göğün en yüksek katı',
          'İslam inanışına göre göğün en yüksek katı'), isTrue);
      expect(similarMeaning('Çevresinden yüksek yer şekli',
          'Kızgın demirle vurulan damga'), isFalse);
      expect(similarMeaning('İyi, güzel', 'Çabuk olan, süratli'), isFalse);
    });

    test('karma ders ders kitabı maddelerini öne alır', () async {
      final s = await SessionBuilder(repo, Progress(), Random(3))
          .build('karma', 12, today: 100);
      expect(s.items.where((i) => i.tier <= 1).length, greaterThanOrEqualTo(6));
    });

    test('sonuç ilerlemeye işlenir: kutu, tekrar günü, seri', () async {
      final p = Progress();
      final s =
          await SessionBuilder(repo, p, Random(1)).build('kitap', 12, today: 100);
      final a = s.items[0], b = s.items[1];
      s.record(a, true);
      s.record(b, false);
      s.record(b, true);
      final sum = applySession(s, p, repo, today: 100);
      expect(p.items[a.id]!.b, 1);
      expect(p.items[a.id]!.d, 101);
      expect(p.items[b.id]!.b, 0);
      expect(p.items[b.id]!.d, 101);
      expect(p.items[b.id]!.w, 1);
      expect(p.streak, 1);
      expect(sum.wrong.single.id, b.id);
      expect(sum.firstTry, 1);

      // ertesi gün: vadesi gelenler derse girer, seri uzar
      final s2 =
          await SessionBuilder(repo, p, Random(2)).build('kitap', 12, today: 101);
      expect(s2.items.contains(a), isTrue);
      expect(s2.items.contains(b), isTrue);
      s2.record(a, true);
      applySession(s2, p, repo, today: 101);
      expect(p.items[a.id]!.b, 2);
      expect(p.items[a.id]!.d, 104);
      expect(p.streak, 2);
    });

    test('yedek gidip gelir', () {
      final p = Progress(xp: 40, streak: 3, best: 5, lastDay: 100);
      p.items['kelime:arpa'] = ItemState(b: 2, d: 104, w: 1, r: 3);
      p.days['2026-12-09'] = DayRec(s: 1, c: 10, w: 2, x: 120);
      p.custom.add(['deyim', 'göz atmak', 'kısaca bakmak']);
      final q = Progress.fromJson(p.toJson());
      expect(q.items['kelime:arpa']!.d, 104);
      expect(q.days['2026-12-09']!.x, 120);
      expect(q.custom.single[1], 'göz atmak');
      expect(q.streak, 3);
    });

    test('kelime ekle öne alır', () {
      final it = repo.addOrPromote(ItemType.deyim, 'Deneme deyimi yapmak', 'sınamak');
      expect(it, isNotNull);
      expect(it!.tier, 0);
      final again = repo.addOrPromote(ItemType.deyim, 'deneme deyimi yapmak', 'x');
      expect(identical(again, it), isTrue);
    });
  });
}
