import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

/// In-app update (OTA) for the side-loaded APK, free, no Play Store:
/// the website hosts app/version.json + the newest APK
/// (written by scripts/publish_apk.py). The app compares build numbers and,
/// if newer, offers a download; Android then asks the user to install.
class AppUpdate {
  const AppUpdate({required this.build, required this.name, required this.url, this.notesTa = '', this.notesEn = ''});
  final int build;
  final String name, url, notesTa, notesEn;

  static const versionUrl = 'https://smart-agro-10ae4.web.app/app/version.json';

  /// Only https links on our own site are accepted (never a link from elsewhere).
  static AppUpdate? parse(Object? j) {
    if (j is! Map) return null;
    final b = j['build'], n = j['name'], u = j['url'];
    if (b is! int || b <= 0 || n is! String || u is! String) return null;
    final uri = Uri.tryParse(u);
    if (uri == null || uri.scheme != 'https' || uri.host != 'smart-agro-10ae4.web.app' || !uri.path.endsWith('.apk')) return null;
    return AppUpdate(
      build: b,
      name: n,
      url: u,
      notesTa: j['notes_ta'] is String ? j['notes_ta'] as String : '',
      notesEn: j['notes_en'] is String ? j['notes_en'] as String : '',
    );
  }

  /// Newer version on the site, or null (offline, same version, web, errors).
  static Future<AppUpdate?> check({http.Client? client, int? currentBuild}) async {
    if (kIsWeb) return null;
    try {
      final mine = currentBuild ?? int.tryParse((await PackageInfo.fromPlatform()).buildNumber) ?? 0;
      final c = client ?? http.Client();
      final r = await c.get(Uri.parse('$versionUrl?t=${DateTime.now().millisecondsSinceEpoch}')).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return null;
      final u = parse(jsonDecode(r.body));
      return u != null && u.build > mine ? u : null;
    } catch (_) {
      return null;
    }
  }
}
