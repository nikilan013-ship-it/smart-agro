import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:uuid/uuid.dart';

import '../ai/jarvis_tools.dart';
import 'reading.dart';
import 'weather.dart';
import 'risk.dart';
import 'sensor_repo.dart';

/// Live plant data shared by Jarvis and the disease finder.
/// History is fetched only when asked and cached for 5 minutes, so voice
/// questions don't re-download 7 days of readings every time (Spark budget).
class PlantHub {
  PlantHub({required this.repo, required this.risk, required this.rulesJson, int Function()? clock})
    : _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch ~/ 1000) {
    _subs.add(
      repo.latest().listen((r) {
        latest = r;
        _latestCtrl.add(r);
      }, onError: (_) {}),
    );
    _subs.add(
      repo.pumpResult().listen((p) {
        pumpResult = p;
        _pumpCtrl.add(p);
      }, onError: (_) {}),
    );
  }

  final SensorRepo repo;
  final RiskService risk;
  final String rulesJson;
  final int Function() _clock;
  late final Map<String, dynamic> rulesDoc = jsonDecode(rulesJson) as Map<String, dynamic>;

  Reading? latest;
  String? pumpResult;
  List<Reading>? _history;
  int _historyAt = 0;
  final _subs = <StreamSubscription<Object?>>[];
  final _pumpCtrl = StreamController<String?>.broadcast();
  final _latestCtrl = StreamController<Reading?>.broadcast();

  /// Every new live reading (the call watcher listens).
  Stream<Reading?> get latestStream => _latestCtrl.stream;

  /// Fires whenever the board writes a new pump result.
  Stream<String?> get pumpResults => _pumpCtrl.stream;

  int get now => _clock();

  Future<List<Reading>> history() async {
    final n = now;
    if (_history == null || n - _historyAt > 300) {
      try {
        _history = await repo.history(n - 168 * 3600);
        _historyAt = n;
      } catch (_) {
        _history ??= const [];
      }
    }
    return _history!;
  }

  Future<JarvisData> snapshot() async {
    final h = await history();
    final w = WeatherService.instance;
    final f = await w.refresh(); // cached for an hour: fast

    final n = now;
    return JarvisData(
      now: n,
      latest: latest,
      history: h,
      // Rules look at the last 72 h only (same as the dashboard).
      alerts: h.isEmpty && latest == null
          ? const []
          : risk.assess([
              for (final r in h)
                if (r.t == null || r.t! >= n - 72 * 3600) r,
            ], n),
      rulesDoc: rulesDoc,
      pumpResult: pumpResult,
      forecast: f?.toTool(w.district.nameEn),
    );
  }

  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _pumpCtrl.close();
    _latestCtrl.close();
  }
}

/// Sends a pump REQUEST. The firmware decides (20 s max, 10 min gap) and
/// writes pump_result; the database rules allow 1 command per 30 s.
abstract class PumpController {
  /// Returns the command id, or throws (no permission / offline).
  Future<String> request(int seconds, {String source = 'jarvis'});
}

class FirebasePumpController implements PumpController {
  FirebasePumpController(this.deviceId);
  final String deviceId;

  @override
  Future<String> request(int seconds, {String source = 'jarvis'}) async {
    final s = seconds.clamp(1, 20); // defence in depth; firmware clamps too
    final id = const Uuid().v4(); // 36 chars (rules: max 40)
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('not signed in');
    await FirebaseDatabase.instance.ref('devices/$deviceId/pump_cmd').set({
      'id': id,
      'seconds': s,
      'requested_at': ServerValue.timestamp,
      'source': source,
      'by': uid,
    });
    return id;
  }
}
