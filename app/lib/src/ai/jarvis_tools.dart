// Jarvis tools: pure functions over the app's real data. Every fact Jarvis
// speaks comes from one of these results (CLAUDE.md: answer from tools only).
import '../data/reading.dart';
import 'call_schedule.dart';
import '../data/risk.dart';
import '../data/stats.dart';

/// Everything the tools can see, captured at one moment.
class JarvisData {
  const JarvisData({
    required this.now,
    required this.latest,
    this.forecast,
    required this.history,
    required this.alerts,
    required this.rulesDoc,
    this.pumpResult,
  });

  final int now; // unix seconds
  final Reading? latest;
  final Map<String, Object?>? forecast; // Open-Meteo facts for get_forecast
  final List<Reading> history; // last 7 days, oldest first
  final List<RiskAlert> alerts;
  final Map<String, dynamic> rulesDoc;
  final String? pumpResult;
}

/// What a tool call wants the app to do besides answering (pump confirm).
class ToolSideEffect {
  const ToolSideEffect.pump(int this.pumpSeconds) : callAt = null;
  const ToolSideEffect.call(int this.callAt) : pumpSeconds = null;
  final int? pumpSeconds;
  final int? callAt; // schedule_call: UNIX seconds
}

class JarvisTools {
  JarvisTools(this.data);
  final JarvisData data;

  /// Set when start_pump was called; the UI shows a confirm dialog.
  ToolSideEffect? sideEffect;

  static double _r1(double v) => (v * 10).round() / 10;

  /// Checked care facts (TNAU, CIMAP; see docs/SOURCES.md). Same text in twin/tools/jarvis_qa.py.
  static const careGuide = <String, Object?>{
    'source': "TNAU Agritech and CIMAP (docs/SOURCES.md)",
    'climate': "Tropical. Long hot days help growth. Best range 22 to 28 degrees C, air humidity 75 to 80 percent (CIMAP).",
    'sunlight':
        "Full sun, open place. Our sources give no exact number of hours, so do not say a number of hours.",
    'watering': "Twice a week in the first month, then weekly, adjusted by rain and soil moisture (TNAU). Never waterlogged: it causes root rot.",
    'harvest': "First harvest at 90 days after planting, then every 75 days. Cut 15 cm above the ground on a sunny day. TNAU says at full bloom; for leaf quality some prefer just before flowering.",
    'organic_pest_control': "Neem formulations, fish-oil resin soap, botanical extracts (TNAU).",
    'traditional_practices':
        "Indian Knowledge Systems: Panchagavya (fermented cow products, diluted growth spray), Jeevamirtham (fermented soil food), neem seed kernel extract for sucking pests, mulching with dry leaves to save water, skipping watering before rain. Aadi pattam (mid July to mid August) is the traditional planting season. Do not give exact recipe amounts; say to ask the local agriculture officer.",
    'traditional_herbal_use':
        "Traditional home uses only, not medical advice: tulsi for cold and cough, karpooravalli leaf juice for children's colds, aloe gel for skin and small burns, mint for digestion. Say to ask a doctor.",
  };

  Map<String, Object?> call(String name, Map<String, Object?> args) {
    switch (name) {
      case 'get_sensor_data':
        return sensorData();
      case 'get_disease_risks':
        return diseaseRisks();
      case 'get_disease_info':
        return diseaseInfo('${args['query'] ?? ''}');
      case 'get_history':
        return history('${args['metric'] ?? ''}', args['hours']);
      case 'get_care_guide':
        return careGuide;
      case 'get_market_advice':
        return {'available': false, 'reason': 'Market prices are not connected yet in this app version.'};
      case 'get_forecast':
        return data.forecast ?? {'available': false, 'reason': 'Forecast not loaded (no internet?).'};
      case 'start_pump':
        return startPump(args['seconds']);
      case 'schedule_call':
        return scheduleCall(args['hour'], args['minute'], '${args['day'] ?? 'today'}');
      default:
        return {'error': 'unknown tool $name'};
    }
  }

