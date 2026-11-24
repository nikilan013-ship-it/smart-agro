// Dart port of twin/smart_agro/engine.py. Must give identical results on
// shared/disease_test_vectors.json. Pure: no I/O, no clock, no randomness,
// inputs are never modified.
import 'dart:math' as math;

const levelRank = {'high': 3, 'medium': 2, 'low': 1};
const _levelsHighFirst = ['high', 'medium', 'low'];

const _hour = 3600;
const _window24h = 24 * _hour;
const _window72h = 72 * _hour;

const featureNames = [
  'temp_c',
  'humidity_pct',
  'soil_moisture_pct',
  'leaf_wet',
  'avg_temp_24h',
  'max_temp_24h',
  'min_temp_24h',
  'hours_temp_ge35_24h',
  'avg_humidity_24h',
  'hours_rh90_24h',
  'hours_rh95_24h',
  'leaf_wet_hours_24h',
  'hours_soil_dry_24h',
  'hours_soil_saturated_24h',
  'hours_soil_saturated_72h',
  'soil_is_dry',
  'soil_is_wet',
  'temp_c_stuck',
  'humidity_pct_stuck',
];

/// True for a finite number. (In Dart a bool is never a num.)
bool isNumber(Object? v) => v is num && v.isFinite;

bool _valid(String sensor, Object? v, Map<String, dynamic> engine) {
  if (sensor == 'leaf_wet') return v is bool || isNumber(v);
  if (!isNumber(v)) return false;
  final range = (engine['valid_ranges'] as Map)[sensor] as List;
  final x = v as num;
  return (range[0] as num) <= x && x <= (range[1] as num);
}

int _wet(Object? v) {
  if (v is bool) return v ? 1 : 0;
  return (v as num) >= 0.5 ? 1 : 0;
}

class _Item {
  final Object? value;
  final num duration;
  const _Item(this.value, this.duration);
}

