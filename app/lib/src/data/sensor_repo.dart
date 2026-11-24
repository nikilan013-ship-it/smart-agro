import 'package:firebase_database/firebase_database.dart';

import 'reading.dart';

/// What the screens need from the device. Tests use a fake.
abstract class SensorRepo {
  /// Newest reading, live (null = nothing yet).
  Stream<Reading?> latest();

  /// Readings with t >= fromSec, oldest first. Reads ONLY that time range
  /// (never the whole history — Spark plan download budget).
  Future<List<Reading>> history(int fromSec);

  /// Last pump result text from the board, e.g. "done" (null = none).
  Stream<String?> pumpResult();
}

class FirebaseSensorRepo implements SensorRepo {
  FirebaseSensorRepo(this.deviceId, {FirebaseDatabase? db})
    : _root = (db ?? FirebaseDatabase.instance).ref('devices/$deviceId');

  final String deviceId;
  final DatabaseReference _root;

  @override
  Stream<Reading?> latest() => _root.child('latest').onValue.map((e) {
    final v = e.snapshot.value;
    return v is Map ? Reading.fromMap(v) : null;
  });

  @override
  Future<List<Reading>> history(int fromSec) async {
    final snap = await _root
        .child('readings')
        .orderByChild('t')
        .startAt(fromSec)
        .get();
    final out = <Reading>[];
    for (final child in snap.children) {
      final v = child.value;
      if (v is Map) {
        final r = Reading.fromMap(v);
        if (r.t != null) out.add(r);
      }
    }
    out.sort((a, b) => a.t!.compareTo(b.t!));
    return out;
  }

  @override
  Stream<String?> pumpResult() => _root
      .child('pump_result/result')
      .onValue
      .map(
        (e) => e.snapshot.value is String ? e.snapshot.value as String : null,
      );
}
