import 'dart:convert';

import 'models.dart';
import 'text.dart';

typedef AssetLoader = Future<String> Function(String path);

/// Tüm içerik: ders kitabı listesi, deyim/atasözü/eş sesli/yabancı listeleri
/// ve TDK Güncel Türkçe Sözlük. TDK anlamları harf dosyalarından gerektiğinde
/// yüklenir; açılışta yalnızca başlık listesi okunur.
class Repository {
  final AssetLoader loader;
  Repository(this.loader);

  final List<Item> items = [];
  final Map<String, Item> byId = {};
  final Map<String, Item> byKey = {};
  final Map<ItemType, int> countByType = {};
  final Map<String, Map<String, dynamic>> _letters = {};
  final Map<String, Future<Map<String, dynamic>>> _loading = {};
  Map<String, dynamic> _coreTdk = {};
  final List<Concept> concepts = [];
  final Map<String, Concept> conceptById = {};
  final Map<String, Concept> conceptByName = {};
  int tdkCount = 0;
  bool ready = false;

  static const Map<String, String> _letterFile = {
    'ç': 'c2', 'ğ': 'g2', 'ı': 'i2', 'ö': 'o2', 'ş': 's2', 'ü': 'u2', 'â': 'a2',
  };

  static String letterOf(String w) {
    final l = trLower(w);
    if (l.isEmpty) return 'x';
    final c = l[0];
    if ('abcdefghijklmnoprstuvyz'.contains(c)) return c;
    return _letterFile[c] ?? 'x';
  }

  Item? _add(ItemType type, int tier, String text, String meaning,
      [List<String>? meanings]) {
    final key = '${type.name}:${norm(coreOf(text))}';
    final id = '${type.name}:${norm(text)}';
    if (byId.containsKey(id)) return null;
    final ex = byKey[key];
    if (ex != null) {
      if (tier < ex.tier) ex.tier = tier;
      return null;
    }
    final it = Item(
      id: id,
      type: type,
      tier: tier,
      text: text,
      core: coreOf(text),
      meaning: meaning,
      meanings: meanings ?? [meaning],
    );
    items.add(it);
    byId[id] = it;
    byKey[key] = it;
    return it;
  }

  void _addPairs(dynamic list, ItemType type, int tier) {
    if (list is! List) return;
    for (final r in list) {
      if (r is List && r.length >= 2) {
        _add(type, tier, r[0].toString(), r[1].toString());
      }
    }
  }

  List<TdkSense> _coreSenses(dynamic raw) {
    final out = <TdkSense>[];
    if (raw is List) {
      for (final a in raw) {
        if (a is List && a.isNotEmpty && !a[0].toString().startsWith('bk.')) {
          final ex = <String>[];
          if (a.length > 2 && a[2] is List) {
            for (final e in a[2] as List) {
              ex.add(e.toString());
            }
          }
          out.add(TdkSense(
              a[0].toString(), a.length > 1 ? a[1].toString() : '', ex));
        }
      }
    }
    return out;
  }

