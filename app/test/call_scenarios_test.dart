// 400 situations for the proactive Jarvis caller:
// 200 "pros" where Jarvis MUST call, 200 "cons" where it must NOT call.
import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_agro/src/ai/call_watcher.dart';
import 'package:smart_agro/src/ai/jarvis_tools.dart';
import 'package:smart_agro/src/data/reading.dart';
import 'package:smart_agro/src/data/risk.dart';

import 'ai_screens_test.dart' show rulesDoc;

const base = 1767268800; // Thursday 2026-01-01 (not the weekly-report evening)
final sunday = DateTime(2026, 11, 29, 18); // a Sunday, 6 pm local
const ruleIds = [
  'downy_mildew',
  'botrytis',
  'leaf_spot',
  'powdery_mildew',
  'root_rot',
  'fusarium_wilt',
  'spider_mites_thrips',
  'sap_suckers',
  'heat_stress',
  'cold_stress',
  'underwatering',
  'overwatering',
];

/// One situation: readings arrive, then the periodic check runs.
class Scenario {
  Scenario(
    this.name, {
    required this.expectKey,
    this.readings = const [],
    this.alerts = const [],
    this.at = base,
    this.ai,
    this.inCall = false,
    this.tick = true,
  });
  final String name;
  final String? expectKey; // null = must NOT call; else key prefix of the call
  final List<Reading?> readings;
  final List<RiskAlert> alerts;
  final int at;
  final String? Function()? ai;
  final bool inCall;
  final bool tick;
}

Reading ok(Random r, int t) => Reading(
  t: t,
  tempC: 20 + r.nextDouble() * 14,
  humidityPct: 40 + r.nextDouble() * 45,
  soilPct: 32 + r.nextDouble() * 45,
  raining: r.nextBool(),
  pumpOn: false,
);

/// [air]/[soil]/[rain] true = that sensor is broken in this reading.
Reading broken(Random r, int t, {bool air = false, bool soil = false, bool rain = false}) {
  final g = ok(r, t);
  return Reading(
    t: t,
    tempC: air ? null : g.tempC,
    humidityPct: air && r.nextBool() ? null : g.humidityPct,
    soilPct: soil ? null : g.soilPct,
    raining: rain ? null : g.raining,
    pumpOn: false,
  );
}

RiskAlert alert(String id, String level) =>
    RiskAlert(id: id, level: level, nameEn: id, nameTa: id, adviceTa: 'சரிபார்க்கவும்.', inspectOnly: false);

const subsets = [
  (true, false, false),
  (false, true, false),
  (false, false, true),
  (true, true, false),
  (true, false, true),
  (false, true, true),
  (true, true, true),
];

