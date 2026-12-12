import 'dart:math';

import 'models.dart';
import 'repository.dart';
import 'text.dart';

/// Tekrar aralıkları (gün): kutu 1..5.
const List<int> intervals = [0, 1, 3, 7, 14, 30];

enum QKind {
  anlam, kelime, tdkAnlam, hangiAnlam, cumle, bosluk, harf, esle,
  // anlamına göre cümleler ve anlatım ilkeleri
  turBul, ayirt, cumleBul, tanimBul, ipucu, paragraf,
}

const Set<QKind> conceptKinds = {
  QKind.turBul, QKind.ayirt, QKind.cumleBul, QKind.tanimBul, QKind.ipucu, QKind.paragraf,
};

class StemPart {
  final String text;
  final bool blank;
  final bool emph;
  const StemPart(this.text, {this.blank = false, this.emph = false});
}

class Question {
  final QKind kind;
  final Item? item;
  final String ask;
  final List<StemPart> stem;
  final bool stemIsSentence;
  final String? hint;
  final List<String> options;
  final String correct;
  final String? reveal; // kontrol sonrası boşlukta gösterilecek biçim
  final String? explain; // cevaptan sonra gösterilen ayırt etme notu
  final String? answer; // cevap ekranında gösterilecek anlam: sorunun sorduğu anlamın aynısı
  final List<String> otherMeanings; // çok anlamlı maddelerde diğer anlamlar
  final String? badge; // sorunun kaynağı (defterden, ek örnek)
  final String word; // harf dizme
  final List<String> tiles;
  final List<Item> matchLeft;
  final List<Item> matchRight;

  const Question({
    required this.kind,
    this.item,
    this.ask = '',
    this.stem = const [],
    this.stemIsSentence = false,
    this.hint,
    this.options = const [],
    this.correct = '',
    this.reveal,
    this.explain,
    this.answer,
    this.otherMeanings = const [],
    this.badge,
    this.word = '',
    this.tiles = const [],
    this.matchLeft = const [],
    this.matchRight = const [],
  });
}

extension QuestionCopy on Question {
  /// Yanlış cevaptan sonra aynı soru, seçenekleri karıştırılmış hâliyle tekrar sorulur.
  Question reshuffled(Random r) => Question(
        kind: kind,
        item: item,
        ask: ask,
        stem: stem,
        stemIsSentence: stemIsSentence,
        hint: hint,
        options: (options.toList()..shuffle(r)),
        correct: correct,
        reveal: reveal,
        explain: explain,
        answer: answer,
        otherMeanings: otherMeanings,
        badge: badge,
        word: word,
        tiles: (tiles.toList()..shuffle(r)),
        matchLeft: matchLeft,
        matchRight: (matchRight.toList()..shuffle(r)),
      );
}

Set<String> _toks(String s) =>
    norm(s).split(' ').where((w) => w.length >= 3).toSet();

/// İki anlam aynı şeyi mi söylüyor? Biri ötekini içeriyorsa ya da sözcüklerin
/// çoğu ortaksa aynı sayılır; böyle bir seçenek çeldirici yapılmaz.
bool similarMeaning(String a, String b) {
  final na = norm(a), nb = norm(b);
  if (na.isEmpty || nb.isEmpty) return false;
  if (na == nb) return true;
  if (na.length >= 4 && nb.length >= 4 && (na.contains(nb) || nb.contains(na))) {
    return true;
  }
  final ta = _toks(a), tb = _toks(b);
  if (ta.isEmpty || tb.isEmpty) return false;
  final inter = ta.intersection(tb).length;
  final small = ta.length < tb.length ? ta.length : tb.length;
  return inter >= 2 && inter / small >= 0.6;
}

/// Bir maddenin bilinen bütün anlamları (liste ve TDK).
List<String> meaningsOf(Item it) => [
      if (it.meaning.isNotEmpty) it.meaning,
      ...it.meanings,
      ...?it.tdk?.map((s) => s.meaning),
    ];

class ItemResult {
  bool ok = true;
  bool first = true;
}

