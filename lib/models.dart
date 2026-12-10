enum ItemType { kelime, deyim, ata, essesli, yabanci, cumle, ilke }

const Map<ItemType, String> typeLabel = {
  ItemType.kelime: 'Sözcük',
  ItemType.deyim: 'Deyim',
  ItemType.ata: 'Atasözü',
  ItemType.essesli: 'Eş sesli',
  ItemType.yabanci: 'Yabancı kelime',
  ItemType.cumle: 'Cümlede anlam',
  ItemType.ilke: 'Anlatım ilkesi',
};

/// Katmanlar: 0 eklenen / LGS'de sorulan, 1 ders kitabı, 2 sık kullanılanlar,
/// 3 tam liste, 4 TDK sade sözcük, 5 TDK birleşik, 6 TDK özel ad/eskimiş/terim.
const Map<int, String> tierLabel = {
  0: 'eklenen',
  1: 'ders kitabı',
  4: 'TDK sözlük',
  5: 'TDK birleşik',
  6: 'TDK özel/terim',
};

class ConceptExample {
  final String text;
  final bool fromNotebook;
  final bool hard;
  const ConceptExample(this.text, this.fromNotebook, this.hard);
}

/// Anlamına göre cümle türü ya da anlatım ilkesi (assets/data/kavram.json).
class Concept {
  final String id;
  final String group; // cumle, ilke
  final String name;
  final String def;
  final bool defFromNotebook;
  final String tip;
  final List<String> contrast; // en çok karıştırılanlar, çeldirici olarak önce bunlar
  final List<String> avoid; // çeldirici yapılmayacaklar (iki türe de uyabilecek cümleler yüzünden)
  final List<String> cues;
  final List<ConceptExample> examples;
  const Concept({
    required this.id,
    required this.group,
    required this.name,
    required this.def,
    required this.defFromNotebook,
    required this.tip,
    required this.contrast,
    required this.avoid,
    required this.cues,
    required this.examples,
  });

  factory Concept.fromJson(Map<String, dynamic> j) {
    List<String> strs(dynamic v) =>
        v is List ? v.map((e) => e.toString()).toList() : <String>[];
    final ex = <ConceptExample>[];
    final raw = j['examples'];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) {
          ex.add(ConceptExample(e['t'].toString(), e['src'] == 'defter',
              e['hard'] == true));
        }
      }
    }
    return Concept(
      id: j['id'].toString(),
      group: j['group'].toString(),
      name: j['name'].toString(),
      def: j['def'].toString(),
      defFromNotebook: j['defSrc'] != 'ek',
      tip: (j['tip'] ?? '').toString(),
      contrast: strs(j['contrast']),
      avoid: strs(j['avoid']),
      cues: strs(j['cues']),
      examples: ex,
    );
  }
}

class TdkSense {
  final String meaning;
  final String tags;
  final List<String> examples;
  const TdkSense(this.meaning, this.tags, this.examples);
}

class Item {
  final String id;
  final ItemType type;
  int tier;
  final String text;
  final String core;
  String meaning;
  List<String> meanings;
  List<TdkSense>? tdk;
  String? tdkKey;
  bool lazy;
  bool custom;
  bool lgs;
  Concept? concept;

  Item({
    required this.id,
    required this.type,
    required this.tier,
    required this.text,
    required this.core,
    required this.meaning,
    required this.meanings,
    this.tdk,
    this.tdkKey,
    this.lazy = false,
    this.custom = false,
    this.lgs = false,
    this.concept,
  });

  /// Soru ve listelerde gösterilecek tek anlam.
  String get shownMeaning =>
      type == ItemType.essesli && meanings.isNotEmpty ? meanings.first : meaning;
}

/// Bir maddenin tekrar durumu. Web sürümüyle aynı alan adları (b, d, w, r)
/// kullanılır ki yedekler iki yönde de taşınabilsin.
class ItemState {
  int b; // kutu 0-5
  int d; // sonraki tekrar günü
  int w; // toplam yanlış
  int r; // toplam doğru
  ItemState({this.b = 0, this.d = 0, this.w = 0, this.r = 0});

  factory ItemState.fromJson(Map<String, dynamic> j) => ItemState(
        b: (j['b'] as num?)?.toInt() ?? 0,
        d: (j['d'] as num?)?.toInt() ?? 0,
        w: (j['w'] as num?)?.toInt() ?? 0,
        r: (j['r'] as num?)?.toInt() ?? 0,
      );
  Map<String, dynamic> toJson() => {'b': b, 'd': d, 'w': w, 'r': r};
}

class DayRec {
  int s; // ders sayısı
  int c; // doğru
  int w; // yanlış
  int x; // xp
  DayRec({this.s = 0, this.c = 0, this.w = 0, this.x = 0});

  factory DayRec.fromJson(Map<String, dynamic> j) => DayRec(
        s: (j['s'] as num?)?.toInt() ?? 0,
        c: (j['c'] as num?)?.toInt() ?? 0,
        w: (j['w'] as num?)?.toInt() ?? 0,
        x: (j['x'] as num?)?.toInt() ?? 0,
      );
  Map<String, dynamic> toJson() => {'s': s, 'c': c, 'w': w, 'x': x};
}

class Progress {
  Map<String, ItemState> items;
  Map<String, DayRec> days;
  int xp;
  int streak;
  int best;
  int? lastDay;
  List<List<String>> custom; // [tür, metin, anlam]

  Progress({
    Map<String, ItemState>? items,
    Map<String, DayRec>? days,
    this.xp = 0,
    this.streak = 0,
    this.best = 0,
    this.lastDay,
    List<List<String>>? custom,
  })  : items = items ?? {},
        days = days ?? {},
        custom = custom ?? [];

  factory Progress.fromJson(Map<String, dynamic> j) {
    final items = <String, ItemState>{};
    final rawItems = j['items'];
    if (rawItems is Map) {
      rawItems.forEach((k, v) {
        if (v is Map) {
          items[k.toString()] = ItemState.fromJson(Map<String, dynamic>.from(v));
        }
      });
    }
    final days = <String, DayRec>{};
    final rawDays = j['days'];
    if (rawDays is Map) {
      rawDays.forEach((k, v) {
        if (v is Map) {
          days[k.toString()] = DayRec.fromJson(Map<String, dynamic>.from(v));
        }
      });
    }
    final custom = <List<String>>[];
    final rawCustom = j['custom'];
    if (rawCustom is List) {
      for (final c in rawCustom) {
        if (c is List && c.length >= 3) {
          custom.add([c[0].toString(), c[1].toString(), c[2].toString()]);
        }
      }
    }
    return Progress(
      items: items,
      days: days,
      xp: (j['xp'] as num?)?.toInt() ?? 0,
      streak: (j['streak'] as num?)?.toInt() ?? 0,
      best: (j['best'] as num?)?.toInt() ?? 0,
      lastDay: (j['lastDay'] as num?)?.toInt(),
      custom: custom,
    );
  }

  Map<String, dynamic> toJson() => {
        'items': items.map((k, v) => MapEntry(k, v.toJson())),
        'days': days.map((k, v) => MapEntry(k, v.toJson())),
        'xp': xp,
        'streak': streak,
        'best': best,
        'lastDay': lastDay,
        'custom': custom,
      };
}

ItemType? typeFromName(String s) {
  for (final t in ItemType.values) {
    if (t.name == s) return t;
  }
  return null;
}