List<Scenario> pros() {
  final r = Random(1);
  final out = <Scenario>[];
  // 70: a broken sensor in 2 readings in a row (incl. rain = wetness unclear)
  for (var v = 0; v < 10; v++) {
    for (final (a, s, w) in subsets) {
      out.add(
        Scenario(
          'sensor a=$a s=$s rain=$w #$v',
          expectKey: 'sensor:',
          readings: [
            ok(r, base - 30),
            broken(r, base - 20, air: a, soil: s, rain: w),
            broken(r, base - 10, air: a, soil: s, rain: w),
          ],
        ),
      );
    }
  }
  // 50: board silent 11..60 min
  for (var m = 11; m <= 60; m++) {
    out.add(Scenario('board silent $m min', expectKey: 'board:silent', readings: [ok(r, base - m * 60)]));
  }
  // 36: every rule at HIGH level, alone or with lower alerts
  for (final id in ruleIds) {
    out.add(Scenario('high $id', expectKey: 'risk:$id', alerts: [alert(id, 'high')]));
    out.add(
      Scenario(
        'low + high $id',
        expectKey: 'risk:$id',
        alerts: [alert('leaf_spot', 'low'), alert(id, 'high')],
      ),
    );
    out.add(
      Scenario(
        'medium + high $id',
        expectKey: 'risk:',
        alerts: [alert('botrytis', 'medium'), alert(id, 'high')],
      ),
    );
  }
  // 14: engine sensor_fault (stuck / missing) at medium or high
  for (var v = 0; v < 7; v++) {
    out.add(
      Scenario(
        'sensor_fault medium #$v',
        expectKey: 'risk:sensor_fault',
        alerts: [alert('sensor_fault', 'medium')],
      ),
    );
    out.add(
      Scenario(
        'sensor_fault high #$v',
        expectKey: 'risk:sensor_fault',
        alerts: [alert('sensor_fault', 'high')],
      ),
    );
  }
  // 20: weekly report, Sunday from 6 pm
  for (var m = 0; m < 20; m++) {
    final t = sunday.add(Duration(minutes: m * 17)).millisecondsSinceEpoch ~/ 1000;
    out.add(Scenario('weekly Sunday +${m * 17} min', expectKey: 'weekly:', at: t));
  }
  // 10: the 24 h AI helper found something
  const aiTexts = [
    'மண் 2 நாளாக காய்ந்துள்ளது. இன்று தண்ணீர் ஊற்றவும்.',
    'இரவில் ஈரப்பதம் அதிகம். காற்றோட்டம் கொடுங்கள்.',
    'வெப்பம் 3 மணி நேரம் அதிகமாக இருந்தது. நிழல் கொடுங்கள்.',
    'மழை சென்சார் மாறவில்லை. சரிபார்க்கவும்.',
    'மண் மிக ஈரமாக உள்ளது. தண்ணீர் விட வேண்டாம்.',
    'இலைகளை இன்று சோதிக்கவும்.',
    'Soil has been dry since morning. Water today.',
    'Humidity stayed high all night. Give airflow.',
    'Temperature was very high. Give shade today.',
    'Check the soil sensor wire today.',
  ];
  for (final x in aiTexts) {
    out.add(
      Scenario(
        'ai: ${x.substring(0, 12)}',
        expectKey: 'ai:',
        ai: () => parseAiCheck('ALERT: $x', online: true),
      ),
    );
  }
  return out;
}

List<Scenario> cons() {
  final r = Random(2);
  final out = <Scenario>[];
  // 50: everything normal
  for (var v = 0; v < 50; v++) {
    out.add(
      Scenario('all good #$v', expectKey: null, readings: [for (var i = 3; i > 0; i--) ok(r, base - i * 8)]),
    );
  }
  // 35: one bad blip between good readings
  for (var v = 0; v < 5; v++) {
    for (final (a, s, w) in subsets) {
      out.add(
        Scenario(
          'blip a=$a s=$s rain=$w #$v',
          expectKey: null,
          readings: [
            ok(r, base - 30),
            broken(r, base - 20, air: a, soil: s, rain: w),
            ok(r, base - 10),
          ],
        ),
      );
    }
  }
  // 15: two DIFFERENT sensors bad once each (not the same problem twice in a row)
  for (var i = 0; i < subsets.length; i++) {
    for (var j = 0; j < subsets.length; j++) {
      if (i == j || out.length >= 100) continue;
      final (a1, s1, w1) = subsets[i];
      final (a2, s2, w2) = subsets[j];
      if (out.where((x) => x.name.startsWith('changing')).length >= 15) break;
      out.add(
        Scenario(
          'changing $i->$j',
          expectKey: null,
          readings: [
            broken(r, base - 20, air: a1, soil: s1, rain: w1),
            broken(r, base - 10, air: a2, soil: s2, rain: w2),
          ],
        ),
      );
    }
  }
  // 30: board quiet for less than 10 min (normal Wi-Fi gaps)
  for (var v = 0; v < 30; v++) {
    out.add(Scenario('quiet ${v * 20} s', expectKey: null, readings: [ok(r, base - v * 20)]));
  }
  // 24: medium / low disease risks only
  for (final id in ruleIds) {
    out.add(Scenario('medium $id', expectKey: null, alerts: [alert(id, 'medium')]));
    out.add(Scenario('low $id', expectKey: null, alerts: [alert(id, 'low')]));
  }
  // 20: weekly report time not reached / wrong day
  for (var v = 0; v < 20; v++) {
    final d = v < 10
        ? sunday.subtract(Duration(hours: 1 + v)) // Sunday before 6 pm
        : sunday.add(Duration(days: 1 + (v % 6))); // Mon..Sat
    out.add(Scenario('not weekly time $d', expectKey: null, at: d.millisecondsSinceEpoch ~/ 1000));
  }
  // 10: AI helper says nothing urgent / was offline / empty alert
  const quiet = [
    'OK',
    'ok',
    'OK.',
    'எல்லாம் சரியாக உள்ளது',
    'All fine',
    'ALERT:',
    'ALERT:   ',
    'Nothing urgent today',
  ];
  for (final x in quiet) {
    out.add(Scenario('ai quiet "$x"', expectKey: null, ai: () => parseAiCheck(x, online: true)));
  }
  out.add(
    Scenario(
      'ai offline alert',
      expectKey: null,
      ai: () => parseAiCheck('ALERT: மண் காய்ந்துள்ளது', online: false),
    ),
  );
  out.add(Scenario('ai returns null', expectKey: null, ai: () => null));
  // 16: a real problem, but a call is already on
  for (final id in ruleIds.take(8)) {
    out.add(Scenario('in call, high $id', expectKey: null, alerts: [alert(id, 'high')], inCall: true));
  }
  for (var v = 0; v < 8; v++) {
    out.add(
      Scenario(
        'in call, sensor #$v',
        expectKey: null,
        inCall: true,
        tick: false,
        readings: [broken(r, base - 20, soil: true), broken(r, base - 10, soil: true)],
      ),
    );
  }
  return out;
}

