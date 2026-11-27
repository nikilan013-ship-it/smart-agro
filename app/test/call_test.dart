import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_agro/src/ai/call_watcher.dart';
import 'package:smart_agro/src/ai/jarvis.dart';
import 'package:smart_agro/src/ai/jarvis_tools.dart';
import 'package:smart_agro/src/ai/llm.dart';
import 'package:smart_agro/src/data/reading.dart';
import 'package:smart_agro/src/data/risk.dart';
import 'package:smart_agro/src/ui/call_screen.dart';

import 'ai_screens_test.dart' show FakeBackend, FakePump, FakeVoice, now, rulesDoc, snap, wrap;

const good = Reading(t: now, tempC: 30, humidityPct: 70, soilPct: 40, raining: false, pumpOn: false);
const badSoil = Reading(
  t: now,
  tempC: 30,
  humidityPct: 70,
  raining: false,
  pumpOn: false,
); // soil out of range

const highRisk = RiskAlert(
  id: 'root_rot',
  level: 'high',
  nameEn: 'Root rot',
  nameTa: 'வேர் அழுகல்',
  adviceTa: 'தண்ணீரைக் குறைக்கவும்.',
  inspectOnly: false,
);

CallWatcher watcher(
  StreamController<Reading?> live, {
  List<RiskAlert> alerts = const [],
  int Function()? clock,
}) => CallWatcher(
  latest: live.stream,
  now: clock ?? () => now,
  firstCheck: const Duration(hours: 1), // tests call checkRisks() themselves
  snapshot: () async =>
      JarvisData(now: now, latest: good, history: const [], alerts: alerts, rulesDoc: rulesDoc),
);

