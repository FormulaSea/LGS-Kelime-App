/// Türkçe metin yardımcıları. Dart'ın toLowerCase'i I/İ harflerini Türkçe
/// kurala göre çevirmez; önce onları elle dönüştürüyoruz.
String trLower(String s) =>
    s.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();

final RegExp _nonLetter = RegExp(r'[^a-zçğıöşüâîû ]');
final RegExp _parens = RegExp(r'\([^)]*\)');
final RegExp _slashAlt = RegExp(r'\s*/\s*[^\s,;:]+');
final RegExp _spaces = RegExp(r'\s+');
final RegExp _spaceBeforePunct = RegExp(r'\s+([,.;:?!])');

/// Karşılaştırma anahtarı: küçük harf, yalnızca harf ve boşluk.
String norm(String s) => trLower(s).replaceAll(_nonLetter, '').trim();

/// "Bel bağlamak (birine)" -> "Bel bağlamak"; "değnek / sopa" -> "değnek".
String coreOf(String s) => s
    .replaceAll(_parens, ' ')
    .replaceAll(_slashAlt, '')
    .replaceAll(_spaces, ' ')
    .replaceAllMapped(_spaceBeforePunct, (m) => m[1]!)
    .trim();

/// 1234 -> "1.234"
String trNum(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return (n < 0 ? '-' : '') + b.toString();
}

const List<String> _days = [
  'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'
];
const List<String> _months = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
];
const List<String> dayShort = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

/// "Çarşamba, 9 Aralık"
String trDate(DateTime d) =>
    '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

/// Yerel takvim gününün sıra numarası (1970'ten beri gün).
int dayNum(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

String numToYmd(int n) => DateTime.fromMillisecondsSinceEpoch(n * 86400000,
        isUtc: true)
    .toIso8601String()
    .substring(0, 10);