Future<List<CallReason>> run(Scenario s) async {
  final live = StreamController<Reading?>();
  final ai = s.ai;
  final w = CallWatcher(
    latest: live.stream,
    now: () => s.at,
    firstCheck: const Duration(hours: 1),
    snapshot: () async =>
        JarvisData(now: s.at, latest: null, history: const [], alerts: s.alerts, rulesDoc: rulesDoc),
    aiCheck: ai == null ? null : () async => ai(),
  );
  w.inCall = s.inCall;
  final calls = <CallReason>[];
  w.calls.listen(calls.add);
  for (final x in s.readings) {
    live.add(x);
  }
  await Future<void>.delayed(Duration.zero);
  if (s.tick) await w.tick();
  await Future<void>.delayed(Duration.zero);
  w.dispose();
  await live.close();
  return calls;
}

void main() {
  final p = pros(), c = cons();
  test('exactly 200 pros and 200 cons', () {
    expect(p, hasLength(200));
    expect(c, hasLength(200));
  });
  group('PROS: must reach the owner (call or alert)', () {
    for (final s in p) {
      test(s.name, () async {
        final calls = await run(s);
        expect(calls, hasLength(1), reason: 'exactly one alert');
        expect(calls.single.key, startsWith(s.expectKey!));
        // > 60 % rings as a call; rain-only sensor and a single stuck sensor
        // (medium sensor_fault) are 50 %: a notification with its own sound.
        final small =
            s.name.contains('s=false rain=true') && s.name.contains('a=false') ||
            s.name.startsWith('sensor_fault medium');
        expect(calls.single.asCall, !small, reason: 'importance ${calls.single.importance}');
        expect(calls.single.messageTa, startsWith('வணக்கம், நான் மூலிகை நண்பன்'));
        if (s.expectKey != 'weekly:') {
          expect(calls.single.urgent, isTrue, reason: 'serious = quick urgent call');
        }
        if (s.expectKey == 'weekly:') expect(calls.single.askTa, contains('சிறிய குறிப்புகள்'));
      });
    }
  });
  group('CONS: must never ring as a call', () {
    for (final s in c) {
      test(s.name, () async {
        // never rings as a call (a medium risk may notify quietly)
        expect((await run(s)).where((r) => r.asCall), isEmpty);
        if (s.name.startsWith('medium ')) expect(await run(s), hasLength(1), reason: 'medium risk notifies');
      });
    }
  });
}