class Session {
  final String mode;
  final List<Item> items;
  final List<Question> queue;
  final DateTime started = DateTime.now();
  int i = 0;
  final Map<String, ItemResult> results = {};
  int xp = 0;
  int right = 0;
  int wrong = 0;
  final Set<String> requeued = {};
  Session(this.mode, this.items, this.queue);

  Question? get current => i < queue.length ? queue[i] : null;

  void record(Item it, bool ok) {
    final r = results.putIfAbsent(it.id, () => ItemResult());
    if (r.first) {
      r.first = false;
      if (!ok) r.ok = false;
      xp += ok ? 10 : 0;
    } else {
      xp += ok ? 5 : 0;
    }
    if (ok) {
      right++;
    } else {
      wrong++;
    }
  }
}

class SessionSummary {
  final int xp;
  final double accuracy;
  final int streak;
  final int itemCount;
  final int firstTry;
  final int minutes;
  final List<Item> wrong;
  final int dueTomorrow;
  final String mode;
  const SessionSummary({
    required this.xp,
    required this.accuracy,
    required this.streak,
    required this.itemCount,
    required this.firstTry,
    required this.minutes,
    required this.wrong,
    required this.dueTomorrow,
    required this.mode,
  });
}

class _Form {
  final int index;
  final String token;
  const _Form(this.index, this.token);
}

class _Example {
  final String sentence;
  final _Form form;
  final String meaning;
  final int sense;
  const _Example(this.sentence, this.form, this.meaning, this.sense);
}

final RegExp _ws = RegExp(r'\s+');
final RegExp _leadWord = RegExp(r"^[0-9A-Za-zçğıöşüâîûÇĞİÖŞÜÂÎÛ'’]+");
final RegExp _trailPunct = RegExp(r"[^0-9A-Za-zçğıöşüâîûÇĞİÖŞÜÂÎÛ'’]+$");
final RegExp _leadPunct = RegExp(r"^[^0-9A-Za-zçğıöşüâîûÇĞİÖŞÜÂÎÛ]+");
final RegExp _punct = RegExp(r'[,.!?;:]');
final RegExp _onlyLetters = RegExp(r'^[a-zçğıöşüâîû]+$');

class SessionBuilder {
  final Repository repo;
  final Progress progress;
  final Random rnd;
  SessionBuilder(this.repo, this.progress, [Random? random])
      : rnd = random ?? Random();

  List<T> shuffled<T>(Iterable<T> a) => a.toList()..shuffle(rnd);
  List<T> pick<T>(Iterable<T> a, int n) {
    final s = shuffled(a);
    return s.length <= n ? s : s.sublist(0, n);
  }

  _Form? _findForm(String sentence, String word) {
    final w = norm(word).replaceAll(' ', '');
    if (w.length < 3) return null;
    final toks = sentence.split(_ws);
    for (var i = 0; i < toks.length; i++) {
      final c = norm(toks[i]);
      if (c.startsWith(w) && c.length - w.length <= 5) return _Form(i, toks[i]);
    }
    return null;
  }

  List<_Example> _examples(Item it) {
    final out = <_Example>[];
    final senses = it.tdk;
    if (senses == null) return out;
    for (var si = 0; si < senses.length; si++) {
      for (final ex in senses[si].examples) {
        if (ex.length > 140) continue;
        final f = _findForm(ex, it.core);
        if (f != null) out.add(_Example(ex, f, senses[si].meaning, si));
      }
    }
    return out;
  }

