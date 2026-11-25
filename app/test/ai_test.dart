import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:smart_agro/src/ai/disease_finder.dart';
import 'package:smart_agro/src/ai/jarvis.dart';
import 'package:smart_agro/src/ai/jarvis_tools.dart';
import 'package:smart_agro/src/ai/llm.dart';
import 'package:smart_agro/src/ai/number_guard.dart';
import 'package:smart_agro/src/ai/offline_jarvis.dart';
import 'package:smart_agro/src/data/reading.dart';
import 'package:smart_agro/src/data/risk.dart';

const now = 1767268800;
final rulesJson = File('assets/disease_rules.json').readAsStringSync();
final rulesDoc = jsonDecode(rulesJson) as Map<String, dynamic>;

List<Reading> day({double soil = 22}) => [
  for (var m = 24 * 60; m > 0; m -= 5)
    Reading(
      t: now - m * 60,
      tempC: 30 + (m % 60) / 20,
      humidityPct: 70 + (m % 30) / 3,
      soilPct: soil,
      raining: false,
    ),
];

JarvisData data({Reading? latest, List<Reading>? history, List<RiskAlert> alerts = const []}) => JarvisData(
  now: now,
  latest: latest,
  history: history ?? day(),
  alerts: alerts,
  rulesDoc: rulesDoc,
  pumpResult: 'done',
);

const live = Reading(t: now - 4, tempC: 33.4, humidityPct: 81, soilPct: 22, raining: false, pumpOn: false);

/// Scripted Gemini: returns the queued turns in order, records what it saw.
class FakeBackend extends LlmBackend {
  FakeBackend(this.turns);
  final List<Object> turns; // LlmTurn or Exception
  final seen = <List<Msg>>[];
  String vision = '{}';

  @override
  Future<LlmTurn> chat(List<Msg> history) async {
    seen.add(List.of(history));
    final t = turns.removeAt(0);
    if (t is Exception) throw t;
    return t as LlmTurn;
  }

  @override
  Future<String> visionJson(String prompt, Uint8List jpeg, Map<String, Object?> schema) async => vision;
}

LlmTurn call(String name, [Map<String, Object?> args = const {}]) => LlmTurn(calls: [ToolCall(name, args)]);
LlmTurn say(String text) => LlmTurn(text: text);

Uint8List sharpJpeg() {
  final im = img.Image(width: 320, height: 240);
  for (var y = 0; y < 240; y++) {
    for (var x = 0; x < 320; x++) {
      final on = ((x ~/ 8) + (y ~/ 8)).isEven; // leaf-vein-like hard edges
      im.setPixelRgb(x, y, on ? 30 : 200, on ? 120 : 220, 40);
    }
  }
  return Uint8List.fromList(img.encodeJpg(im, quality: 90));
}

Uint8List blurryJpeg() {
  final im = img.Image(width: 320, height: 240);
  for (var y = 0; y < 240; y++) {
    for (var x = 0; x < 320; x++) {
      im.setPixelRgb(x, y, 60 + x ~/ 8, 140, 60); // smooth gradient, no edges
    }
  }
  return Uint8List.fromList(img.encodeJpg(im, quality: 90));
}