  Future<void> load(List<List<String>> custom) async {
    final core = jsonDecode(await loader('assets/data/core.json'))
        as Map<String, dynamic>;
    _addPairs(core['kitap'], ItemType.kelime, 1);
    _addPairs(core['kitapDeyim'], ItemType.deyim, 1);
    _addPairs(core['kitapAta'], ItemType.ata, 1);
    _addPairs(core['deyim'], ItemType.deyim, 2);
    _addPairs(core['ata'], ItemType.ata, 2);
    final es = core['essesli'];
    if (es is List) {
      for (final r in es) {
        if (r is List && r.length >= 2 && r[1] is List) {
          final ms = (r[1] as List).map((e) => e.toString()).toList();
          _add(ItemType.essesli, 2, r[0].toString(), ms.join(' / '), ms);
        }
      }
    }
    _addPairs(core['deyim_full'], ItemType.deyim, 3);
    _addPairs(core['ata_full'], ItemType.ata, 3);
    _addPairs(core['yab_full'], ItemType.yabanci, 3);

    final tdk = core['tdk'];
    if (tdk is Map<String, dynamic>) _coreTdk = tdk;
    for (final it in items) {
      final raw = _coreTdk[trLower(it.core)];
      if (raw != null) {
        final s = _coreSenses(raw);
        if (s.isNotEmpty) it.tdk = s;
      }
    }

    // Anlamına göre cümleler ve anlatım ilkeleri.
    try {
      final kj = jsonDecode(await loader('assets/data/kavram.json'));
      final list = kj is Map ? kj['concepts'] : null;
      if (list is List) {
        for (final raw in list) {
          if (raw is! Map) continue;
          final c = Concept.fromJson(Map<String, dynamic>.from(raw));
          final type = c.group == 'ilke' ? ItemType.ilke : ItemType.cumle;
          concepts.add(c);
          conceptById[c.id] = c;
          conceptByName[c.name] = c;
          final it = Item(
            id: 'kavram:${c.id}',
            type: type,
            tier: 2,
            text: c.name,
            core: c.name,
            meaning: c.def,
            meanings: [c.def],
            concept: c,
          );
          items.add(it);
          byId[it.id] = it;
          byKey['${type.name}:${norm(c.name)}'] = it;
        }
      }
    } catch (_) {}

    // LGS'de sorulanlar: [tür, metin, anlam] satırları, en öne alınır.
    try {
      final lgs = jsonDecode(await loader('assets/data/lgs.json'));
      if (lgs is List) {
        for (final r in lgs) {
          if (r is List && r.length >= 3) {
            final t = typeFromName(r[0].toString());
            if (t != null) {
              final it = addOrPromote(t, r[1].toString(), r[2].toString());
              it?.lgs = true;
            }
          }
        }
      }
    } catch (_) {}

    for (final c in custom) {
      final t = typeFromName(c[0]);
      if (t != null) {
        final it = addOrPromote(t, c[1], c[2]);
        it?.custom = true;
      }
    }

    await _loadTdkIndex();
    _recount();
    ready = true;
  }

  void _recount() {
    countByType.clear();
    for (final it in items) {
      countByType[it.type] = (countByType[it.type] ?? 0) + 1;
    }
  }

  Future<void> _loadTdkIndex() async {
    try {
      final j = jsonDecode(await loader('assets/tdk/index.json'))
          as Map<String, dynamic>;
      final ws = (j['w'] as String).split('\n');
      final fl = j['f'] as String;
      var n = 0;
      for (var i = 0; i < ws.length; i++) {
        final w = ws[i];
        if (w.isEmpty) continue;
        final f = i < fl.length ? fl.codeUnitAt(i) - 48 : 0;
        final tier = (f & 7) != 0 ? 6 : ((f & 8) != 0 ? 5 : 4);
        final key = 'kelime:${norm(coreOf(w))}';
        final ex = byKey[key];
        if (ex != null) {
          ex.tdkKey = trLower(w);
          continue;
        }
        final id = 'kelime:${norm(w)}';
        if (byId.containsKey(id)) continue;
        final it = Item(
          id: id,
          type: ItemType.kelime,
          tier: tier,
          text: w,
          core: coreOf(w),
          meaning: '',
          meanings: [],
          tdkKey: trLower(w),
          lazy: true,
        );
        items.add(it);
        byId[id] = it;
        byKey[key] = it;
        n++;
      }
      tdkCount = n;
    } catch (_) {
      tdkCount = 0;
    }
  }

  Future<Map<String, dynamic>> _loadLetter(String l) {
    final cached = _letters[l];
    if (cached != null) return Future.value(cached);
    return _loading[l] ??= () async {
      Map<String, dynamic> data;
      try {
        data = jsonDecode(await loader('assets/tdk/tdk_$l.json'))
            as Map<String, dynamic>;
      } catch (_) {
        data = {};
      }
      _letters[l] = data;
      return data;
    }();
  }