  List<QKind> kindsFor(Item it) {
    final c = it.concept;
    if (c != null) {
      return [
        QKind.turBul,
        QKind.turBul,
        QKind.ayirt,
        QKind.cumleBul,
        QKind.tanimBul,
        if (c.cues.isNotEmpty) QKind.ipucu,
        if (c.group == 'ilke') QKind.paragraf,
      ];
    }
    final single = !it.core.contains(' ');
    final n = norm(it.core).replaceAll(' ', '');
    final t = <QKind>[QKind.anlam, QKind.kelime];
    if (single && n.length <= 10 && n.length >= 3 && _onlyLetters.hasMatch(n)) {
      t.add(QKind.harf);
    }
    if (!single) t.add(QKind.bosluk);
    final senses = it.tdk;
    if (senses != null && senses.isNotEmpty) {
      t.add(QKind.tdkAnlam);
      final ex = _examples(it);
      if (ex.isNotEmpty) {
        t.add(QKind.cumle);
        t.add(QKind.cumle);
        if (senses.length >= 2) {
          t.add(QKind.hangiAnlam);
          t.add(QKind.hangiAnlam);
        }
      }
    }
    return t;
  }

  List<String> _distinct(Iterable<String> src, String correct, int n,
      {List<String> avoid = const []}) {
    final seen = <String>{norm(correct)};
    final out = <String>[];
    for (final s in src) {
      if (s.isEmpty || s.startsWith('bk.')) continue;
      if (similarMeaning(s, correct)) continue;
      if (avoid.any((a) => similarMeaning(s, a))) continue;
      if (out.any((o) => similarMeaning(o, s))) continue;
      if (seen.add(norm(s))) out.add(s);
      if (out.length >= n) break;
    }
    return out;
  }

  List<String> _others(Item it, String shown) => [
        for (final m in it.type == ItemType.essesli ? it.meanings : const <String>[])
          if (!similarMeaning(m, shown)) m,
      ];