void main() {
  rotationTests();
  group('shared Jarvis files', () {
    test('app assets are identical to shared/jarvis', () {
      expect(
        File('assets/jarvis_prompt.md').readAsStringSync(),
        File('../shared/jarvis/system_prompt.md').readAsStringSync(),
      );
      expect(
        File('assets/jarvis_tools.json').readAsStringSync(),
        File('../shared/jarvis/tools.json').readAsStringSync(),
      );
    });
  });

  group('tools', () {
    test('sensor data: real values, soil state, 24 h summary', () {
      final r = JarvisTools(data(latest: live)).sensorData();
      expect(r['available'], isTrue);
      expect(r['temperature_c'], 33.4);
      expect(r['soil_moisture_pct'], 22.0);
      expect(r['soil_state'], 'dry'); // engine: dry <= 30
      expect(r['raining_now'], isFalse);
      expect((r['last_24h_soil_moisture_pct'] as Map)['max'], 22.0);
    });

    test('stale board: says so and hides the pump state', () {
      final r = JarvisTools(data(latest: const Reading(t: now - 3 * 3600, tempC: 29, pumpOn: true)))
          .sensorData();
      expect(r['data_is_stale'], isTrue);
      expect(r['pump_on'], isNull);
      expect(r['data_age_hours'], 3);
    });

    test('no data at all: honest, no numbers', () {
      final r = JarvisTools(data(history: const [])).sensorData();
      expect(r['available'], isFalse);
      expect(unsupportedNumbers('${r['reason']}', const []), isEmpty);
    });

    test('disease info by Tamil symptom and by name', () {
      final t = JarvisTools(data(latest: live));
      final y = t.diseaseInfo('இலை ஏன் மஞ்சளாக உள்ளது');
      expect(y['found'], isTrue);
      expect([for (final m in y['matches'] as List) m['id']], contains('downy_mildew'));
      final w = t.diseaseInfo('white powder');
      expect((w['matches'] as List).first['id'], 'powdery_mildew');
      expect(t.diseaseInfo('xyz')['found'], isFalse);
    });

    test('history summary and trend', () {
      final h = JarvisTools(data(latest: live)).history('temperature', 24);
      expect(h['readings'], greaterThan(200));
      expect(h['max'], greaterThanOrEqualTo(h['min'] as num));
      expect(JarvisTools(data()).history('rain', 500)['hours'], 168); // clamped
    });

    test('start_pump: clamps to 20 s, only asks for confirmation', () {
      final t = JarvisTools(data(latest: live));
      final r = t.startPump(60);
      expect(r['status'], 'waiting_for_owner_confirmation');
      expect(t.sideEffect!.pumpSeconds, 20);
      final t2 = JarvisTools(data());
      expect(t2.startPump(0)['status'], 'refused');
      expect(t2.sideEffect, isNull);
    });

    test('market and forecast say not available (no made-up prices)', () {
      final t = JarvisTools(data());
      expect(t.call('get_market_advice', {})['available'], isFalse);
      expect(t.call('get_forecast', {})['available'], isFalse);
    });
  });

  group('number guard', () {
    test('rounding by 1 is fine, invented numbers are caught', () {
      final facts = [
        {'temperature_c': 33.4, 'soil_moisture_pct': 22.0},
      ];
      expect(unsupportedNumbers('வெப்பநிலை சுமார் 33 டிகிரி, மண் 22 சதவீதம்.', facts), isEmpty);
      expect(unsupportedNumbers('விலை கிலோவுக்கு 120 ரூபாய்.', facts), [120]);
      // "last 24 hours" comes from the field name last_24h_* (real 200-question run finding)
      expect(
        unsupportedNumbers('In the last 24 hours the maximum was 36 degrees.', [
          {
            'last_24h_temperature_c': {'max': 35.8},
          },
        ]),
        isEmpty,
      );
      expect(
        unsupportedNumbers('It was 55 degrees.', [
          {
            'last_24h_temperature_c': {'max': 35.8},
          },
        ]),
        [55],
      );
      expect(unsupportedNumbers('2 அபாயங்கள் உள்ளன.', facts), isEmpty); // small count
    });
  });

  group('Jarvis loop', () {
    test('calls a tool, then answers with numbers from the data', () async {
      final b = FakeBackend([call('get_sensor_data'), say('மண் 22 சதவீதம் மட்டுமே. தண்ணீர் தேவை.')]);
      final j = Jarvis(
        backend: b,
        snapshot: () async => data(latest: live),
      );
      final r = await j.ask('செடிக்கு தண்ணீர் தேவையா?');
      expect(r.online, isTrue);
      expect(r.tools, ['get_sensor_data']);
      expect(r.text, contains('22'));
      // the model saw the real tool result
      final toolMsg = b.seen[1].last;
      expect(toolMsg.role, 'tool');
      expect(toolMsg.results.single.$2['soil_moisture_pct'], 22.0);
    });

    test('invented number -> asked again once -> fixed answer', () async {
      final b = FakeBackend([
        call('get_sensor_data'),
        say('வெப்பநிலை 41 டிகிரி.'), // wrong
        say('வெப்பநிலை சுமார் 33 டிகிரி.'),
      ]);
      final r = await Jarvis(
        backend: b,
        snapshot: () async => data(latest: live),
      ).ask('வெப்பநிலை?');
      expect(r.online, isTrue);
      expect(r.text, contains('33'));
      expect(b.seen.last.last.text, contains('41')); // the correction named the bad number
    });

    test('number written as words -> asked to use digits', () async {
      final b = FakeBackend([
        call('get_sensor_data'),
        say('வெப்பநிலை முப்பத்து மூன்று டிகிரி.'),
        say('வெப்பநிலை 33 டிகிரி.'),
      ]);
      final r = await Jarvis(
        backend: b,
        snapshot: () async => data(latest: live),
      ).ask('வெப்பநிலை?');
      expect(r.online, isTrue);
      expect(r.text, 'வெப்பநிலை 33 டிகிரி.');
      expect(hasNumberWords('முப்பத்து மூன்று'), isTrue);
      expect(hasNumberWords('மண் 22 சதவீதம்'), isFalse);
    });

    test('still inventing after the correction -> offline answer from data', () async {
      final b = FakeBackend([call('get_sensor_data'), say('41 டிகிரி'), say('42 டிகிரி')]);
      final r = await Jarvis(
        backend: b,
        snapshot: () async => data(latest: live),
      ).ask('வெப்பநிலை என்ன?');
      expect(r.online, isFalse);
      expect(r.text, contains('33'));
    });

    test('no internet / 403 -> offline answer, conversation continues', () async {
      final b = FakeBackend([Exception('403 App Check'), call('get_sensor_data'), say('மண் 22 சதவீதம்.')]);
      final j = Jarvis(
        backend: b,
        snapshot: () async => data(latest: live),
      );
      final r1 = await j.ask('செடிக்கு தண்ணீர் தேவையா?');
      expect(r1.online, isFalse);
      expect(r1.text, contains('22'));
      final r2 = await j.ask('மண் எப்படி?');
      expect(r2.online, isTrue);
      // multi-turn: the 2nd request included the 1st question and answer
      expect(b.seen.last.first.text, 'செடிக்கு தண்ணீர் தேவையா?');
    });

    test('follow-up keeps context (history sent to the model)', () async {
      final b = FakeBackend([
        call('get_disease_info', {'query': 'மஞ்சள்'}),
        say('அடிச்சாம்பல் நோய் வாய்ப்பு உள்ளது.'),
        say('இரவில் காற்றோட்டம் கொடுங்கள்.'),
      ]);
      final j = Jarvis(
        backend: b,
        snapshot: () async => data(latest: live),
      );
      await j.ask('இலை ஏன் மஞ்சளாக உள்ளது?');
      await j.ask('அதை எப்படி சரி செய்வது?');
      final last = b.seen.last;
      expect(last.where((m) => m.role == 'tool'), isNotEmpty);
      expect(last.last.text, 'அதை எப்படி சரி செய்வது?');
    });

    test('start_pump -> reply carries seconds for the confirm dialog', () async {
      final b = FakeBackend([
        call('start_pump', {'seconds': 10}),
        say('உறுதிப்படுத்தலைக் கேட்டுள்ளேன்.'),
      ]);
      final r = await Jarvis(
        backend: b,
        snapshot: () async => data(latest: live),
      ).ask('பம்பை 10 விநாடி இயக்கு');
      expect(r.pumpSeconds, 10);
    });
  });

  group('offline Jarvis', () {
    test('Tamil water question uses real soil value', () {
      final t = offlineAnswer('செடிக்கு தண்ணீர் தேவையா?', JarvisTools(data(latest: live)));
      expect(t, contains('22'));
      expect(t, contains('தண்ணீர் தேவை'));
    });
    test('English question gets English answer', () {
      final t = offlineAnswer('Is it raining?', JarvisTools(data(latest: live)));
      expect(t, 'It is not raining now.');
    });
    test('no data: tells what to check, no numbers', () {
      final t = offlineAnswer('வெப்பநிலை?', JarvisTools(data(history: const [])));
      expect(t, contains('வைஃபை'));
      expect(numbersIn(t), isEmpty);
    });
  });

  group('disease finder', () {
    final alerts = [
      const RiskAlert(
        id: 'downy_mildew',
        level: 'medium',
        nameEn: 'Downy mildew',
        nameTa: 'அடிச்சாம்பல் நோய்',
        adviceTa: 'x',
        inspectOnly: true,
      ),
    ];

    test('sharpness tells sharp from blurry', () {
      expect(sharpness(sharpJpeg())!, greaterThan(blurLimit));
      expect(sharpness(blurryJpeg())!, lessThan(blurLimit));
      expect(sharpness(Uint8List.fromList([1, 2, 3])), isNull);
    });

    test('blurry photo -> retake, AI not called', () async {
      final b = FakeBackend([]);
      b.vision = '{"is_tulsi_leaf":true}';
      final r = await DiseaseFinder(backend: b, rulesDoc: rulesDoc).analyze(blurryJpeg(), data(latest: live));
      expect(r.status, 'retake');
    });

    test('possible issue + sensors agree -> fused confidence, cure from rules', () async {
      final b = FakeBackend([]);
      b.vision = '```json {"is_tulsi_leaf":true,"image_ok":true,"issue_id":"downy_mildew","confidence":0.6,"visible_signs_ta":"இலையில் மஞ்சள் திட்டுகள்"} ```';
      final r = await DiseaseFinder(
        backend: b,
        rulesDoc: rulesDoc,
      ).analyze(sharpJpeg(), data(latest: live, alerts: alerts));
      expect(r.status, 'possible');
      expect(r.nameTa, 'அடிச்சாம்பல் நோய்');
      expect(r.percent, 70); // 0.6 + 0.1 for medium sensor risk
      expect(r.sensorLevel, 'medium');
      expect(r.adviceTa, contains('காற்றோட்டம்')); // from rules, not the model
      expect(r.cureEn, isNotEmpty);
    });

    test('model answers outside the list / not tulsi / bad json', () {
      final f = DiseaseFinder(backend: null, rulesDoc: rulesDoc);
      final d = data(latest: live);
      expect(
        f
            .parse(
              '{"is_tulsi_leaf":true,"image_ok":true,"issue_id":"cancer","confidence":0.9,"visible_signs_ta":""}',
              d,
            )
            .status,
        'unknown',
      );
      expect(
        f
            .parse(
              '{"is_tulsi_leaf":false,"image_ok":true,"issue_id":"x","confidence":1,"visible_signs_ta":""}',
              d,
            )
            .status,
        'not_tulsi',
      );
      expect(
        f.parse('{"image_ok":false,"retake_reason_ta":"இருட்டாக உள்ளது"}', d).retakeReason,
        'இருட்டாக உள்ளது',
      );
      expect(f.parse('not json', d).status, 'unknown');
      expect(
        f
            .parse(
              '{"is_tulsi_leaf":true,"image_ok":true,"issue_id":"healthy","confidence":2,"visible_signs_ta":"ok"}',
              d,
            )
            .confidence,
        1.0,
      );
    });

    test('no AI backend -> offline status (sensor tab still works)', () async {
      final r = await DiseaseFinder(
        backend: null,
        rulesDoc: rulesDoc,
      ).analyze(sharpJpeg(), data(latest: live));
      expect(r.status, 'offline');
    });
  });
}

