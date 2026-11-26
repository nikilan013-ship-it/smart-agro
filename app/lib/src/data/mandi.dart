import 'package:firebase_database/firebase_database.dart';

/// Daily mandi prices (Agmarknet via data.gov.in), written to
/// `devices/<id>/market` by scripts/market_sync.py on the owner's PC. The app
/// never holds the data.gov.in key; it only reads these rows.
class MandiRow {
  const MandiRow({required this.commodity, required this.market, required this.modal, required this.date, this.district});
  final String commodity, market, date;
  final String? district;
  final double modal; // Rs per quintal (100 kg)
  double get perKg => modal / 100;
}

class MandiSnapshot {
  const MandiSnapshot({required this.at, required this.source, required this.rows});
  final DateTime at;
  final String source;
  final List<MandiRow> rows;
  bool isOld(DateTime now) => now.difference(at).inHours > 72;
}

/// NaN-safe parse; anything malformed is dropped, never guessed.
MandiSnapshot? parseMandi(Object? v) {
  if (v is! Map) return null;
  final at = v['at'];
  if (at is! num || at <= 0) return null;
  final raw = v['rows'];
  final list = raw is List ? raw : (raw is Map ? raw.values.toList() : const []);
  final rows = <MandiRow>[];
  for (final r in list) {
    if (r is! Map) continue;
    final c = r['commodity'], m = r['market'], p = r['modal'], d = r['date'];
    if (c is! String || m is! String || p is! num || d is! String || c.isEmpty || p <= 0 || !p.isFinite) continue;
    rows.add(MandiRow(commodity: c, market: m, modal: p.toDouble(), date: d, district: r['district'] is String ? r['district'] as String : null));
  }
  if (rows.isEmpty) return null;
  return MandiSnapshot(
    at: DateTime.fromMillisecondsSinceEpoch(at.toInt()),
    source: v['source'] is String ? v['source'] as String : 'Agmarknet',
    rows: rows,
  );
}

Stream<MandiSnapshot?> mandiStream(String deviceId) =>
    FirebaseDatabase.instance.ref('devices/$deviceId/market').onValue.map((e) => parseMandi(e.snapshot.value));
