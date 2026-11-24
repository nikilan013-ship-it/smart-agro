import 'dart:convert';
import 'dart:io';

import 'package:agro_engine/agro_engine.dart';
import 'package:test/test.dart';

Map<String, dynamic> loadShared(String name) =>
    jsonDecode(File('../../shared/$name').readAsStringSync()) as Map<String, dynamic>;

List<Map<String, dynamic>> compact(List<Map<String, dynamic>> alerts) => [
      for (final a in alerts)
        {
          'id': a['id'],
          'level': a['level'],
          'score': a['score'],
          'max_score': a['max_score'],
          'fired': [for (final f in a['fired'] as List) f['feature']],
          'fired_ops': [for (final f in a['fired'] as List) f['op']],
          'unknown': a['unknown'],
        },
    ];

void main() {
  final rules = loadShared('disease_rules.json');
  final vectors = loadShared('disease_test_vectors.json');

  group('shared vectors (parity with Python)', () {
    final evalCases = (vectors['evaluate_cases'] as List).cast<Map<String, dynamic>>();
    final scenarioCases = (vectors['scenario_cases'] as List).cast<Map<String, dynamic>>();

    test('vector file has enough cases', () {
      expect(evalCases.length, greaterThanOrEqualTo(40));
      expect(scenarioCases.length, 6);
    });

    for (final c in evalCases) {
      test('evaluate: ${c['name']}', () {
        final got = compact(evaluate(rules, c['features'] as Map<String, dynamic>));
        expect(got, equals(c['expected']));
      });
    }

    for (final c in scenarioCases) {
      test('scenario: ${c['name']}', () {
        final history = (c['history'] as List).cast<Map<String, dynamic>>();
        final (features, alerts) = assess(rules, history, c['now'] as num);
        final expected = c['expected_features'] as Map<String, dynamic>;
        expect(features.keys.toList(), equals(featureNames));
        expected.forEach((k, v) {
          if (v == null) {
            expect(features[k], isNull, reason: k);
          } else {
            expect(features[k], closeTo(v as num, 1e-6), reason: k);
          }
        });
        expect(compact(alerts), equals(c['expected']));
      });
    }
  });

  group('engine behaviour', () {
    Map<String, dynamic> rule(String id) => (rules['rules'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((r) => r['id'] == id);

    test('between is inclusive', () {
      final c = {'feature': 'x', 'op': 'between', 'value': [10, 25], 'weight': 1};
      expect(conditionState(c, {'x': 10}), isTrue);
      expect(conditionState(c, {'x': 25}), isTrue);
      expect(conditionState(c, {'x': 25.01}), isFalse);
    });

    test('bool, string, NaN and missing are unknown', () {
      final c = {'feature': 'x', 'op': '>=', 'value': 1, 'weight': 1};
      for (final bad in [true, '5', double.nan, double.infinity, null]) {
        expect(conditionState(c, {'x': bad}), isNull, reason: '$bad');
      }
      expect(conditionState(c, {}), isNull);
    });

    test('downy mildew example is high 5/5 and a risk alert', () {
      final a = evaluateRule(rule('downy_mildew'),
          {'leaf_wet_hours_24h': 6, 'hours_rh95_24h': 9, 'avg_temp_24h': 21})!;
      expect(a['level'], 'high');
      expect(a['score'], 5);
      expect(a['label'], 'risk_alert');
    });

    test('inputs are not modified', () {
      final before = jsonEncode(rules);
      final f = <String, dynamic>{'leaf_wet_hours_24h': 6, 'hours_rh95_24h': 9, 'avg_temp_24h': 21};
      final alerts = evaluate(rules, f);
      (alerts.first['fired'] as List).last['value'].add(99);
      expect(jsonEncode(rules), before);
      expect(f.length, 3);
    });

    test('equal timestamps keep input order (stable sort)', () {
      final engine = rules['engine'] as Map<String, dynamic>;
      final h = [
        {'t': 100, 'temp_c': 20.0, 'humidity_pct': 50, 'soil_pct': 50, 'leaf_wet': 0},
        {'t': 100, 'temp_c': 21.0, 'humidity_pct': 50, 'soil_pct': 50, 'leaf_wet': 0},
      ];
      expect(buildFeatures(h, 100, engine)['temp_c'], 21.0);
    });

    test('empty history gives all null', () {
      final f = buildFeatures([], 1000, rules['engine'] as Map<String, dynamic>);
      expect(f.values.every((v) => v == null), isTrue);
    });
  });
}
