// DEV ONLY (break-ui): demo and worst-case data that enter through the same
// boundary as Firebase data (a SensorRepo). Used by the dev data toggle
// (flutter run --dart-define=FIXTURE=demo) and by the widget tests.
// Never used in release builds (see main.dart).
import 'dart:async';

import '../data/reading.dart';
import '../data/sensor_repo.dart';

enum Fixture { demo, worst, empty, one, week }

/// A repo that serves fixed readings relative to [now].
class FixtureRepo implements SensorRepo {
  FixtureRepo(this.fixture, this.now);
  final Fixture fixture;
  final int now;
  final asked = <int>[];

  late final List<Reading> _rows = switch (fixture) {
    Fixture.demo => _day(
      now,
      temp: (i) => 27 + (i % 60) / 10,
      wet: (_) => false,
    ),
    // Heatwave + humid nights + rain spells over 72 h, and a 6 h gap (power cut).
    Fixture.worst => [
      for (var m = 72 * 60; m > 0; m--)
        if (m < 20 * 60 || m > 26 * 60)
          Reading(
            t: now - 3 * 86400 - m * 60, // board went silent 3 days ago
            tempC: m % 1440 < 600 ? 45.6 : 24.0,
            humidityPct: m % 1440 < 600 ? 38.0 : 100.0,
            soilPct: m % 1440 < 600 ? 0.0 : 100.0,
            raining: m % 1440 > 1000,
          ),
    ],
    Fixture.empty => const [],
    Fixture.one => [
      Reading(
        t: now - 120,
        tempC: 29.4,
        humidityPct: 71,
        soilPct: 48,
        raining: false,
      ),
    ],
    // 7 days at one reading per minute (10 080 rows): the real upper bound.
    Fixture.week => [
      for (var m = 7 * 1440; m > 0; m--)
        Reading(
          t: now - m * 60,
          tempC: 26 + (m % 720) / 100,
          humidityPct: 62 + (m % 300) / 25,
          soilPct: 50,
          raining: m % 1440 < 90,
        ),
    ],
  };

  static List<Reading> _day(
    int now, {
    required double Function(int) temp,
    required bool Function(int) wet,
  }) => [
    for (var i = 0; i < 72 * 60; i += 5)
      Reading(
        t: now - 72 * 3600 + i * 60,
        tempC: temp(i),
        humidityPct: 60 + (i % 240) / 12, // natural drift, not a stuck sensor
        soilPct: 52,
        raining: wet(i),
      ),
  ];

  Reading? get latestReading => switch (fixture) {
    Fixture.demo => Reading(
      t: now - 40,
      tempC: 31.2,
      humidityPct: 68,
      soilPct: 52,
      raining: false,
      pumpOn: false,
    ),
    // Board silent 3 days; last packet said pump ON (stuck state).
    Fixture.worst => Reading(
      t: now - 3 * 86400,
      tempC: 45.6,
      humidityPct: 100,
      soilPct: 0,
      raining: true,
      pumpOn: true,
    ),
    Fixture.empty => null,
    Fixture.one => _rows.single,
    Fixture.week => _rows.last,
  };

  String? get pumpResultValue => switch (fixture) {
    Fixture.demo => 'done',
    Fixture.worst => 'refused:cooldown',
    Fixture.one => 'started',
    _ => null,
  };

  @override
  Stream<Reading?> latest() => Stream.value(latestReading);

  @override
  Future<List<Reading>> history(int fromSec) async {
    asked.add(fromSec);
    return [
      for (final r in _rows)
        if (r.t! >= fromSec) r,
    ];
  }

  @override
  Stream<String?> pumpResult() => Stream.value(pumpResultValue);
}