  Map<String, Object?> sensorData() {
    final r = data.latest;
    if (r == null) {
      return {
        'available': false,
        'reason': 'The board has not sent any reading yet. Check the board power and Wi-Fi.',
      };
    }
    final age = r.t == null ? null : data.now - r.t!;
    final fresh = freshness(r, data.now);
    final engine = data.rulesDoc['engine'] as Map<String, dynamic>;
    final dry = (engine['soil_dry_pct'] as num).toDouble();
    final wet = (engine['soil_wet_pct'] as num).toDouble();
    final soil = r.soilPct;
    Map<String, Object?>? day(Metric m) {
      final s = summarize(data.history, m, fromSec: data.now - 86400, toSec: data.now + 1);
      return s == null ? null : {'min': _r1(s.min), 'avg': _r1(s.avg), 'max': _r1(s.max)};
    }

    return {
      'available': true,
      'data_age_seconds': age,
      'data_age_minutes': age == null ? null : (age / 60).round(),
      'data_age_hours': age == null ? null : (age / 3600).round(),
      'data_is_stale': fresh == Freshness.stale,
      if (fresh == Freshness.stale)
        'stale_note': 'The board stopped sending. These are the LAST KNOWN values, not live.',
      'temperature_c': r.tempC == null ? null : _r1(r.tempC!),
      'air_humidity_pct': r.humidityPct == null ? null : _r1(r.humidityPct!),
      'soil_moisture_pct': soil == null ? null : _r1(soil),
      'soil_state': soil == null
          ? 'unknown'
          : soil <= dry
          ? 'dry'
          : soil >= wet
          ? 'wet'
          : 'ok',
      'soil_dry_below_pct': dry,
      'soil_wet_above_pct': wet,
      'raining_now': r.raining,
      'pump_on': fresh == Freshness.stale ? null : r.pumpOn,
      'last_pump_result': data.pumpResult,
      'last_24h_temperature_c': day(Metric.temp),
      'last_24h_air_humidity_pct': day(Metric.humidity),
      'last_24h_soil_moisture_pct': day(Metric.soil),
      'last_24h_rain_hours': _r1(rainHours(data.history, fromSec: data.now - 86400, toSec: data.now + 1)),
      'missing_sensors': [
        if (r.tempC == null) 'temperature',
        if (r.humidityPct == null) 'humidity',
        if (soil == null) 'soil',
        if (r.raining == null) 'rain',
      ],
    };
  }

  Map<String, Object?> diseaseRisks() {
    if (data.latest == null && data.history.isEmpty) {
      return {'available': false, 'reason': 'No sensor data yet.'};
    }
    return {
      'available': true,
      'note': 'These are RISK alerts from sensor rules, not a diagnosis.',
      'count': data.alerts.length,
      'alerts': [
        for (final a in data.alerts)
          {
            'id': a.id,
            'name_ta': a.nameTa,
            'name_en': a.nameEn,
            'level': a.level,
            'advice_ta': a.adviceTa,
            'check_leaves_to_confirm': a.inspectOnly,
          },
      ],
    };
  }

  // Symptom words (Tamil + English) -> rule ids. Matching is by substring.
  static const _symptoms = <String, List<String>>{
    'yellow': [
      'downy_mildew',
      'overwatering',
      'root_rot',
      'sap_suckers',
      'spider_mites_thrips',
      'fusarium_wilt',
    ],
    'மஞ்சள்': [
      'downy_mildew',
      'overwatering',
      'root_rot',
      'sap_suckers',
      'spider_mites_thrips',
      'fusarium_wilt',
    ],
    'spot': ['leaf_spot', 'downy_mildew'],
    'புள்ளி': ['leaf_spot', 'downy_mildew'],
    'white': ['powdery_mildew'],
    'வெள்ளை': ['powdery_mildew'],
    'powder': ['powdery_mildew'],
    'பொடி': ['powdery_mildew'],
    'wilt': ['fusarium_wilt', 'underwatering', 'root_rot', 'heat_stress'],
    'வாடு': ['fusarium_wilt', 'underwatering', 'root_rot', 'heat_stress'],
    'வாடி': ['fusarium_wilt', 'underwatering', 'root_rot', 'heat_stress'],
    'grey': ['botrytis', 'downy_mildew'],
    'சாம்பல்': ['botrytis', 'downy_mildew', 'powdery_mildew'],
    'rot': ['root_rot', 'botrytis'],
    'அழுக': ['root_rot', 'botrytis'],
    'insect': ['sap_suckers', 'spider_mites_thrips'],
    'பூச்சி': ['sap_suckers', 'spider_mites_thrips'],
    'web': ['spider_mites_thrips'],
    'curl': ['sap_suckers', 'spider_mites_thrips', 'heat_stress'],
    'சுருண்': ['sap_suckers', 'spider_mites_thrips', 'heat_stress'],
    'dry': ['underwatering', 'heat_stress'],
    'காய்': ['underwatering', 'heat_stress'],
    'burn': ['heat_stress'],
    'cold': ['cold_stress'],
    'குளிர்': ['cold_stress'],
  };