  bool _applyTdk(Item it, Map<String, dynamic>? data) {
    final e = data == null ? null : data[it.tdkKey];
    if (e is! List) return false;
    final list = <TdkSense>[];
    for (final m in e) {
      if (m is List && m.length > 2 && m[2] is List) {
        for (final a in m[2] as List) {
          if (a is List && a.isNotEmpty && !a[0].toString().startsWith('bk.')) {
            final ex = a.length > 2 ? a[2].toString() : '';
            list.add(TdkSense(a[0].toString(),
                a.length > 1 ? a[1].toString() : '', ex.isEmpty ? [] : [ex]));
          }
        }
      }
    }
    if (list.isEmpty) return false;
    it.tdk = list;
    if (it.lazy) {
      it.meaning = list.first.meaning;
      it.meanings = list.map((s) => s.meaning).toList();
      it.lazy = false;
    }
    return true;
  }

  /// Verilen maddelerin TDK anlamlarını (gerekli harf dosyalarını okuyarak) yükler.
  Future<void> ensureTdk(Iterable<Item> list) async {
    final need = <String>{};
    final todo = <Item>[];
    for (final it in list) {
      if (it.tdkKey != null && it.tdk == null) {
        need.add(letterOf(it.tdkKey!));
        todo.add(it);
      }
    }
    await Future.wait(need.map(_loadLetter));
    for (final it in todo) {
      _applyTdk(it, _letters[letterOf(it.tdkKey!)]);
      if (it.lazy) {
        it.meaning = '(anlam yüklenemedi)';
        it.meanings = [it.meaning];
        it.lazy = false;
      }
    }
  }

  /// Çeldirici havuzu için birkaç harf dosyasının hazır olmasını sağlar.
  Future<void> warmLetters(List<String> letters) async {
    await Future.wait(letters.map(_loadLetter));
    for (final l in letters) {
      final data = _letters[l];
      if (data == null) continue;
      var n = 0;
      for (final it in items) {
        if (it.lazy && it.tdkKey != null && letterOf(it.tdkKey!) == l) {
          _applyTdk(it, data);
          if (++n >= 400) break;
        }
      }
    }
  }

  /// Yeni madde ekler; zaten varsa öne alır (katman 0). Maddeyi döndürür.
  Item? addOrPromote(ItemType type, String text, String meaning) {
    final added = _add(type, 0, text, meaning);
    if (added != null) {
      final raw = _coreTdk[trLower(added.core)];
      if (raw != null) {
        final s = _coreSenses(raw);
        if (s.isNotEmpty) added.tdk = s;
      } else if (type == ItemType.kelime) {
        added.tdkKey = trLower(added.core);
      }
      countByType[type] = (countByType[type] ?? 0) + 1;
      return added;
    }
    final ex = byKey['${type.name}:${norm(coreOf(text))}'] ??
        byId['${type.name}:${norm(text)}'];
    if (ex != null) {
      ex.tier = 0;
      if (ex.lazy) {
        ex.meaning = meaning;
        ex.meanings = [meaning];
        ex.lazy = false;
      }
    }
    return ex;
  }

  void remove(Item it) {
    items.remove(it);
    byId.remove(it.id);
    byKey.remove('${it.type.name}:${norm(it.core)}');
    _recount();
  }

  /// mod: karma, kitap, lgs veya bir tür adı.
  bool inMode(Item it, String mode) {
    switch (mode) {
      case 'karma':
        return true;
      case 'kitap':
        return it.tier == 1;
      case 'lgs':
        return it.lgs || it.custom;
      default:
        return it.type.name == mode;
    }
  }

  List<Item> pool(String mode) =>
      mode == 'karma' ? items : items.where((i) => inMode(i, mode)).toList();

  int countMode(String mode) {
    if (mode == 'karma') return items.length;
    final t = typeFromName(mode);
    if (t != null) return countByType[t] ?? 0;
    var n = 0;
    for (final it in items) {
      if (inMode(it, mode)) n++;
    }
    return n;
  }
}