void main() {
  group('CallWatcher (proactive Jarvis)', () {
    test('soil sensor bad in 2 readings in a row -> one call, then cooldown', () async {
      final live = StreamController<Reading?>();
      var t = now;
      final w = watcher(live, clock: () => t);
      final calls = <CallReason>[];
      w.calls.listen(calls.add);
      live.add(badSoil);
      await pumpEvents();
      expect(calls, isEmpty, reason: 'one bad reading could be a blip');
      live.add(badSoil);
      await pumpEvents();
      expect(calls.single.key, 'sensor:soil moisture');
      expect(calls.single.messageTa, contains('மண் ஈரம்'));
      live
        ..add(badSoil)
        ..add(badSoil);
      await pumpEvents();
      expect(calls, hasLength(1), reason: 'same reason not again within 30 min');
      t += 1801;
      live.add(badSoil);
      await pumpEvents();
      expect(calls, hasLength(2));
      w.dispose();
    });

    test('bad then good reading -> no call', () async {
      final live = StreamController<Reading?>();
      final w = watcher(live);
      final calls = <CallReason>[];
      w.calls.listen(calls.add);
      live
        ..add(badSoil)
        ..add(good)
        ..add(badSoil);
      await pumpEvents();
      expect(calls, isEmpty);
      w.dispose();
    });

    test('high risk alert -> call with Tamil advice; no call during a call', () async {
      final w = watcher(StreamController<Reading?>(), alerts: const [highRisk]);
      final calls = <CallReason>[];
      w.calls.listen(calls.add);
      w.inCall = true;
      await w.tick();
      await pumpEvents();
      expect(calls, isEmpty);
      w.inCall = false;
      await w.tick();
      await pumpEvents();
      expect(calls.single.key, 'risk:root_rot');
      expect(calls.single.messageTa, contains('வேர் அழுகல்'));
      expect(calls.single.messageTa, contains('அபாய எச்சரிக்கை'), reason: 'risk alert, not a diagnosis');
      w.dispose();
    });

    test('medium disease risk notifies, does not ring', () async {
      final w = watcher(
        StreamController<Reading?>(),
        alerts: const [
          RiskAlert(
            id: 'leaf_spot',
            level: 'medium',
            nameEn: 'Leaf spot',
            nameTa: 'இலைப்புள்ளி',
            adviceTa: '',
            inspectOnly: true,
          ),
        ],
      );
      final calls = <CallReason>[];
      w.calls.listen(calls.add);
      await w.tick();
      await pumpEvents();
      expect(calls.single.asCall, isFalse); // a notification with its own sound, not a call
      w.dispose();
    });
  });

  group('Jarvis call screen', () {
    void phone(WidgetTester t, {double w = 400, double h = 860, double text = 1}) {
      t.view.physicalSize = Size(w * 2, h * 2);
      t.view.devicePixelRatio = 2;
      t.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    }

    Future<String?> open(WidgetTester t, Widget screen) async {
      String? result;
      late BuildContext ctx;
      await t.pumpWidget(
        wrap(
          Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox();
            },
          ),
        ),
      );
      unawaited(
        Navigator.of(ctx).push<String>(MaterialPageRoute(builder: (_) => screen)).then((r) => result = r),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      return result;
    }

    testWidgets('rings, answer -> Jarvis says the real reason, listens, answers from tools, end', (t) async {
      phone(t);
      final voice = FakeVoice(heard: 'அதை எப்படி சரி செய்வது?');
      final jarvis = Jarvis(
        backend: FakeBackend([
          LlmTurn(calls: const [ToolCall('get_sensor_data', {})]),
          const LlmTurn(text: 'மண் சென்சார் இணைப்பைச் சரிபார்க்கவும்.'),
        ]),
        snapshot: snap,
      );
      final reason = CallReason.sensor(['மண் ஈரம்'], ['soil moisture']);
      await open(
        t,
        JarvisCallScreen(
          reason: reason,
          jarvis: jarvis,
          voice: voice,
          pump: FakePump(),
          pumpResults: const Stream.empty(),
        ),
      );
      expect(find.text('மூலிகை நண்பன்'), findsOneWidget);
      expect(find.text('அழைக்கிறது…'), findsOneWidget);
      expect(find.text('சென்சார் கோளாறு'), findsOneWidget);
      expect(voice.spoken.first, 'அவசரம்: மூலிகை நண்பன் அழைக்கிறது'); // urgent ring
      await t.tap(find.text('ஏற்க'));
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(voice.spoken, contains(reason.messageTa));
      expect(voice.spoken.last, 'மண் சென்சார் இணைப்பைச் சரிபார்க்கவும்.');
      expect(voice.listeningWhileSpeaking, isFalse);
      expect(
        jarvis.history.first.text,
        contains('Sensor problem'),
        reason: 'follow-ups know why Jarvis called',
      );
      expect(find.text('ஏற்க'), findsNothing);
      await t.tap(find.text('முடி'));
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(find.byType(JarvisCallScreen), findsNothing);
    });

    testWidgets('swipe up on green answers, live timer runs, mute stops listening, swipe up on red declines', (t) async {
      phone(t);
      final voice = FakeVoice(heard: 'சரி');
      final jarvis = Jarvis(backend: FakeBackend([const LlmTurn(text: 'சரி, நன்றி.')]), snapshot: snap);
      final reason = CallReason.sensor(['மண் ஈரம்'], ['soil moisture']);
      Widget screen() => JarvisCallScreen(reason: reason, jarvis: jarvis, voice: voice, pump: FakePump(), pumpResults: const Stream.empty());
      await open(t, screen());
      expect(find.text('மேலே தள்ளுங்கள்'), findsOneWidget);
      expect(find.byIcon(Icons.call), findsOneWidget, reason: 'one answer button, no duplicates');
      // a short drag snaps back and does not answer
      await t.drag(find.byIcon(Icons.call), const Offset(0, -20));
      await t.pump(const Duration(milliseconds: 200));
      expect(find.text('ஏற்க'), findsOneWidget);
      // a full swipe up answers
      await t.drag(find.byIcon(Icons.call), const Offset(0, -200));
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 250));
      }
      expect(find.text('ஏற்க'), findsNothing);
      expect(find.textContaining('00:0'), findsWidgets); // live call timer
      // mute: mic off, friend stops listening
      await t.tap(find.text('மைக் ஆஃப்'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('மைக் அணைக்கப்பட்டது'), findsOneWidget);
      expect(find.text('மைக் ஆன்'), findsOneWidget);
      await t.tap(find.text('முடி'));
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      // a new call: swipe up on red declines
      await open(t, screen());
      await t.drag(find.byIcon(Icons.call_end), const Offset(0, -200));
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(find.byType(JarvisCallScreen), findsNothing);
    });

    testWidgets('mic not ready when the call starts (phone locked) -> set up again on answer; buttons never dead', (t) async {
      phone(t);
      final voice = _LateMicVoice();
      final jarvis = Jarvis(backend: FakeBackend([const LlmTurn(text: 'சரி.')]), snapshot: snap);
      await open(t, JarvisCallScreen(reason: CallReason.test, jarvis: jarvis, voice: voice, pump: FakePump(), pumpResults: const Stream.empty()));
      voice.ready = true; // user unlocked and answered: the app is in front now
      await t.tap(find.text('ஏற்க'));
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 250));
      }
      expect(voice.inits, greaterThanOrEqualTo(2), reason: 'mic set up again on answer');
      expect(voice.listens, greaterThan(0), reason: 'the call listens after answering');
      // mute and talk both respond
      await t.tap(find.text('மைக் ஆஃப்'));
      await t.pump(const Duration(milliseconds: 200));
      expect(find.text('மைக் ஆன்'), findsOneWidget);
      await t.tap(find.text('மைக் ஆன்'));
      await t.pump(const Duration(milliseconds: 200));
      expect(find.text('மைக் ஆஃப்'), findsOneWidget);
      await t.tap(find.text('முடி'));
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
    });

    testWidgets('mic never allowed -> Talk explains how to allow it (not a dead button)', (t) async {
      phone(t);
      final voice = FakeVoice(canListen: false);
      final jarvis = Jarvis(backend: FakeBackend([const LlmTurn(text: 'சரி.')]), snapshot: snap);
      await open(t, JarvisCallScreen(reason: CallReason.test, jarvis: jarvis, voice: voice, pump: FakePump(), pumpResults: const Stream.empty()));
      await t.tap(find.text('ஏற்க'));
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 250));
      }
      await t.tap(find.byIcon(Icons.mic_none));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('மைக் அனுமதி இல்லை'), findsOneWidget);
      await t.tap(find.text('முடி'));
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
    });

    testWidgets('weekly report call: intro, then Jarvis report from 7-day tools', (t) async {
      phone(t);
      final voice = FakeVoice();
      final jarvis = Jarvis(
        backend: FakeBackend([
          LlmTurn(
            calls: const [
              ToolCall('get_history', {'metric': 'soil', 'hours': 168}),
            ],
          ),
          const LlmTurn(text: 'இந்த வாரம் மண் ஈரம் சரியாக இருந்தது. ஒரு சிறிய குறிப்பு: இலைகளைப் பாருங்கள்.'),
        ]),
        snapshot: snap,
      );
      final reason = CallReason.weekly('2026-W48');
      await open(
        t,
        JarvisCallScreen(
          reason: reason,
          jarvis: jarvis,
          voice: voice,
          pump: FakePump(),
          pumpResults: const Stream.empty(),
        ),
      );
      expect(voice.spoken.first, 'மூலிகை நண்பன் அழைக்கிறது'); // calm ring, not urgent
      expect(find.text('வார அறிக்கை'), findsOneWidget);
      await t.tap(find.text('ஏற்க'));
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(voice.spoken, contains(reason.messageTa));
      expect(
        voice.spoken,
        contains('இந்த வாரம் மண் ஈரம் சரியாக இருந்தது. ஒரு சிறிய குறிப்பு: இலைகளைப் பாருங்கள்.'),
      );
      await t.tap(find.text('முடி'));
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
    });

    testWidgets('not answered -> missed after the ring time', (t) async {
      phone(t);
      String? result;
      late BuildContext ctx;
      await t.pumpWidget(
        wrap(
          Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox();
            },
          ),
        ),
      );
      unawaited(
        Navigator.of(ctx)
            .push<String>(
              MaterialPageRoute(
                builder: (_) => JarvisCallScreen(
                  reason: CallReason.test,
                  jarvis: Jarvis(backend: null, snapshot: snap),
                  voice: FakeVoice(),
                  pump: FakePump(),
                  pumpResults: const Stream.empty(),
                  ringFor: const Duration(seconds: 3),
                ),
              ),
            )
            .then((r) => result = r),
      );
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 250));
      }
      expect(result, 'missed');
    });

    testWidgets('decline closes the call', (t) async {
      phone(t);
      await open(
        t,
        JarvisCallScreen(
          reason: CallReason.test,
          jarvis: Jarvis(backend: null, snapshot: snap),
          voice: FakeVoice(),
          pump: FakePump(),
          pumpResults: const Stream.empty(),
        ),
      );
      await t.tap(find.text('நிராகரி'));
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(find.byType(JarvisCallScreen), findsNothing);
    });

    testWidgets('break-ui: 320 dp, 200 % Tamil text, long reason: no overflow', (t) async {
      phone(t, w: 320, h: 640, text: 2);
      await open(
        t,
        JarvisCallScreen(
          reason: CallReason.risk(
            const RiskAlert(
              id: 'spider_mites_thrips',
              level: 'high',
              nameEn: 'Spider mites and thrips',
              nameTa: 'சிலந்திப் பேன் மற்றும் இலைப்பேன் தாக்குதல்',
              adviceTa: 'இலையின் அடியில் வேப்ப எண்ணெய் கரைசல் தெளிக்கவும்.',
              inspectOnly: true,
            ),
          ),
          jarvis: Jarvis(backend: null, snapshot: snap),
          voice: FakeVoice(),
          pump: FakePump(),
          pumpResults: const Stream.empty(),
        ),
      );
      expect(t.takeException(), isNull);
      await t.tap(find.text('ஏற்க'));
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(t.takeException(), isNull);
      await t.tap(find.text('முடி'));
      await t.pump(const Duration(milliseconds: 400));
    });
  });
}

Future<void> pumpEvents() => Future<void>.delayed(Duration.zero);

/// Mic is not available until the app comes to the front (like a locked phone).
class _LateMicVoice extends FakeVoice {
  _LateMicVoice() : super(heard: '');
  bool ready = false;
  int inits = 0;
  @override
  Future<({bool listen, bool speakTamil})> init() async {
    inits++;
    return (listen: ready, speakTamil: true);
  }
}
