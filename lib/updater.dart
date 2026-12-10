import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Play Store'a çıkana kadar: GitHub sürümlerinden güncelleme.
/// Repo herkese açık; anahtar gerekmez. Girilmiş bir anahtar varsa yine kullanılır.
const String updateRepo = 'FormulaSea/LGS-Kelime-App';

enum UpdateStatus { upToDate, available, needsToken, failed }

class UpdateInfo {
  final String tag;
  final String notes;
  final String pageUrl;
  final String apiAssetUrl;
  final String browserUrl;
  final int size;
  const UpdateInfo({
    required this.tag,
    required this.notes,
    required this.pageUrl,
    required this.apiAssetUrl,
    required this.browserUrl,
    required this.size,
  });
}

class UpdateResult {
  final UpdateStatus status;
  final UpdateInfo? info;
  const UpdateResult(this.status, [this.info]);
}

/// "v0.1.10" > "0.1.9" karşılaştırması.
int compareVersions(String a, String b) {
  List<int> parts(String v) => v
      .replaceFirst(RegExp(r'^[vV]'), '')
      .split('+')
      .first
      .split('.')
      .map((p) => int.tryParse(p.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
      .toList();
  final x = parts(a), y = parts(b);
  for (var i = 0; i < 3; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d;
  }
  return 0;
}

Map<String, String> _headers(String token, String accept) => {
      'Accept': accept,
      'X-GitHub-Api-Version': '2022-11-28',
      'User-Agent': 'soz-kutusu',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

Future<UpdateResult> checkForUpdate(String currentVersion, String token) async {
  try {
    final r = await http
        .get(Uri.parse('https://api.github.com/repos/$updateRepo/releases/latest'),
            headers: _headers(token, 'application/vnd.github+json'))
        .timeout(const Duration(seconds: 15));
    if (r.statusCode == 404 || r.statusCode == 401 || r.statusCode == 403) {
      return const UpdateResult(UpdateStatus.needsToken);
    }
    if (r.statusCode != 200) return const UpdateResult(UpdateStatus.failed);
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    final tag = (j['tag_name'] ?? '').toString();
    if (tag.isEmpty || compareVersions(tag, currentVersion) <= 0) {
      return const UpdateResult(UpdateStatus.upToDate);
    }
    final assets = j['assets'];
    Map<String, dynamic>? apk;
    if (assets is List) {
      for (final a in assets) {
        if (a is Map && a['name'].toString().toLowerCase().endsWith('.apk')) {
          apk = Map<String, dynamic>.from(a);
          break;
        }
      }
    }
    if (apk == null) return const UpdateResult(UpdateStatus.upToDate);
    return UpdateResult(
      UpdateStatus.available,
      UpdateInfo(
        tag: tag,
        notes: (j['body'] ?? '').toString(),
        pageUrl: (j['html_url'] ?? '').toString(),
        apiAssetUrl: (apk['url'] ?? '').toString(),
        browserUrl: (apk['browser_download_url'] ?? '').toString(),
        size: (apk['size'] as num?)?.toInt() ?? 0,
      ),
    );
  } catch (_) {
    return const UpdateResult(UpdateStatus.failed);
  }
}

/// APK'yı uygulamanın geçici klasörüne indirir, dosya yolunu döndürür.
Future<String> downloadUpdate(UpdateInfo info, String token,
    void Function(double progress) onProgress) async {
  final client = http.Client();
  try {
    Uri url;
    var headers = <String, String>{'User-Agent': 'soz-kutusu'};
    if (token.isEmpty) {
      url = Uri.parse(info.browserUrl);
    } else {
      // Özel repo: önce API'den imzalı indirme adresini al; anahtarı o adrese gönderme.
      final first = http.Request('GET', Uri.parse(info.apiAssetUrl))
        ..followRedirects = false
        ..headers.addAll(_headers(token, 'application/octet-stream'));
      final resp = await client.send(first).timeout(const Duration(seconds: 20));
      final loc = resp.headers['location'];
      if (resp.statusCode >= 300 && resp.statusCode < 400 && loc != null) {
        await resp.stream.drain<void>();
        url = Uri.parse(loc);
      } else if (resp.statusCode == 200) {
        return await _save(resp, info, onProgress);
      } else {
        throw HttpException('İndirme reddedildi (${resp.statusCode})');
      }
    }
    final req = http.Request('GET', url)..headers.addAll(headers);
    final resp = await client.send(req).timeout(const Duration(seconds: 30));
    if (resp.statusCode != 200) {
      throw HttpException('İndirme başarısız (${resp.statusCode})');
    }
    return await _save(resp, info, onProgress);
  } finally {
    client.close();
  }
}

Future<String> _save(http.StreamedResponse resp, UpdateInfo info,
    void Function(double) onProgress) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/soz-kutusu-${info.tag}.apk');
  final sink = file.openWrite();
  final total = resp.contentLength ?? info.size;
  var got = 0;
  try {
    await for (final chunk in resp.stream) {
      sink.add(chunk);
      got += chunk.length;
      if (total > 0) onProgress(got / total);
    }
  } finally {
    await sink.close();
  }
  if (got < 1000000) {
    throw const FileSystemException('İndirilen dosya eksik');
  }
  return file.path;
}