  Question makeQuestion(Item it, QKind kind, List<Item> all) {
    if (it.concept != null) return _conceptQuestion(it, kind);
    if (conceptKinds.contains(kind)) return makeQuestion(it, QKind.anlam, all);
    final same = _sample(
        all, (x) => x.type == it.type && x != it && !x.lazy && x.meaning.isNotEmpty);
    final others = same.length >= 3
        ? same
        : _sample(repo.items, (x) => x != it && !x.lazy && x.meaning.isNotEmpty);
    final tag = typeLabel[it.type]!;

    switch (kind) {
      case QKind.anlam:
        final correct = it.type == ItemType.essesli && it.meanings.isNotEmpty
            ? it.meanings[rnd.nextInt(it.meanings.length)]
            : it.meaning;
        final d = _distinct(shuffled(others).map((x) => x.shownMeaning), correct, 3,
            avoid: meaningsOf(it));
        return Question(
          answer: correct,
          otherMeanings: _others(it, correct),
          kind: kind,
          item: it,
          ask: it.type == ItemType.essesli
              ? 'Bu sözcüğün anlamlarından biri hangisi?'
              : it.type == ItemType.yabanci
                  ? 'Türkçe karşılığı hangisi?'
                  : 'Anlamı hangisi?',
          stem: [StemPart(it.text)],
          options: shuffled([correct, ...d]),
          correct: correct,
        );
      case QKind.kelime:
        final m = it.type == ItemType.essesli && it.meanings.isNotEmpty
            ? it.meanings[rnd.nextInt(it.meanings.length)]
            : it.meaning;
        // Aynı anlama gelen başka bir madde çeldirici olmasın (eş anlamlılar).
        final cand = shuffled(others).where((x) =>
            norm(x.core) != norm(it.core) &&
            !meaningsOf(x).any((xm) => similarMeaning(xm, m)));
        final d = _distinct(cand.map((x) => x.text), it.text, 3);
        return Question(
          answer: m,
          otherMeanings: _others(it, m),
          kind: kind,
          item: it,
          ask: it.type == ItemType.yabanci
              ? 'Bu Türkçe karşılık hangi yabancı sözcüğün?'
              : 'Bu anlam hangi ${tag.toLowerCase() == 'deyim' ? 'deyimin' : it.type == ItemType.ata ? 'atasözünün' : 'sözcüğün'}?',
          stem: [StemPart(m)],
          stemIsSentence: true,
          options: shuffled([it.text, ...d]),
          correct: it.text,
        );
      case QKind.tdkAnlam:
        final correct = it.tdk!.first.meaning;
        final pool = _sample(
            repo.items, (x) => x != it && x.type == it.type && x.tdk != null);
        final d = _distinct(
            shuffled(pool).map((x) => x.tdk!.first.meaning), correct, 3,
            avoid: meaningsOf(it));
        if (d.length < 3) return makeQuestion(it, QKind.anlam, all);
        return Question(
          answer: correct,
          kind: kind,
          item: it,
          ask: 'TDK\'ya göre anlamı hangisi?',
          stem: [StemPart(it.text)],
          hint: it.tdk!.first.tags.isEmpty ? null : it.tdk!.first.tags,
          options: shuffled([correct, ...d]),
          correct: correct,
        );
      case QKind.hangiAnlam:
        final exs = _examples(it);
        if (exs.isEmpty || it.tdk!.length < 2) {
          return makeQuestion(it, QKind.anlam, all);
        }
        final e = exs[rnd.nextInt(exs.length)];
        final own = <String>[];
        for (var i = 0; i < it.tdk!.length; i++) {
          if (i != e.sense) own.add(it.tdk![i].meaning);
        }
        // Diğer anlamlar çeldirici; cümledeki anlama çok yakın olanlar çıkarılır.
        var d = _distinct(shuffled(own), e.meaning, 3);
        if (d.length < 3) {
          final pool = _sample(repo.items, (x) => x != it && x.tdk != null);
          d = _distinct([
            ...d,
            ...shuffled(pool).map((x) => x.tdk!.first.meaning)
          ], e.meaning, 3, avoid: meaningsOf(it));
        }
        if (d.length < 2) return makeQuestion(it, QKind.anlam, all);
        final toks = e.sentence.split(_ws);
        final pre = _leadPunct.stringMatch(e.form.token) ?? '';
        final body = e.form.token.substring(pre.length);
        final post = _trailPunct.stringMatch(body) ?? '';
        final word = body.substring(0, body.length - post.length);
        final before =
            '${e.form.index > 0 ? '${toks.sublist(0, e.form.index).join(' ')} ' : ''}$pre';
        final after =
            '$post${e.form.index < toks.length - 1 ? ' ${toks.sublist(e.form.index + 1).join(' ')}' : ''}';
        if (word.isEmpty) return makeQuestion(it, QKind.anlam, all);
        return Question(
          kind: kind,
          item: it,
          ask: 'Renkli, altı çizili sözcük bu cümlede hangi anlamda kullanılmıştır?',
          stem: [
            if (before.isNotEmpty) StemPart(before),
            StemPart(word, emph: true),
            if (after.isNotEmpty) StemPart(after),
          ],
          stemIsSentence: true,
          options: shuffled([e.meaning, ...d]),
          correct: e.meaning,
          answer: e.meaning,
          otherMeanings: [
            for (final o in own)
              if (!similarMeaning(o, e.meaning) && !o.startsWith('bk.')) o
          ].take(3).toList(),
        );
      case QKind.cumle:
        final exs = _examples(it);
        if (exs.isEmpty) return makeQuestion(it, QKind.anlam, all);
        final e = exs[rnd.nextInt(exs.length)];
        final d = _distinct(
            shuffled(others.where((x) => !x.core.contains(' ')))
                .map((x) => x.core),
            it.core,
            3);
        if (d.length < 3) return makeQuestion(it, QKind.anlam, all);
        final toks = e.sentence.split(_ws);
        final pre = _leadPunct.stringMatch(e.form.token) ?? '';
        final body = e.form.token.substring(pre.length);
        final shownForm = _leadWord.stringMatch(body) ?? '';
        if (shownForm.isEmpty) return makeQuestion(it, QKind.anlam, all);
        final before =
            '${e.form.index > 0 ? '${toks.sublist(0, e.form.index).join(' ')} ' : ''}$pre';
        final after =
            '${body.substring(shownForm.length)}${e.form.index < toks.length - 1 ? ' ${toks.sublist(e.form.index + 1).join(' ')}' : ''}';
        return Question(
          kind: kind,
          item: it,
          ask: 'Cümledeki boşluğa hangi sözcük gelir?',
          stem: [
            if (before.isNotEmpty) StemPart(before),
            const StemPart('', blank: true),
            if (after.isNotEmpty) StemPart(after),
          ],
          stemIsSentence: true,
          hint: e.meaning,
          options: shuffled([it.core, ...d]),
          correct: it.core,
          answer: e.meaning,
          reveal: shownForm,
        );
      case QKind.harf:
        final w = norm(it.core).replaceAll(' ', '');
        return Question(
          kind: kind,
          item: it,
          ask: 'Harfleri dizerek sözcüğü yaz',
          stem: [StemPart(it.shownMeaning)],
          stemIsSentence: true,
          answer: it.shownMeaning,
          otherMeanings: _others(it, it.shownMeaning),
          word: w,
          tiles: shuffled(w.split('')),
          correct: w,
        );
      case QKind.bosluk:
        final words = it.core.split(' ');
        final cand = <int>[];
        for (var i = 0; i < words.length; i++) {
          if (norm(words[i]).length >= 4) cand.add(i);
        }
        final idx = cand.isEmpty ? 0 : cand[rnd.nextInt(cand.length)];
        final target = norm(words[idx]);
        final bank = <String>[];
        for (final x in pick(others, 40)) {
          for (final w in x.core.split(' ')) {
            final c = norm(w);
            if (c.length >= 3 && c != target && (c.length - target.length).abs() <= 2) {
              bank.add(w.replaceAll(_punct, ''));
            }
          }
        }
        final shown = words[idx].replaceAll(_punct, '');
        // Boşluğa konunca başka gerçek bir deyim/atasözü oluşturan sözcük çeldirici olmaz.
        bool formsOther(String w) {
          final alt = [...words]..[idx] = w;
          final k = norm(alt.join(' '));
          return repo.byKey.containsKey('deyim:$k') ||
              repo.byKey.containsKey('ata:$k');
        }
        final d = _distinct(shuffled(bank).where((w) => !formsOther(w)), shown, 3);
        if (d.length < 3) return makeQuestion(it, QKind.anlam, all);
        return Question(
          kind: kind,
          item: it,
          ask: 'Boşluğu doldur',
          stem: [
            if (idx > 0) StemPart('${words.sublist(0, idx).join(' ')} '),
            const StemPart('', blank: true),
            if (idx < words.length - 1)
              StemPart(' ${words.sublist(idx + 1).join(' ')}'),
          ],
          hint: it.meaning,
          options: shuffled([shown, ...d]),
          correct: shown,
          answer: it.meaning,
          reveal: shown,
        );
      case QKind.esle:
        return makeMatch([it]);
      case QKind.turBul:
      case QKind.ayirt:
      case QKind.cumleBul:
      case QKind.tanimBul:
      case QKind.ipucu:
      case QKind.paragraf:
        return makeQuestion(it, QKind.anlam, all);
    }
  }

