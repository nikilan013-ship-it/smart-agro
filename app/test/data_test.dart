import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_agro/src/data/reading.dart';
import 'package:smart_agro/src/data/risk.dart';
import 'package:smart_agro/src/data/stats.dart';

const t0 = 1767268800; // fixed "now" for exact tests

Reading r(int t, {double? temp, double? soil, bool? rain}) =>
    Reading(t: t, tempC: temp, soilPct: soil, raining: rain);

void main() {
  group('Reading.fromMap (NaN-safe)', () {
    test('good values', () {
      final x = Reading.fromMap({
        't': t0,
        'temp_c': 30.5,
        'humidity_pct': 70,
        'soil_pct': 45,
        'leaf_wet': 1,
        'pump_on': false,
      });
      expect(
        [x.t, x.tempC, x.humidityPct, x.soilPct, x.raining, x.pumpOn],
        [t0, 30.5, 70.0, 45.0, true, false],
      );
    });
    test('bad / missing / out of range -> null, never a wrong number', () {
      final x = Reading.fromMap({
        't': 5,
        'temp_c': double.nan,
        'humidity_pct': 140,
        'soil_pct': '50',
        'leaf_wet': 7,
        'pump_on': 1,
      });
      expect([
        x.t,
        x.tempC,
        x.humidityPct,
        x.soilPct,
        x.raining,
        x.pumpOn,
      ], everyElement(isNull));
    });
    test('rain 0 = not raining; engine row keeps firmware keys', () {
      final x = Reading.fromMap({'t': t0, 'leaf_wet': 0, 'soil_pct': 40});
      expect(x.raining, isFalse);
      expect(x.toEngineRow(), {'t': t0, 'soil_pct': 40.0, 'leaf_wet': 0});
    });
  });

  group('freshness', () {
    test('fresh / stale at the 180 s edge / unknown', () {
      expect(freshness(r(t0 - 180), t0), Freshness.fresh);
      expect(freshness(r(t0 - 181), t0), Freshness.stale);
      expect(freshness(const Reading(), t0), Freshness.unknown);
      expect(freshness(null, t0), Freshness.unknown);
    });
  });

  group('bucketAverages', () {
    test('averages per bucket, empty bucket = null (a gap)', () {
      final b = bucketAverages(
        [
          r(t0, temp: 20),
          r(t0 + 60, temp: 30),
          r(t0 + 1900, temp: 25),
          r(t0 + 100, temp: null),
        ],
        Metric.temp,
        fromSec: t0,
        toSec: t0 + 2700,
        bucketSec: 900,
      );
      expect(b.map((e) => e.avg), [25.0, null, 25.0]);
      expect(b.map((e) => e.startSec), [t0, t0 + 900, t0 + 1800]);
    });
    test('ignores readings outside the window', () {
      final b = bucketAverages(
        [r(t0 - 1, temp: 99), r(t0 + 900, temp: 99)],
        Metric.temp,
        fromSec: t0,
        toSec: t0 + 900,
        bucketSec: 900,
      );
      expect(b.single.avg, isNull);
    });
  });

  group('summarize + rainHours', () {
    test('min / avg / max of soil', () {
      final s = summarize(
        [r(t0, soil: 40), r(t0 + 60, soil: 60), r(t0 + 120)],
        Metric.soil,
        fromSec: t0,
        toSec: t0 + 3600,
      )!;
      expect([s.min, s.avg, s.max, s.count], [40.0, 50.0, 60.0, 2]);
      expect(summarize([], Metric.soil, fromSec: t0, toSec: t0 + 1), isNull);
    });
    test('rain time, gaps capped at 5 min', () {
      final h = rainHours(
        [
          r(t0, rain: true),
          r(t0 + 60, rain: true),
          r(t0 + 120, rain: false),
          r(t0 + 600, rain: true),
        ], // last: 2 h gap to end -> only 5 min
        fromSec: t0,
        toSec: t0 + 3 * 3600,
      );
      expect(h, closeTo((60 + 60 + 300) / 3600, 1e-9));
    });
  });

  group('RiskService (shared disease rules)', () {
    final rules = File('assets/disease_rules.json').readAsStringSync();

    test('app asset is identical to shared/disease_rules.json', () {
      expect(rules, File('../shared/disease_rules.json').readAsStringSync());
    });

    final vectors = jsonDecode(
      File('../shared/disease_test_vectors.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final c in (vectors['scenario_cases'] as List).cast<Map>()) {
      test('scenario ${c['name']} gives the same alerts as P1 engine', () {
        final history = [
          for (final row in (c['history'] as List).cast<Map>())
            Reading.fromMap(row),
        ];
        final got = RiskService(rules).assess(history, c['now'] as int);
        final want = [
          for (final a in (c['expected'] as List).cast<Map>())
            '${a['id']}:${a['level']}',
        ];
        expect([for (final a in got) '${a.id}:${a.level}'], want);
        for (final a in got) {
          expect(a.nameTa, isNotEmpty);
        }
      });
    }
  });
}
