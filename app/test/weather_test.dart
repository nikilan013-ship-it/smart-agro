import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_agro/src/ai/jarvis_tools.dart';
import 'package:smart_agro/src/data/weather.dart';

import 'ai_screens_test.dart' show rulesDoc;

/// Shape of a real Open-Meteo answer (timezone=auto, IST +05:30).
Map<String, dynamic> sample() => {
  'utc_offset_seconds': 19800,
  'daily': {
    'time': ['2026-11-25', '2026-11-26', '2026-11-27'],
    'temperature_2m_max': [31.4, 29.8, 30.2],
    'temperature_2m_min': [24.1, 23.6, 23.9],
    'precipitation_sum': [0.0, 12.6, 3.1],
    'precipitation_probability_max': [10, 85, 40],
  },
  'hourly': {
    'time': [for (var h = 0; h < 24; h++) '2026-11-25T${h.toString().padLeft(2, '0')}:00'],
    'precipitation_probability': [for (var h = 0; h < 24; h++) h >= 18 ? 75 : 5],
  },
};

// 2026-11-25 14:00 IST = 08:30 UTC
final twoPm = DateTime.utc(2026, 11, 25, 8, 30).millisecondsSinceEpoch ~/ 1000;

void main() {
  test('parses 3 days and the highest rain chance in the next 6 h', () {
    final f = parseForecast(sample(), twoPm);
    expect(f.days, hasLength(3));
    expect(f.days[1].rainProb, 85);
    expect(f.days[1].rainMm, 12.6);
    expect(f.days[0].tMax, 31.4);
    expect(f.rainProbNext6h, 75, reason: '18:00-20:00 IST is inside 14:00 + 6 h');
  });

  test('missing or broken fields give nulls, never a crash', () {
    final f = parseForecast({
      'daily': {
        'time': ['2026-11-25'],
        'temperature_2m_max': ['x'],
      },
    }, twoPm);
    expect(f.days.single.tMax, isNull);
    expect(f.rainProbNext6h, isNull);
    expect(parseForecast({}, twoPm).days, isEmpty);
  });

  test('assistant get_forecast returns the real forecast facts', () {
    final f = parseForecast(sample(), twoPm);
    final tools = JarvisTools(
      JarvisData(
        now: twoPm,
        latest: null,
        history: const [],
        alerts: const [],
        rulesDoc: rulesDoc,
        forecast: f.toTool('Chennai'),
      ),
    );
    final r = tools.call('get_forecast', {});
    expect(r['available'], isTrue);
    expect((r['days'] as List)[1], containsPair('rain_chance_pct', 85));
    expect(r['rain_chance_next_6h_pct'], 75);
  });

  test('no forecast loaded -> honest "not available"', () {
    final tools = JarvisTools(
      JarvisData(now: twoPm, latest: null, history: const [], alerts: const [], rulesDoc: rulesDoc),
    );
    expect(tools.call('get_forecast', {})['available'], isFalse);
  });

  test('service: fetch once, cache for an hour, error is kept quietly', () async {
    var calls = 0;
    final ok = WeatherService(
      persist: false,
      client: MockClient((req) async {
        calls++;
        expect(req.url.host, 'api.open-meteo.com');
        expect(req.url.queryParameters['timezone'], 'auto');
        return http.Response(jsonEncode(sample()), 200);
      }),
    );
    Forecast? seen;
    ok.onForecast = (f) => seen = f;
    expect(await ok.refresh(), isNotNull);
    await ok.refresh();
    expect(calls, 1, reason: 'second call uses the cache');
    expect(seen, isNotNull);

    final down = WeatherService(persist: false, client: MockClient((_) async => http.Response('busy', 503)));
    expect(await down.refresh(), isNull);
    expect(down.error, contains('503'));
  });
}