  // ---- anlamına göre cümleler ve anlatım ilkeleri ----

  Question _conceptQuestion(Item it, QKind kind) {
    final c = it.concept!;
    final box = progress.items[it.id]?.b ?? 0;
    final ilke = c.group == 'ilke';
    var k = kind;
    if (!conceptKinds.contains(k)) k = QKind.turBul;
    if (k == QKind.ipucu && c.cues.isEmpty) k = QKind.turBul;
    if (k == QKind.paragraf && (!ilke || c.examples.length < 2)) k = QKind.turBul;
    if (k == QKind.ayirt && c.contrast.isEmpty) k = QKind.turBul;

    // Çeldiriciler: önce en çok karıştırılanlar, sonra aynı gruptan diğerleri.
    List<Concept> distractors(int n) {
      final out = <Concept>[];
      for (final id in shuffled(c.contrast)) {
        final x = repo.conceptById[id];
        if (x != null && !out.contains(x)) out.add(x);
        if (out.length >= n) return out;
      }
      final rest = repo.concepts.where((x) =>
          x.group == c.group &&
          x.id != c.id &&
          !c.avoid.contains(x.id) &&
          !x.avoid.contains(c.id) &&
          !out.contains(x));
      out.addAll(pick(rest, n - out.length));
      return out;
    }

    // Kutu yükseldikçe defterdeki yıldızlı (zor) cümleler daha sık gelir.
    ConceptExample example(Concept x, {Set<String> not = const {}}) {
      final pool = x.examples.where((e) => !not.contains(e.text)).toList();
      final src = pool.isEmpty ? x.examples : pool;
      final hard = src.where((e) => e.hard).toList();
      if (box >= 2 && hard.isNotEmpty && rnd.nextBool()) {
        return hard[rnd.nextInt(hard.length)];
      }
      return src[rnd.nextInt(src.length)];
    }

    String badge(ConceptExample e) => e.fromNotebook ? 'defterden' : 'ek örnek';
    final groupWord = ilke ? 'anlatım özelliği' : 'anlam';

    switch (k) {
      case QKind.ayirt:
        final pairId = shuffled(c.contrast.take(2)).first;
        final p = repo.conceptById[pairId];
        if (p == null) return _conceptQuestion(it, QKind.turBul);
        final e = example(c);
        return Question(
          kind: k,
          item: it,
          ask: 'Bu cümle hangisine örnektir?',
          stem: [StemPart(e.text)],
          stemIsSentence: true,
          options: shuffled([c.name, p.name]),
          correct: c.name,
          explain: c.tip,
          badge: badge(e),
        );
      case QKind.cumleBul:
        final e = example(c);
        final opts = <String>[e.text];
        for (final d in distractors(3)) {
          final t = example(d, not: opts.toSet()).text;
          if (!opts.contains(t)) opts.add(t);
        }
        return Question(
          kind: k,
          item: it,
          ask: ilke
              ? 'Hangi cümle bu anlatım özelliğine örnektir?'
              : 'Hangisi bu türde bir cümledir?',
          stem: [StemPart(c.name)],
          options: shuffled(opts),
          correct: e.text,
          explain: c.tip,
          badge: badge(e),
        );
      case QKind.tanimBul:
        return Question(
          kind: k,
          item: it,
          ask: ilke
              ? 'Bu tanım hangi anlatım ilkesine ait?'
              : 'Bu tanım hangi cümle türüne ait?',
          stem: [StemPart(c.def)],
          stemIsSentence: true,
          options: shuffled([c.name, ...distractors(3).map((x) => x.name)]),
          correct: c.name,
          explain: c.tip,
          badge: c.defFromNotebook ? 'defterden' : null,
        );
      case QKind.ipucu:
        final cue = c.cues[rnd.nextInt(c.cues.length)];
        final ds = distractors(6)
            .where((x) => !x.cues.any((q) => norm(q) == norm(cue)))
            .take(3)
            .map((x) => x.name);
        return Question(
          kind: k,
          item: it,
          ask: 'Bu ifade daha çok hangi ${ilke ? 'anlatım özelliğinin' : 'cümle türünün'} ipucudur?',
          stem: [StemPart(cue)],
          options: shuffled([c.name, ...ds]),
          correct: c.name,
          explain: c.tip,
        );
      case QKind.paragraf:
        final a = example(c);
        final b = example(c, not: {a.text});
        return Question(
          kind: k,
          item: it,
          ask: 'Bu paragrafta yazarın hangi anlatım özelliği öne çıkıyor?',
          stem: [StemPart('${a.text} ${b.text}')],
          stemIsSentence: true,
          options: shuffled([c.name, ...distractors(3).map((x) => x.name)]),
          correct: c.name,
          explain: c.tip,
          badge: a.fromNotebook || b.fromNotebook ? 'defterden' : 'ek örnek',
        );
      default:
        final e = example(c);
        return Question(
          kind: QKind.turBul,
          item: it,
          ask: 'Bu cümlede hangi $groupWord var?',
          stem: [StemPart(e.text)],
          stemIsSentence: true,
          options: shuffled([c.name, ...distractors(3).map((x) => x.name)]),
          correct: c.name,
          explain: c.tip,
          badge: badge(e),
        );
    }
  }