/// History readings -> the numbers the rules use (spec section 3).
Map<String, num?> buildFeatures(
  List<Map<String, dynamic>> history,
  num now,
  Map<String, dynamic> engine,
) {
  final num gap = (engine['max_gap_minutes'] as num) * 60;
  final num maxAge = (engine['current_max_age_minutes'] as num) * 60;
  final num minCov = engine['min_coverage'] as num;
  final num dry = engine['soil_dry_pct'] as num;
  final num wet = engine['soil_wet_pct'] as num;
  final num stuckSpan = (engine['stuck_hours'] as num) * _hour;

  // Stable sort: by time, then by input position.
  final indexed = <(int, Map<String, dynamic>)>[];
  for (var i = 0; i < history.length; i++) {
    final r = history[i];
    final t = r['t'];
    if (isNumber(t) && (t as num) <= now) indexed.add((i, r));
  }
  indexed.sort((a, b) {
    final c = (a.$2['t'] as num).compareTo(b.$2['t'] as num);
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  final rows = [for (final p in indexed) p.$2];
  final n = rows.length;
  num tOf(int i) => rows[i]['t'] as num;
  final durations = [
    for (var i = 0; i < n; i++) math.min((i + 1 < n ? tOf(i + 1) : now) - tOf(i), gap),
  ];

  List<_Item> window(String key, num span) => [
        for (var i = 0; i < n; i++)
          if (now - span <= tOf(i) && tOf(i) <= now && _valid(key, rows[i][key], engine))
            _Item(rows[i][key], durations[i]),
      ];

  bool covered(List<_Item> items, num span) =>
      items.isNotEmpty && items.fold<num>(0, (s, it) => s + it.duration) >= minCov * span;

  double hours(List<_Item> items, bool Function(Object? v) test) {
    num total = 0;
    for (final it in items) {
      if (test(it.value)) total += it.duration;
    }
    return total / _hour;
  }

  int? latestIndex(String key) {
    for (var i = n - 1; i >= 0; i--) {
      if (_valid(key, rows[i][key], engine)) return i;
    }
    return null;
  }

  num? current(String key) {
    final i = latestIndex(key);
    if (i == null) return null;
    if (now - tOf(i) > maxAge) return null;
    final v = rows[i][key];
    return key == 'leaf_wet' ? _wet(v) : v as num;
  }

  int? stuck(String key) {
    if (current(key) == null) return null;
    final k = latestIndex(key)!;
    final v = rows[k][key];
    var earliest = tOf(k);
    for (var j = k - 1; j >= 0; j--) {
      final vj = rows[j][key];
      if (!_valid(key, vj, engine)) continue;
      if (vj != v) break;
      earliest = tOf(j);
    }
    return tOf(k) - earliest >= stuckSpan ? 1 : 0;
  }

  num valueOf(_Item it) => it.value as num;

  final f = <String, num?>{for (final name in featureNames) name: null};

  f['temp_c'] = current('temp_c');
  f['humidity_pct'] = current('humidity_pct');
  f['soil_moisture_pct'] = current('soil_pct');
  f['leaf_wet'] = current('leaf_wet');

  final temp = window('temp_c', _window24h);
  if (covered(temp, _window24h)) {
    final values = temp.map(valueOf).toList();
    f['avg_temp_24h'] = values.fold<num>(0, (s, v) => s + v) / values.length;
    f['max_temp_24h'] = values.reduce(math.max);
    f['min_temp_24h'] = values.reduce(math.min);
    f['hours_temp_ge35_24h'] = hours(temp, (v) => (v as num) >= 35);
  }

  final hum = window('humidity_pct', _window24h);
  if (covered(hum, _window24h)) {
    final values = hum.map(valueOf).toList();
    f['avg_humidity_24h'] = values.fold<num>(0, (s, v) => s + v) / values.length;
    f['hours_rh90_24h'] = hours(hum, (v) => (v as num) >= 90);
    f['hours_rh95_24h'] = hours(hum, (v) => (v as num) >= 95);
  }

  final leaf = window('leaf_wet', _window24h);
  if (covered(leaf, _window24h)) {
    f['leaf_wet_hours_24h'] = hours(leaf, (v) => _wet(v) == 1);
  }

  final soil = window('soil_pct', _window24h);
  if (covered(soil, _window24h)) {
    f['hours_soil_dry_24h'] = hours(soil, (v) => (v as num) <= dry);
    f['hours_soil_saturated_24h'] = hours(soil, (v) => (v as num) >= wet);
  }

  final soil72 = window('soil_pct', _window72h);
  if (covered(soil72, _window72h)) {
    f['hours_soil_saturated_72h'] = hours(soil72, (v) => (v as num) >= wet);
  }

  final s = f['soil_moisture_pct'];
  if (s != null) {
    f['soil_is_dry'] = s <= dry ? 1 : 0;
    f['soil_is_wet'] = s >= wet ? 1 : 0;
  }

  f['temp_c_stuck'] = stuck('temp_c');
  f['humidity_pct_stuck'] = stuck('humidity_pct');
  return f;
}

/// true / false, or null when the feature is unknown (missing, null, NaN, not a number).
bool? conditionState(Map<String, dynamic> cond, Map<String, dynamic> features) {
  final x = features[cond['feature']];
  if (!isNumber(x)) return null;
  final xv = x as num;
  final op = cond['op'] as String;
  final v = cond['value'];
  switch (op) {
    case 'between':
      final r = v as List;
      return (r[0] as num) <= xv && xv <= (r[1] as num);
    case '<':
      return xv < (v as num);
    case '<=':
      return xv <= (v as num);
    case '>':
      return xv > (v as num);
    case '>=':
      return xv >= (v as num);
  }
  throw ArgumentError('unknown op $op');
}

Map<String, dynamic>? evaluateRule(Map<String, dynamic> rule, Map<String, dynamic> features) {
  final conds = (rule['conditions'] as List).cast<Map<String, dynamic>>();
  final states = [for (final c in conds) conditionState(c, features)];

  for (var i = 0; i < conds.length; i++) {
    if ((conds[i]['required'] ?? false) == true && states[i] != true) return null;
  }

  final unknownCount = states.where((s) => s == null).length;
  if (2 * unknownCount > conds.length) return null;

  var score = 0;
  var maxScore = 0;
  for (var i = 0; i < conds.length; i++) {
    final w = conds[i]['weight'] as int;
    maxScore += w;
    if (states[i] == true) score += w;
  }

  final levels = rule['levels'] as Map;
  String? level;
  for (final name in _levelsHighFirst) {
    final threshold = levels[name];
    if (threshold != null && score >= (threshold as num)) {
      level = name;
      break;
    }
  }
  if (level == null) return null;

  final fired = <Map<String, dynamic>>[];
  final unknown = <String>[];
  for (var i = 0; i < conds.length; i++) {
    final c = conds[i];
    final feature = c['feature'] as String;
    if (states[i] == true) {
      final v = c['value'];
      fired.add({
        'feature': feature,
        'op': c['op'],
        'value': v is List ? List<dynamic>.of(v) : v,
        'actual': features[feature],
      });
    } else if (states[i] == null && !unknown.contains(feature)) {
      unknown.add(feature);
    }
  }

  return {
    'id': rule['id'],
    'label': 'risk_alert',
    'level': level,
    'score': score,
    'max_score': maxScore,
    'kind': rule['kind'],
    'confidence': rule['confidence'],
    'inspect_only': rule['inspect_only'],
    'name_en': rule['name_en'],
    'name_ta': rule['name_ta'],
    'fired': fired,
    'unknown': unknown,
  };
}

Map<String, dynamic>? sensorFaultAlert(
  Map<String, dynamic> engine,
  Map<String, dynamic> features,
) {
  final cfg = engine['sensor_fault'] as Map<String, dynamic>;
  final faults = <Map<String, dynamic>>[];
  final seen = <String>{};
  for (final name in (cfg['watch'] as List).cast<String>()) {
    if (!isNumber(features[name]) && seen.add(name)) {
      faults.add({'feature': name, 'op': 'missing', 'value': null, 'actual': null});
    }
  }
  for (final name in (cfg['stuck'] as List).cast<String>()) {
    final stem = name.substring(0, name.length - '_stuck'.length);
    if (features[name] == 1 && seen.add(stem)) {
      faults.add({'feature': stem, 'op': 'stuck', 'value': null, 'actual': null});
    }
  }
  if (faults.isEmpty) return null;
  return {
    'id': 'sensor_fault',
    'label': 'system_alert',
    'level': faults.length >= 2 ? 'high' : 'medium',
    'score': faults.length,
    'max_score': (cfg['watch'] as List).length,
    'kind': 'system',
    'confidence': '-',
    'inspect_only': false,
    'name_en': cfg['name_en'],
    'name_ta': cfg['name_ta'],
    'fired': faults,
    'unknown': <String>[],
  };
}

/// All alerts for these features, most important first (spec sections 4–6).
List<Map<String, dynamic>> evaluate(
  Map<String, dynamic> rulesDoc,
  Map<String, dynamic> features,
) {
  final alerts = <Map<String, dynamic>>[];
  for (final rule in (rulesDoc['rules'] as List).cast<Map<String, dynamic>>()) {
    final a = evaluateRule(rule, features);
    if (a != null) alerts.add(a);
  }
  final fault = sensorFaultAlert(rulesDoc['engine'] as Map<String, dynamic>, features);
  if (fault != null) alerts.add(fault);
  alerts.sort((a, b) {
    final r = levelRank[b['level']]!.compareTo(levelRank[a['level']]!);
    if (r != 0) return r;
    final s = (b['score'] as int).compareTo(a['score'] as int);
    if (s != 0) return s;
    return (a['id'] as String).compareTo(b['id'] as String);
  });
  return alerts;
}

/// Convenience: history -> (features, alerts).
(Map<String, num?>, List<Map<String, dynamic>>) assess(
  Map<String, dynamic> rulesDoc,
  List<Map<String, dynamic>> history,
  num now,
) {
  final features = buildFeatures(history, now, rulesDoc['engine'] as Map<String, dynamic>);
  return (features, evaluate(rulesDoc, features));
}
