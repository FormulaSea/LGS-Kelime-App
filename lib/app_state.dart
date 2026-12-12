import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'repository.dart';
import 'session.dart';
import 'sfx.dart';
import 'text.dart';
import 'updater.dart';

const String _progressKey = 'lgs_kelime_v1';
const String _settingsKey = 'lgs_kelime_settings';

/// LGS 2027 için varsayılan tarih. Resmî takvim açıklanınca Veli
/// sekmesinden değiştirilebilir.
final DateTime defaultExamDate = DateTime(2027, 6, 13);

class AppState extends ChangeNotifier {
  final Repository repo = Repository((p) => rootBundle.loadString(p));
  Progress progress = Progress();
  int lessonSize = 12;
  String name = '';
  DateTime examDate = defaultExamDate;
  bool loaded = false;

  // Görünüm ve ses
  String themeMode = 'system'; // system, light, dark
  String accent = 'crimson';
  bool sound = true;
  int tab = 0;

  // Güncelleme
  String version = '';
  String updateToken = '';
  UpdateInfo? update;
  UpdateStatus? updateStatus;
  bool checkingUpdate = false;
  double? downloadProgress;
  String? updateMessage;
  String? loadError;
  SharedPreferences? _prefs;

  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final raw = _prefs!.getString(_progressKey);
      if (raw != null) {
        try {
          progress = Progress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        } catch (_) {
          progress = Progress();
        }
      }
      final rs = _prefs!.getString(_settingsKey);
      if (rs != null) {
        try {
          final j = jsonDecode(rs) as Map<String, dynamic>;
          lessonSize = (j['size'] as num?)?.toInt() ?? 12;
          name = (j['name'] as String?) ?? '';
          final ed = j['exam'] as String?;
          if (ed != null) examDate = DateTime.tryParse(ed) ?? defaultExamDate;
          themeMode = (j['theme'] as String?) ?? 'system';
          accent = (j['accent'] as String?) ?? 'crimson';
          sound = (j['sound'] as bool?) ?? true;
          updateToken = (j['token'] as String?) ?? '';
        } catch (_) {}
      }
      Sfx.enabled = sound;
      // Tema ayarı hemen uygulansın; içerik yüklenirken de doğru renkler görünür.
      notifyListeners();
      try {
        version = (await PackageInfo.fromPlatform()).version;
      } catch (_) {}
      await repo.load(progress.custom);
      loaded = true;
      checkUpdate(silent: true);
    } catch (e) {
      loadError = e.toString();
    }
    notifyListeners();
  }

  Future<void> save() async {
    await _prefs?.setString(_progressKey, jsonEncode(progress.toJson()));
  }

  Future<void> saveSettings() async {
    await _prefs?.setString(
        _settingsKey,
        jsonEncode({
          'size': lessonSize,
          'name': name,
          'exam': examDate.toIso8601String().substring(0, 10),
          'theme': themeMode,
          'accent': accent,
          'sound': sound,
          'token': updateToken,
        }));
    Sfx.enabled = sound;
    notifyListeners();
  }

  void setTab(int i) {
    tab = i;
    notifyListeners();
  }

  /// GitHub'daki son sürüme bakar. [silent] açılıştaki sessiz denetimdir.
  Future<void> checkUpdate({bool silent = false}) async {
    if (checkingUpdate || version.isEmpty) return;
    checkingUpdate = true;
    if (!silent) {
      updateMessage = null;
      notifyListeners();
    }
    final r = await checkForUpdate(version, updateToken);
    checkingUpdate = false;
    updateStatus = r.status;
    update = r.info;
    if (!silent || r.status == UpdateStatus.available) notifyListeners();
  }

  /// Yeni sürümü indirir ve Android'in kurulum ekranını açar.
  Future<void> installUpdate() async {
    final info = update;
    if (info == null || downloadProgress != null) return;
    downloadProgress = 0;
    updateMessage = null;
    notifyListeners();
    try {
      var last = 0.0;
      final path = await downloadUpdate(info, updateToken, (p) {
        if (p - last >= 0.02 || p >= 1) {
          last = p;
          downloadProgress = p;
          notifyListeners();
        }
      });
      downloadProgress = null;
      final res = await OpenFilex.open(path,
          type: 'application/vnd.android.package-archive');
      updateMessage = res.type == ResultType.done
          ? 'Kurulum ekranı açıldı.'
          : 'Kurulum açılamadı: ${res.message}';
    } catch (e) {
      downloadProgress = null;
      updateMessage = 'İndirilemedi. Bağlantıyı ve anahtarı kontrol et.';
    }
    notifyListeners();
  }

  int get today => dayNum(DateTime.now());
  DayRec? get todayRec => progress.days[numToYmd(today)];

  int get dueCount {
    final t = today;
    var n = 0;
    progress.items.forEach((id, s) {
      if (s.d <= t && repo.byId.containsKey(id)) n++;
    });
    return n;
  }

  int learnedIn(String mode) {
    var n = 0;
    progress.items.forEach((id, s) {
      if (s.b >= 3) {
        final it = repo.byId[id];
        if (it != null && repo.inMode(it, mode)) n++;
      }
    });
    return n;
  }

  int get learned => learnedIn('karma');

  int dueIn(String mode) {
    final t = today;
    var n = 0;
    progress.items.forEach((id, s) {
      if (s.d <= t) {
        final it = repo.byId[id];
        if (it != null && repo.inMode(it, mode)) n++;
      }
    });
    return n;
  }

  /// "Sonra" denince güncelleme ekranı bu oturumda bir daha açılmaz.
  bool updateSnoozed = false;
  void snoozeUpdate() {
    updateSnoozed = true;
    notifyListeners();
  }

  int get mastered {
    var n = 0;
    progress.items.forEach((_, s) {
      if (s.b >= 5) n++;
    });
    return n;
  }

  /// Son [days] günün doğruluk oranı (0-100) ve ders sayısı.
  ({int accuracy, int lessons}) recent(int days) {
    var c = 0, w = 0, s = 0;
    for (var k = 0; k < days; k++) {
      final d = progress.days[numToYmd(today - k)];
      if (d != null) {
        c += d.c;
        w += d.w;
        s += d.s;
      }
    }
    return (accuracy: c + w == 0 ? 0 : (100 * c / (c + w)).round(), lessons: s);
  }

  int get weeksToExam {
    final left = dayNum(examDate) - today;
    return left <= 0 ? 0 : (left / 7).ceil();
  }

  Future<Session> startSession(String mode) =>
      SessionBuilder(repo, progress).build(mode, lessonSize);

  Future<SessionSummary> finish(Session s) async {
    final sum = applySession(s, progress, repo);
    await save();
    notifyListeners();
    return sum;
  }

  /// Kelime ekle. Yeni eklendiyse true, zaten varsa (öne alındıysa) false.
  Future<bool> addWord(ItemType type, String text, String meaning) async {
    final before = repo.items.length;
    final it = repo.addOrPromote(type, text, meaning);
    if (it == null) return false;
    it.custom = true;
    final isNew = repo.items.length > before;
    final exists = progress.custom
        .any((c) => c[0] == type.name && norm(c[1]) == norm(it.text));
    if (!exists) {
      progress.custom.add([type.name, it.text, isNew ? meaning : it.meaning]);
    }
    await repo.ensureTdk([it]);
    await save();
    notifyListeners();
    return isNew;
  }

  Future<void> removeWord(Item it) async {
    progress.custom.removeWhere(
        (c) => c[0] == it.type.name && norm(c[1]) == norm(it.text));
    progress.items.remove(it.id);
    repo.remove(it);
    await save();
    notifyListeners();
  }

  String backupText() => jsonEncode(progress.toJson());

  Future<bool> restore(String text) async {
    try {
      final j = jsonDecode(text);
      if (j is! Map || j['items'] is! Map) return false;
      progress = Progress.fromJson(Map<String, dynamic>.from(j));
      for (final c in progress.custom) {
        final t = typeFromName(c[0]);
        if (t != null) repo.addOrPromote(t, c[1], c[2])?.custom = true;
      }
      await save();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> reset() async {
    progress = Progress();
    await save();
    notifyListeners();
  }

  List<Item> weakest([int n = 10]) {
    final list = <Item>[];
    progress.items.forEach((id, s) {
      final it = repo.byId[id];
      if (s.w > 0 && it != null) list.add(it);
    });
    list.sort((a, b) {
      final sa = progress.items[a.id]!, sb = progress.items[b.id]!;
      final c = sb.w.compareTo(sa.w);
      return c != 0 ? c : sa.b.compareTo(sb.b);
    });
    return list.take(n).toList();
  }

  String reportText() {
    final r = recent(7);
    final total = repo.items.length;
    return 'Söz Kutusu raporu (${numToYmd(today)})\n'
        'Öğrenilen: $learned/$total (kalıcı: $mastered)\n'
        'Son 7 gün: ${r.lessons} ders, %${r.accuracy} doğruluk\n'
        'Seri: ${progress.streak} gün (en uzun ${progress.best})\n'
        'Toplam XP: ${progress.xp}\n'
        'En çok karıştırdıkları: ${weakest().map((i) => i.text).join(', ').isEmpty ? '-' : weakest().map((i) => i.text).join(', ')}';
  }
}