  /// Büyük listelerde tümünü süzmek yerine rastgele örnek alır.
  List<Item> _sample(List<Item> src, bool Function(Item) test, [int want = 60]) {
    if (src.length <= 4000) return src.where(test).toList();
    final out = <Item>[];
    final seen = <int>{};
    var guard = 0;
    while (out.length < want && guard++ < want * 40) {
      final k = rnd.nextInt(src.length);
      if (!seen.add(k)) continue;
      if (test(src[k])) out.add(src[k]);
    }
    return out;
  }

  Question makeMatch(List<Item> list) => Question(
        kind: QKind.esle,
        ask: 'Solda bir madde seç, sağda anlamını bul',
        matchLeft: list,
        matchRight: shuffled(list),
      );

  /// Günün dersi: önce vadesi gelen tekrarlar (en çok %60), sonra katman
  /// sırasıyla yeni maddeler.
  Future<Session> build(String mode, int size, {int? today}) async {
    final t = today ?? dayNum(DateTime.now());
    final all = repo.pool(mode);
    final due = <Item>[];
    progress.items.forEach((id, s) {
      final it = repo.byId[id];
      if (it != null && s.d <= t && repo.inMode(it, mode)) due.add(it);
    });
    due.shuffle(rnd);
    due.sort((a, b) => progress.items[a.id]!.b.compareTo(progress.items[b.id]!.b));

    final fresh = _freshItems(all, mode, size * 3);
    final dueCap = (size * 0.6).round();
    final items = <Item>[...due.take(dueCap)];
    for (final it in fresh) {
      if (items.length >= size) break;
      if (!items.contains(it)) items.add(it);
    }
    for (final it in due.skip(dueCap)) {
      if (items.length >= size) break;
      items.add(it);
    }
    if (items.length < 4) {
      for (final it in pick(all, size * 2)) {
        if (items.length >= size) break;
        if (!items.contains(it)) items.add(it);
      }
    }

    await repo.ensureTdk(items);
    await repo.warmLetters(pick(['a', 'b', 'd', 'g', 'k', 'm', 's', 't', 'y'], 2));

    final qs = <Question>[];
    for (final it in items) {
      final s = progress.items[it.id];
      final weak = s == null || s.b <= 1;
      final kinds = _kindsForBox(it, s?.b ?? 0);
      final k1 = kinds[rnd.nextInt(kinds.length)];
      qs.add(makeQuestion(it, k1, all));
      if (weak && kinds.toSet().length > 1) {
        final rest = kinds.where((k) => k != k1).toList();
        qs.add(makeQuestion(it, rest[rnd.nextInt(rest.length)], all));
      }
    }
    qs.shuffle(rnd);
    for (var i = 1; i < qs.length; i++) {
      if (qs[i].item == qs[i - 1].item) {
        final j = qs.indexWhere((q) => q.item != qs[i - 1].item, i + 1);
        if (j > 0) {
          final tmp = qs[i];
          qs[i] = qs[j];
          qs[j] = tmp;
        }
      }
    }
    if (items.length >= 5) {
      qs.insert(qs.length ~/ 2, makeMatch(pick(items, 5)));
    }
    if (items.length >= 10) qs.add(makeMatch(pick(items, 5)));
    return Session(mode, items, qs);
  }

