enum ItemType { kelime, deyim, ata, essesli, yabanci }

const Map<ItemType, String> typeLabel = {
  ItemType.kelime: 'Sözcük',
  ItemType.deyim: 'Deyim',
  ItemType.ata: 'Atasözü',
  ItemType.essesli: 'Eş sesli',
  ItemType.yabanci: 'Yabancı kelime',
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
