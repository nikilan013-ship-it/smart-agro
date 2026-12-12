// Leaf photo -> blur check -> Gemini vision + disease list + live sensors.
// Output is a "possible" issue with confidence, never a diagnosis. The cure
// text comes from the checked rules file, not from the model.
import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'jarvis_tools.dart';
import 'llm.dart';

/// Sharpness = variance of the Laplacian on a 256 px grey copy.
/// Blurry photos score low. Returns null if the bytes are not an image.
/// Longest side at most [maxSide] px, JPEG quality 80. Returns the input if it
/// cannot be decoded or is already small.
Uint8List shrinkJpeg(Uint8List bytes, {int maxSide = 1024}) {
  try {
    final im = img.decodeImage(bytes);
    if (im == null) return bytes;
    if (im.width <= maxSide && im.height <= maxSide && bytes.length < 400 * 1024) return bytes;
    final r = im.width >= im.height
        ? img.copyResize(im, width: maxSide)
        : img.copyResize(im, height: maxSide);
    return Uint8List.fromList(img.encodeJpg(r, quality: 80));
  } catch (_) {
    return bytes;
  }
}

/// One short line for the screen; never shows keys.
String shortError(Object e) {
  var t = '$e'.replaceAll(RegExp(r'AIza[0-9A-Za-z_-]+'), '<key>').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (t.length > 140) t = '${t.substring(0, 140)}…';
  return t;
}

double? sharpness(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  final im = img.copyResize(decoded, width: 256);
  final w = im.width, h = im.height;
  final g = List<double>.filled(w * h, 0);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final p = im.getPixel(x, y);
      g[y * w + x] = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
    }
  }
  var sum = 0.0, sum2 = 0.0, n = 0;
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x;
      final l = g[i - 1] + g[i + 1] + g[i - w] + g[i + w] - 4 * g[i];
      sum += l;
      sum2 += l * l;
      n++;
    }
  }
  if (n == 0) return 0;
  final mean = sum / n;
  return sum2 / n - mean * mean;
}

/// Below this the photo is asked to be retaken (tuned on test images).
const blurLimit = 60.0;

class DiseaseResult {
  const DiseaseResult({
    required this.status,
    this.id,
    this.nameTa = '',
    this.nameEn = '',
    this.confidence = 0,
    this.signs = '',
    this.adviceTa = '',
    this.cureEn = const [],
    this.sensorLevel,
    this.retakeReason = '',
    this.error = '',
  });

  /// Short reason when the AI call failed (shown small, helps fix problems).
  final String error;

  /// possible | healthy | unknown | not_tulsi | retake | offline
  final String status;
  final String? id;
  final String nameTa, nameEn;
  final double confidence; // 0..1, after sensor fusion
  final String signs; // what the model saw, in the app language
  final String adviceTa; // from rules
  final List<String> cureEn; // from rules
  final String? sensorLevel; // engine risk level for the same issue, if any
  final String retakeReason;

  int get percent => (confidence * 100).round();
}

class DiseaseFinder {
  DiseaseFinder({required this.backend, required this.rulesDoc});
  final LlmBackend? backend;
  final Map<String, dynamic> rulesDoc;

  List<Map<String, dynamic>> get _rules => (rulesDoc['rules'] as List).cast<Map<String, dynamic>>();

  /// [tamil] false (app in English): the model describes the photo in English.
  static Map<String, Object?> schema({bool tamil = true}) => {
    'type': 'object',
    'properties': {
      'is_tulsi_leaf': {'type': 'boolean'},
      'image_ok': {'type': 'boolean', 'description': 'false if too dark, blurry or the leaf is too small'},
      'retake_reason_ta': {'type': 'string'},
      'issue_id': {'type': 'string', 'description': 'one id from the list, or healthy, or unknown'},
      'confidence': {'type': 'number', 'description': '0 to 1'},
      _signsKey(tamil): {
        'type': 'string',
        'description': 'one short ${tamil ? 'Tamil' : 'English'} sentence: what you see',
      },
    },
    'required': ['is_tulsi_leaf', 'image_ok', 'issue_id', 'confidence', _signsKey(tamil)],
  };

  static String _signsKey(bool tamil) => tamil ? 'visible_signs_ta' : 'visible_signs_en';