void rotationTests() {
  group('model rotation', () {
    test('busy model is skipped for 5 min, then tried again', () async {
      var now = DateTime(2026, 11, 25, 2);
      final r = ModelRotation(['a', 'b', 'c'], clock: () => now);
      final tried = <String>[];
      final out = await r.run((m) async {
        tried.add(m);
        if (m == 'a') throw Exception('503');
        return m;
      });
      expect(out, 'b');
      expect(tried, ['a', 'b']);
      expect(r.order(), ['b', 'c', 'a']); // a cooling down, tried last
      now = now.add(const Duration(minutes: 6));
      expect(r.order(), ['b', 'a', 'c']); // a is back, but the model that works stays first
    });
    test('app start probe picks the first model that answers and sticks with it', () async {
      final active = <String>[];
      final r = ModelRotation(['lite', 'flash', 'hydrogen'], onActive: active.add);
      final got = await r.probe((m) async {
        if (m == 'lite') throw Exception('503 busy');
        return 'OK';
      });
      expect(got, 'flash');
      expect(r.order().first, 'flash'); // preferred first
      expect(r.order().last, 'lite'); // cooling down
      expect(active, ['flash']);
      expect(await ModelRotation(['a']).probe((m) async => throw Exception('x')), isNull);
    });

    test('all fail -> error, so Jarvis falls back to offline', () async {
      final r = ModelRotation(['a', 'b']);
      expect(() => r.run<String>((m) async => throw Exception('busy')), throwsException);
    });
  });
  test('Tamil app: speech written in English letters is still answered in Tamil', () async {
    final seen = <String>[];
    final j = Jarvis(
      backend: _Spy(seen),
      snapshot: () async =>
          JarvisData(now: now, latest: null, history: const [], alerts: const [], rulesDoc: rulesDoc),
    );
    await j.ask('chedikku thanneer thevaiya', tamil: true);
    expect(seen.last, contains('[Reply in Tamil]'));
    await j.ask('Is my plant okay?', tamil: false);
    expect(seen.last, contains('[Reply in English]'));
    await j.ask('செடிக்கு தண்ணீர் தேவையா?', tamil: true);
    expect(seen.last, isNot(contains('[Reply in')));
  });
}

class _Spy extends LlmBackend {
  _Spy(this.seen);
  final List<String> seen;
  @override
  Future<LlmTurn> chat(List<Msg> history) async {
    seen.add(history.lastWhere((m) => m.role == 'user').text ?? '');
    return const LlmTurn(text: 'சரி');
  }

  @override
  Future<String> visionJson(String p, Uint8List j, Map<String, Object?> s) async => '{}';
}