  /// Kutu yükseldikçe soru zorlaşır: düşük kutuda tanıma, yüksek kutuda
  /// bağlam soruları öne çıkar.
  List<QKind> _kindsForBox(Item it, int box) {
    final all = kindsFor(it);
    if (it.concept != null) {
      if (box <= 1) {
        return all
            .where((k) => k == QKind.turBul || k == QKind.tanimBul || k == QKind.ipucu)
            .toList();
      }
      return [...all, QKind.ayirt, QKind.cumleBul, if (it.type == ItemType.ilke) QKind.paragraf];
    }
    if (box <= 1) return all;
    final hard = all
        .where((k) =>
            k == QKind.cumle ||
            k == QKind.hangiAnlam ||
            k == QKind.bosluk ||
            k == QKind.harf)
        .toList();
    return hard.isEmpty ? all : [...hard, ...hard, ...all];
  }

  List<Item> _freshItems(List<Item> all, String mode, int want) {
    bool unseen(Item i) => !progress.items.containsKey(i.id);
    if (mode != 'karma') {
      final out = <Item>[];
      for (var tier = 0; tier <= 6 && out.length < want; tier++) {
        final inTier = all.where((i) => i.tier == tier && unseen(i));
        out.addAll(pick(inTier, want - out.length));
      }
      return out;
    }
    // Karma: her türden dengeli, katman sırasıyla.
    final q = <ItemType, List<Item>>{};
    for (final t in ItemType.values) {
      final list = <Item>[];
      for (var tier = 0; tier <= 6 && list.length < want; tier++) {
        final inTier = all.where((i) => i.type == t && i.tier == tier && unseen(i));
        list.addAll(pick(inTier, want - list.length));
      }
      q[t] = list;
    }
    const order = [
      ItemType.deyim, ItemType.deyim, ItemType.deyim, ItemType.deyim,
      ItemType.ata, ItemType.ata, ItemType.kelime, ItemType.kelime,
      ItemType.cumle, ItemType.cumle, ItemType.ilke,
      ItemType.essesli, ItemType.yabanci,
    ];
    // Öncelikli maddeler (eklenen, LGS'de sorulan, ders kitabı) türden bağımsız öne gelir.
    final out = <Item>[];
    final top = all.where((i) => i.tier <= 1 && unseen(i)).toList()..shuffle(rnd);
    top.sort((a, b) => a.tier.compareTo(b.tier));
    out.addAll(top.take(want ~/ 2));
    var guard = 0;
    while (out.length < want && guard++ < 200) {
      var moved = false;
      for (final t in order) {
        final l = q[t]!;
        while (l.isNotEmpty && out.contains(l.first)) {
          l.removeAt(0);
        }
        if (l.isNotEmpty) {
          out.add(l.removeAt(0));
          moved = true;
        }
      }
      if (!moved) break;
    }
    return out;
  }
}