  String prompt(JarvisData data, {bool tamil = true}) {
    final tools = JarvisTools(data);
    final list = [
      for (final r in _rules) {'id': r['id'], 'name': r['name_en'], 'looks_like': r['effect']},
    ];
    return '''
You check photos of tulsi (holy basil) leaves for a school plant project.
Look only at what is visible. Choose issue_id from this list, or "healthy", or "unknown" if unsure:
${jsonEncode(list)}
Current sensor readings and sensor-based risks (context only, the photo decides):
${jsonEncode({'sensors': tools.sensorData(), 'risks': tools.diseaseRisks()})}
Rules: if it is not a tulsi/basil leaf, is_tulsi_leaf=false. If the photo is too dark, blurry or far, image_ok=false and give retake_reason_ta in simple Tamil.
confidence is how sure you are from the photo (0 to 1); be modest, below 0.8 unless the signs are very clear.
${_signsKey(tamil)}: one short ${tamil ? 'spoken-Tamil' : 'simple English'} sentence, no symbols. Never say it is confirmed.''';
  }

  Future<DiseaseResult> analyze(Uint8List jpeg, JarvisData data, {bool tamil = true}) async {
    final sharp = sharpness(jpeg);
    if (sharp == null || sharp < blurLimit) {
      return const DiseaseResult(status: 'retake', retakeReason: 'blur');
    }
    final b = backend;
    if (b == null) return const DiseaseResult(status: 'offline');
    // Smaller photo = faster upload on mobile data; one automatic retry.
    final small = shrinkJpeg(jpeg);
    String? raw;
    var err = '';
    for (var attempt = 0; attempt < 2 && raw == null; attempt++) {
      try {
        raw = await b.visionJson(prompt(data, tamil: tamil), small, schema(tamil: tamil));
      } catch (e) {
        err = shortError(e);
      }
    }
    if (raw == null) {
      // Tell the owner the real reason: the free daily Gemini limit vs no internet.
      final t = err.toLowerCase();
      final quota = t.contains('quota') || t.contains('429') || t.contains('resource_exhausted');
      if (t.contains('app check') || t.contains('appcheck')) return DiseaseResult(status: 'locked', error: err);
      return DiseaseResult(status: quota ? 'quota' : 'offline', error: err);
    }
    return parse(raw, data);
  }

  /// Validates the model JSON and fuses it with the sensor risk engine.
  DiseaseResult parse(String raw, JarvisData data) {
    Map<String, dynamic> j;
    try {
      final start = raw.indexOf('{'), end = raw.lastIndexOf('}');
      j = jsonDecode(raw.substring(start, end + 1)) as Map<String, dynamic>;
    } catch (_) {
      return const DiseaseResult(status: 'unknown');
    }
    if (j['image_ok'] == false) {
      return DiseaseResult(status: 'retake', retakeReason: '${j['retake_reason_ta'] ?? ''}');
    }
    if (j['is_tulsi_leaf'] == false) return const DiseaseResult(status: 'not_tulsi');
    final signs = '${j['visible_signs_ta'] ?? j['visible_signs_en'] ?? ''}';
    final c = (j['confidence'] is num ? (j['confidence'] as num).toDouble() : 0.0).clamp(0.0, 1.0);
    final id = '${j['issue_id'] ?? 'unknown'}';
    if (id == 'healthy') return DiseaseResult(status: 'healthy', confidence: c, signs: signs);
    final rule = _rules.where((r) => r['id'] == id).firstOrNull;
    if (rule == null) return DiseaseResult(status: 'unknown', signs: signs);
    final level = data.alerts.where((a) => a.id == id).map((a) => a.level).firstOrNull;
    // Fusion: sensors showing the same risk raise confidence a little.
    final fused = (c + (level == null ? 0 : (level == 'high' ? 0.15 : 0.1))).clamp(0.0, 0.95);
    final cure = rule['organic_cure'];
    return DiseaseResult(
      status: 'possible',
      id: id,
      nameTa: '${rule['name_ta']}',
      nameEn: '${rule['name_en']}',
      confidence: fused,
      signs: signs,
      adviceTa: '${rule['advice_ta']}',
      cureEn: cure is List ? [for (final x in cure) '$x'] : ['$cure'],
      sensorLevel: level,
    );
  }
}
