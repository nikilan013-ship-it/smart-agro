import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Weather forecast from Open-Meteo (free for non-commercial use, no key,
/// CC BY 4.0 — the app shows "Weather: Open-Meteo"). Fetched at most once
/// an hour; the screen and the assistant read the cached copy (fast).
class District {
  const District(this.id, this.nameTa, this.nameEn, this.lat, this.lon);
  final String id, nameTa, nameEn;
  final double lat, lon;
}

/// Tamil Nadu district headquarters (approximate city-centre coordinates).
const districts = [
  District('chennai', 'சென்னை', 'Chennai', 13.0827, 80.2707),
  District('coimbatore', 'கோயம்புத்தூர்', 'Coimbatore', 11.0168, 76.9558),
  District('madurai', 'மதுரை', 'Madurai', 9.9252, 78.1198),
  District('trichy', 'திருச்சிராப்பள்ளி', 'Tiruchirappalli', 10.7905, 78.7047),
  District('salem', 'சேலம்', 'Salem', 11.6643, 78.1460),
  District('tirunelveli', 'திருநெல்வேலி', 'Tirunelveli', 8.7139, 77.7567),
  District('thanjavur', 'தஞ்சாவூர்', 'Thanjavur', 10.7870, 79.1378),
  District('vellore', 'வேலூர்', 'Vellore', 12.9165, 79.1325),
  District('erode', 'ஈரோடு', 'Erode', 11.3410, 77.7172),
  District('nagercoil', 'நாகர்கோவில்', 'Nagercoil', 8.1833, 77.4119),
];

class DayForecast {
  const DayForecast(this.date, this.tMax, this.tMin, this.rainMm, this.rainProb);
  final String date; // yyyy-mm-dd (local)
  final double? tMax, tMin, rainMm;
  final int? rainProb; // %
}

class Forecast {
  const Forecast({required this.days, required this.rainProbNext6h, required this.fetchedAt});
  final List<DayForecast> days; // today, tomorrow, day after
  final int? rainProbNext6h; // highest hourly rain chance in the next 6 h
  final int fetchedAt; // unix seconds

  /// Facts for the assistant's get_forecast tool.
  Map<String, Object?> toTool(String place) => {
    'available': true,
    'place': place,
    'source': 'Open-Meteo forecast',
    'rain_chance_next_6h_pct': rainProbNext6h,
    'days': [
      for (final (i, d) in days.indexed)
        {
          'day': switch (i) {
            0 => 'today',
            1 => 'tomorrow',
            _ => 'day_after_tomorrow',
          },
          'date': d.date,
          'max_temp_c': d.tMax,
          'min_temp_c': d.tMin,
          'rain_mm': d.rainMm,
          'rain_chance_pct': d.rainProb,
        },
    ],
  };
}

/// Parses an Open-Meteo /v1/forecast JSON answer (pure; tested).
Forecast parseForecast(Map<String, dynamic> j, int nowSec) {
  double? n(Object? v) => v is num ? v.toDouble() : null;
  final d = (j['daily'] as Map?) ?? const {};
  final dates = (d['time'] as List?) ?? const [];
  List<Object?> col(String k) => (d[k] as List?) ?? const [];
  final days = [
    for (var i = 0; i < dates.length && i < 3; i++)
      DayForecast(
        '${dates[i]}',
        n(col('temperature_2m_max').elementAtOrNull(i)),
        n(col('temperature_2m_min').elementAtOrNull(i)),
        n(col('precipitation_sum').elementAtOrNull(i)),
        n(col('precipitation_probability_max').elementAtOrNull(i))?.round(),
      ),
  ];
  // Hourly times are local ISO strings ("2026-11-25T14:00"); utc_offset_seconds converts them.
  final h = (j['hourly'] as Map?) ?? const {};
  final times = (h['time'] as List?) ?? const [];
  final probs = (h['precipitation_probability'] as List?) ?? const [];
  final off = (j['utc_offset_seconds'] as num?)?.toInt() ?? 0;
  int? best;
  for (var i = 0; i < times.length && i < probs.length; i++) {
    final t = DateTime.tryParse('${times[i]}Z');
    final p = n(probs[i]);
    if (t == null || p == null) continue;
    final sec = t.millisecondsSinceEpoch ~/ 1000 - off;
    if (sec >= nowSec - 3600 && sec <= nowSec + 6 * 3600) {
      if (best == null || p > best) best = p.round();
    }
  }
  return Forecast(days: days, rainProbNext6h: best, fetchedAt: nowSec);
}

class WeatherService extends ChangeNotifier {
  WeatherService({http.Client? client, this.persist = true}) : _client = client ?? http.Client();
  static final instance = WeatherService();
  static const _key = 'weather_district';

  final http.Client _client;
  final bool persist;
  String _districtId = 'chennai';
  Forecast? forecast;
  bool loading = false;
  String? error;

  District get district => districts.firstWhere((d) => d.id == _districtId, orElse: () => districts.first);

  Future<void> load() async {
    if (!persist) return;
    try {
      final id = (await SharedPreferences.getInstance()).getString(_key);
      if (id != null && districts.any((d) => d.id == id)) _districtId = id;
    } catch (_) {}
  }

  Future<void> setDistrict(String id) async {
    _districtId = id;
    forecast = null;
    notifyListeners();
    if (persist) {
      try {
        await (await SharedPreferences.getInstance()).setString(_key, id);
      } catch (_) {}
    }
    await refresh(force: true);
  }

  /// Fetch if the copy is older than an hour (or [force]). Never throws.
  Future<Forecast?> refresh({bool force = false}) async {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final f = forecast;
    if (!force && f != null && now - f.fetchedAt < 3600) return f;
    if (loading) return forecast;
    loading = true;
    notifyListeners();
    try {
      final d = district;
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': '${d.lat}',
        'longitude': '${d.lon}',
        'daily': 'temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max',
        'hourly': 'precipitation_probability',
        'forecast_days': '3',
        'timezone': 'auto',
      });
      final res = await _client.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) throw StateError('HTTP ${res.statusCode}');
      forecast = parseForecast(jsonDecode(res.body) as Map<String, dynamic>, now);
      error = null;
      onForecast?.call(forecast!);
    } catch (e) {
      error = '$e';
    } finally {
      loading = false;
      notifyListeners();
    }
    return forecast;
  }

  /// Called after each successful fetch (the app tells the board about rain).
  void Function(Forecast f)? onForecast;
}