  Map<String, Object?> diseaseInfo(String query) {
    final rules = (data.rulesDoc['rules'] as List).cast<Map<String, dynamic>>();
    final q = query.toLowerCase().trim();
    final ids = <String>[];
    void add(String id) {
      if (!ids.contains(id)) ids.add(id);
    }

    if (q.isNotEmpty) {
      for (final r in rules) {
        final names = [
          r['id'],
          r['name_en'],
          r['name_ta'],
        ].map((e) => '$e'.toLowerCase().replaceAll('_', ' '));
        if (names.any((n) => n.contains(q) || q.contains(n))) add(r['id'] as String);
      }
      // Tamil words change their ending in a sentence (மஞ்சள் -> மஞ்சளாக),
      // so match on the stem: drop a final pulli (virama, U+0BCD).
      _symptoms.forEach((word, list) {
        final stem = word.endsWith('்') ? word.substring(0, word.length - 1) : word;
        if (q.contains(stem)) list.forEach(add);
      });
    }
    if (ids.isEmpty) {
      return {
        'found': false,
        'reason': 'No match in the project list. Known: ${[for (final r in rules) r['name_en']].join(', ')}.',
      };
    }
    final byId = {for (final r in rules) r['id'] as String: r};
    final current = {for (final a in data.alerts) a.id: a.level};
    return {
      'found': true,
      'note': 'Possible matches only. Leaf symptoms can have several causes.',
      'matches': [
        for (final id in ids.take(3))
          {
            'id': id,
            'name_ta': byId[id]!['name_ta'],
            'name_en': byId[id]!['name_en'],
            'looks_like': byId[id]!['effect'],
            'cause': byId[id]!['cause'],
            'spreads': byId[id]!['spread'],
            'organic_cure': byId[id]!['organic_cure'],
            'advice_ta': byId[id]!['advice_ta'],
            'current_sensor_risk_level': current[id] ?? 'none',
          },
      ],
    };
  }

  Map<String, Object?> history(String metric, Object? hoursArg) {
    final hours = (hoursArg is num ? hoursArg.round() : 24).clamp(1, 168);
    final from = data.now - hours * 3600;
    if (metric == 'rain') {
      return {
        'metric': 'rain',
        'hours': hours,
        'rain_hours': _r1(rainHours(data.history, fromSec: from, toSec: data.now + 1)),
      };
    }
    final m = switch (metric) {
      'temperature' => Metric.temp,
      'humidity' => Metric.humidity,
      'soil' => Metric.soil,
      _ => null,
    };
    if (m == null) return {'error': 'metric must be temperature, humidity, soil or rain'};
    final rows = [
      for (final r in data.history)
        if (r.t != null && r.t! >= from && m.of(r) != null) r,
    ];
    final s = summarize(rows, m, fromSec: from, toSec: data.now + 1);
    if (s == null) {
      return {
        'metric': metric,
        'hours': hours,
        'available': false,
        'reason': 'No readings in this time range.',
      };
    }
    final first = m.of(rows.first)!, last = m.of(rows.last)!;
    final diff = last - first;
    return {
      'metric': metric,
      'unit': m == Metric.temp ? 'celsius' : 'percent',
      'hours': hours,
      'readings': s.count,
      'min': _r1(s.min),
      'avg': _r1(s.avg),
      'max': _r1(s.max),
      'first': _r1(first),
      'last': _r1(last),
      'trend': diff.abs() < 1 ? 'steady' : (diff > 0 ? 'rising' : 'falling'),
    };
  }

  Map<String, Object?> scheduleCall(Object? hourArg, Object? minuteArg, String day) {
    final h = hourArg is num ? hourArg.round() : -1;
    final m = minuteArg is num ? minuteArg.round() : 0;
    if (h < 0 || h > 23 || m < 0 || m > 59) {
      return {'status': 'refused', 'reason': 'Ask the owner for a clear time (hour 0-23).'};
    }
    final t = localTime(data.now, h, m, dayOffset: day == 'tomorrow' ? 1 : 0);
    if (t <= data.now) {
      return {'status': 'refused', 'reason': 'That time has already passed today. Ask if tomorrow is okay.'};
    }
    sideEffect = ToolSideEffect.call(t);
    return {
      'status': 'scheduled',
      'day': day == 'tomorrow' ? 'tomorrow' : 'today',
      'time_24h': hhmm(t),
      'hour_12': h % 12 == 0 ? 12 : h % 12,
      'minute': m,
      'am_pm': h < 12 ? 'am' : 'pm',
      'minutes_from_now': (t - data.now) ~/ 60,
    };
  }

  Map<String, Object?> startPump(Object? secondsArg) {
    final s = secondsArg is num ? secondsArg.round() : 10;
    if (s < 1) return {'status': 'refused', 'reason': 'seconds must be 1 to 20'};
    final clamped = s > 20 ? 20 : s;
    sideEffect = ToolSideEffect.pump(clamped);
    return {
      'status': 'waiting_for_owner_confirmation',
      'seconds': clamped,
      if (s > 20) 'note': 'Limited to the 20 second safety maximum.',
      'safety': 'The board allows max 20 s per run and a 10 minute gap; it may refuse.',
    };
  }
}