/// Ders sonucunu ilerlemeye işler ve özet döndürür.
SessionSummary applySession(Session s, Progress p, Repository repo, {int? today}) {
  final t = today ?? dayNum(DateTime.now());
  var firstTry = 0;
  s.results.forEach((id, r) {
    final st = p.items.putIfAbsent(id, () => ItemState(d: t));
    if (r.ok) {
      firstTry++;
      st.b = min(5, st.b + 1);
      st.r++;
      st.d = t + intervals[st.b];
    } else {
      st.b = 0;
      st.w++;
      st.d = t + 1;
    }
  });
  final total = s.right + s.wrong;
  final acc = total == 0 ? 0.0 : s.right / total;
  if (acc >= 0.8) s.xp += 20;
  final d = p.days.putIfAbsent(numToYmd(t), () => DayRec());
  d.s++;
  d.c += s.right;
  d.w += s.wrong;
  d.x += s.xp;
  p.xp += s.xp;
  if (p.lastDay != t) {
    p.streak = p.lastDay == t - 1 ? p.streak + 1 : 1;
    p.lastDay = t;
    p.best = max(p.best, p.streak);
  }
  final wrong = <Item>[];
  s.results.forEach((id, r) {
    final it = repo.byId[id];
    if (!r.ok && it != null) wrong.add(it);
  });
  var dueTomorrow = 0;
  p.items.forEach((_, st) {
    if (st.d <= t + 1) dueTomorrow++;
  });
  return SessionSummary(
    xp: s.xp,
    accuracy: acc,
    streak: p.streak,
    itemCount: s.results.length,
    firstTry: firstTry,
    minutes: max(1, DateTime.now().difference(s.started).inMinutes),
    wrong: wrong,
    dueTomorrow: dueTomorrow,
    mode: s.mode,
  );
}
