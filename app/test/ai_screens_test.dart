import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:smart_agro/src/ai/disease_finder.dart';
import 'package:smart_agro/src/ai/jarvis.dart';
import 'package:smart_agro/src/ai/jarvis_tools.dart';
import 'package:smart_agro/src/ai/llm.dart';
import 'package:smart_agro/src/ai/voice.dart';
import 'package:smart_agro/src/data/plant_hub.dart';
import 'package:smart_agro/src/data/reading.dart';
import 'package:smart_agro/src/data/risk.dart';
import 'package:smart_agro/src/dev/fixtures.dart';
import 'package:smart_agro/src/ui/camera_screen.dart';
import 'package:smart_agro/src/ui/jarvis_screen.dart';
import 'package:smart_agro/src/ui/quick_report.dart';
import 'package:smart_agro/src/ui/theme.dart';

const now = 1767268800;
final rulesJson = File('assets/disease_rules.json').readAsStringSync();
final rulesDoc = jsonDecode(rulesJson) as Map<String, dynamic>;

class FakeVoice extends VoiceIO {
  FakeVoice({this.canListen = true, this.heard = ''});
  final bool canListen;
  final String heard;
  final spoken = <String>[];
  var listens = 0;
  var listeningWhileSpeaking = false;
  var _listening = false;

  @override
  Future<({bool listen, bool speakTamil})> init() async => (listen: canListen, speakTamil: true);

  @override
  Future<void> listen({
    required String localeId,
    required void Function(String, bool) onWords,
    required void Function() onEnd,
  }) async {
    listens++;
    _listening = true;
    if (heard.isNotEmpty && listens == 1) {
      onWords(heard, true);
    }
  }

  @override
  Future<void> stopListening() async => _listening = false;

  @override
  Future<void> speak(String text, {required bool tamil}) async {
    if (_listening) listeningWhileSpeaking = true;
    spoken.add(text);
  }

  @override
  Future<void> stopSpeaking() async {}
}

class FakeBackend extends LlmBackend {
  FakeBackend(this.turns);
  final List<LlmTurn> turns;
  String vision = '{}';
  @override
  Future<LlmTurn> chat(List<Msg> history) async => turns.removeAt(0);
  @override
  Future<String> visionJson(String p, Uint8List j, Map<String, Object?> s) async => vision;
}

class FakePump implements PumpController {
  final requests = <int>[];
  @override
  Future<String> request(int seconds, {String source = 'jarvis'}) async {
    requests.add(seconds);
    return 'id-1';
  }
}

Future<JarvisData> snap() async => JarvisData(
  now: now,
  latest: const Reading(t: now - 4, tempC: 33.4, humidityPct: 81, soilPct: 22, raining: false, pumpOn: false),
  history: const [],
  alerts: const [],
  rulesDoc: rulesDoc,
);

Widget wrap(Widget w) => MaterialApp(
  theme: agroTheme(Brightness.light),
  locale: const Locale('ta'),
  supportedLocales: const [Locale('ta'), Locale('en')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: Scaffold(body: w),
);

void tall(WidgetTester t) {
  t.view.physicalSize = const Size(400 * 2, 900 * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

void main() {
  breakUi();

  testWidgets('AI quick report: Tamil report from tools, speak button', (t) async {
    tall(t);
    final voice = FakeVoice();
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
    showQuickReport(
      ctx,
      () => Jarvis(
        backend: FakeBackend([
          LlmTurn(calls: const [ToolCall('get_sensor_data', {}), ToolCall('get_disease_risks', {})]),
          const LlmTurn(text: 'செடி நலமாக உள்ளது. மண் ஈரப்பதம் 22 சதவீதம், தண்ணீர் தேவை.'),
        ]),
        snapshot: snap,
      ),
      voice,
    );
    await t.pumpAndSettle();
    expect(find.text('செடியின் AI அறிக்கை'), findsOneWidget);
    expect(find.textContaining('22 சதவீதம்'), findsOneWidget);
    await t.tap(find.text('கேட்க'));
    await t.pumpAndSettle();
    expect(voice.spoken.single, contains('22'));
  });

  testWidgets('weekly summary: opened from the report, 7-day history tool, Tamil', (t) async {
    tall(t);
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
    var n = 0;
    showQuickReport(
      ctx,
      () => Jarvis(
        backend: FakeBackend(
          n++ == 0
              ? [const LlmTurn(text: 'செடி நலமாக உள்ளது.')]
              : [
                  LlmTurn(
                    calls: const [
                      ToolCall('get_history', {'metric': 'soil', 'hours': 168}),
                    ],
                  ),
                  const LlmTurn(text: 'இந்த வாரம் செடி நலமாக இருந்தது.'),
                ],
        ),
        snapshot: snap,
      ),
      FakeVoice(),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('இந்த வார சுருக்கம்'));
    await t.pumpAndSettle();
    expect(find.text('இந்த வார சுருக்கம்'), findsOneWidget); // title; no second weekly button
    expect(find.text('இந்த வாரம் செடி நலமாக இருந்தது.'), findsOneWidget);
    expect(find.text('இணையம் இல்லாத பதில்'), findsNothing);
  });

  testWidgets('AI quick report offline: labelled, still from data', (t) async {
    tall(t);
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
    showQuickReport(ctx, () => Jarvis(backend: null, snapshot: snap), FakeVoice());
    await t.pumpAndSettle();
    expect(find.text('இணையம் இல்லாத பதில்'), findsOneWidget);
    expect(find.textContaining('33 டிகிரி'), findsOneWidget);
  });
  testWidgets(
    'voice question -> Jarvis answers from data -> spoken -> mic reopens; mic never open while speaking',
    (t) async {
      tall(t);
      final voice = FakeVoice(heard: 'செடிக்கு தண்ணீர் தேவையா?');
      final jarvis = Jarvis(
        backend: FakeBackend([
          LlmTurn(calls: const [ToolCall('get_sensor_data', {})]),
          const LlmTurn(text: 'மண் 22 சதவீதம் மட்டுமே. தண்ணீர் தேவை.'),
        ]),
        snapshot: snap,
      );
      await t.pumpWidget(
        wrap(JarvisScreen(jarvis: jarvis, voice: voice, pump: FakePump(), pumpResults: const Stream.empty())),
      );
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.mic_none));
      // The voice glow animates while the mic is open again, so step time
      // instead of waiting for the screen to settle.
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('செடிக்கு தண்ணீர் தேவையா?'), findsOneWidget);
      expect(find.text('மண் 22 சதவீதம் மட்டுமே. தண்ணீர் தேவை.'), findsOneWidget);
      expect(voice.spoken, ['மண் 22 சதவீதம் மட்டுமே. தண்ணீர் தேவை.']);
      expect(voice.listeningWhileSpeaking, isFalse);
      expect(voice.listens, 2); // reopened after speaking (conversation mode)
    },
  );

  testWidgets('tap a suggestion offline (no backend) -> offline answer is labelled', (t) async {
    tall(t);
    final voice = FakeVoice(canListen: false);
    await t.pumpWidget(
      wrap(
        JarvisScreen(
          jarvis: Jarvis(backend: null, snapshot: snap),
          voice: voice,
          pump: FakePump(),
          pumpResults: const Stream.empty(),
          online: false,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('குரல் உள்ளீடு இல்லை'), findsOneWidget); // no mic note
    await t.tap(find.text('இப்போது வெப்பநிலை என்ன?'));
    await t.pumpAndSettle();
    expect(find.textContaining('33 டிகிரி'), findsOneWidget);
    expect(find.text('இணையம் இல்லாத பதில்'), findsOneWidget);
  });

  testWidgets('pump: Jarvis asks -> owner confirms -> request sent -> board result spoken', (t) async {
    tall(t);
    final voice = FakeVoice(canListen: false);
    final pump = FakePump();
    final results = StreamController<String?>.broadcast();
    final jarvis = Jarvis(
      backend: FakeBackend([
        LlmTurn(
          calls: const [
            ToolCall('start_pump', {'seconds': 10}),
          ],
        ),
        const LlmTurn(text: 'பம்ப் இயக்க உங்கள் உறுதிப்படுத்தலைக் கேட்டுள்ளேன்.'),
      ]),
      snapshot: snap,
    );
    await t.pumpWidget(
      wrap(JarvisScreen(jarvis: jarvis, voice: voice, pump: pump, pumpResults: results.stream)),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'பம்பை 10 விநாடி இயக்கு');
    await t.testTextInput.receiveAction(TextInputAction.send);
    await t.pumpAndSettle();
    expect(find.text('பம்பை 10 விநாடி இயக்கவா?'), findsOneWidget); // confirm dialog
    expect(pump.requests, isEmpty); // nothing sent before the owner says yes
    await t.tap(find.text('ஆம், இயக்கு'));
    await t.pumpAndSettle();
    expect(pump.requests, [10]);
    results.add('started');
    await t.pumpAndSettle();
    expect(find.text('பலகை: தொடங்கியது'), findsOneWidget);
    expect(voice.spoken.last, 'பலகை: தொடங்கியது');
    await results.close();
  });

  testWidgets('pump: owner says no -> nothing is sent', (t) async {
    tall(t);
    final pump = FakePump();
    final jarvis = Jarvis(
      backend: FakeBackend([
        LlmTurn(
          calls: const [
            ToolCall('start_pump', {'seconds': 15}),
          ],
        ),
        const LlmTurn(text: 'உறுதிப்படுத்தலைக் கேட்டுள்ளேன்.'),
      ]),
      snapshot: snap,
    );
    await t.pumpWidget(
      wrap(
        JarvisScreen(
          jarvis: jarvis,
          voice: FakeVoice(canListen: false),
          pump: pump,
          pumpResults: const Stream.empty(),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'தண்ணீர் ஊற்று');
    await t.testTextInput.receiveAction(TextInputAction.send);
    await t.pumpAndSettle();
    await t.tap(find.text('வேண்டாம்'));
    await t.pumpAndSettle();
    expect(pump.requests, isEmpty);
    expect(find.text('சரி, பம்பை இயக்கவில்லை.'), findsOneWidget);
  });

  group('camera', () {
    Uint8List jpeg({required bool sharp}) {
      final im = img.Image(width: 320, height: 240);
      for (var y = 0; y < 240; y++) {
        for (var x = 0; x < 320; x++) {
          final on = ((x ~/ 8) + (y ~/ 8)).isEven;
          im.setPixelRgb(x, y, sharp ? (on ? 30 : 200) : 60 + x ~/ 8, 140, 50);
        }
      }
      return Uint8List.fromList(img.encodeJpg(im));
    }

    PlantHub hub() => PlantHub(
      repo: FixtureRepo(Fixture.demo, now),
      risk: RiskService(rulesJson),
      rulesJson: rulesJson,
      clock: () => now,
    );

    testWidgets('leaf photo -> possible issue, confidence, cure, spoken in Tamil', (t) async {
      tall(t);
      final b = FakeBackend([])
        ..vision =
            '{"is_tulsi_leaf":true,"image_ok":true,"issue_id":"powdery_mildew","confidence":0.55,"visible_signs_ta":"இலையில் வெள்ளை பொடி போன்ற படலம் தெரிகிறது"}';
      final voice = FakeVoice();
      final h = hub();
      await t.pumpWidget(
        wrap(
          CameraScreen(
            finder: DiseaseFinder(backend: b, rulesDoc: rulesDoc),
            hub: h,
            voice: voice,
            picker: (_) async => jpeg(sharp: true),
          ),
        ),
      );
      await t.tap(find.text('படம் எடு'));
      await t.pumpAndSettle();
      expect(find.textContaining('ஆக இருக்கலாம்'), findsOneWidget);
      expect(find.text('55%'), findsOneWidget);
      expect(find.textContaining('வெள்ளை பொடி'), findsOneWidget);
      expect(voice.spoken.single, contains('நம்பிக்கை 55 சதவீதம்'));
      h.dispose();
    });

    testWidgets('English app: leaf result is fully in English, shown and spoken', (t) async {
      tall(t);
      final b = VisionSpy(
        '{"is_tulsi_leaf":true,"image_ok":true,"issue_id":"powdery_mildew","confidence":0.55,"visible_signs_en":"White powder on the leaf"}',
      );
      final voice = FakeVoice();
      final h = hub();
      await t.pumpWidget(
        MaterialApp(
          theme: agroTheme(Brightness.light),
          locale: const Locale('en'),
          supportedLocales: const [Locale('ta'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: CameraScreen(
              finder: DiseaseFinder(backend: b, rulesDoc: rulesDoc),
              hub: h,
              voice: voice,
              picker: (_) async => jpeg(sharp: true),
            ),
          ),
        ),
      );
      await t.tap(find.text('Take photo'));
      await t.pumpAndSettle();
      final tamil = RegExp(r'[\u0B80-\u0BFF]');
      expect(find.text('White powder on the leaf'), findsOneWidget);
      expect(find.textContaining('- '), findsWidgets); // English cure from the rules
      expect(find.textContaining(tamil), findsNothing);
      expect(voice.spoken.single, startsWith('This may be '));
      expect(voice.spoken.single, isNot(contains(tamil)));
      // The model is asked for English, not Tamil, signs.
      expect(b.prompt, contains('visible_signs_en'));
      expect(b.schema!['required'], contains('visible_signs_en'));
      expect(b.schema!['required'], isNot(contains('visible_signs_ta')));
      h.dispose();
    });

    testWidgets('blurry photo -> retake message, no AI call needed', (t) async {
      tall(t);
      final h = hub();
      await t.pumpWidget(
        wrap(
          CameraScreen(
            finder: DiseaseFinder(backend: FakeBackend([]), rulesDoc: rulesDoc),
            hub: h,
            voice: FakeVoice(),
            picker: (_) async => jpeg(sharp: false),
          ),
        ),
      );
      await t.tap(find.text('படம் எடு'));
      await t.pumpAndSettle();
      expect(find.text('மீண்டும் படம் எடுங்கள்'), findsOneWidget);
      h.dispose();
    });
  });
}

/// Remembers what the camera asked the model for.
class VisionSpy extends FakeBackend {
  VisionSpy(String reply) : super([]) {
    vision = reply;
  }
  String prompt = '';
  Map<String, Object?>? schema;

  @override
  Future<String> visionJson(String prompt, Uint8List jpeg, Map<String, Object?> schema) {
    this.prompt = prompt;
    this.schema = schema;
    return super.visionJson(prompt, jpeg, schema);
  }
}

// break-ui: worst realistic text in the new screens, 320 dp, 200 % font, Tamil, dark.
Widget worstEnv(Widget w) => MaterialApp(
  theme: agroTheme(Brightness.dark),
  locale: const Locale('ta'),
  supportedLocales: const [Locale('ta'), Locale('en')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  builder: (c, child) => MediaQuery(
    data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(2.0)),
    child: child!,
  ),
  home: Scaffold(body: w),
);

void smallPhone(WidgetTester t) {
  t.view.physicalSize = const Size(320 * 2, 640 * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

const longTamil =
    'துளசி செடியின் இலைகளில் மஞ்சள் நிறத் திட்டுகளும், அடிப்பகுதியில் சாம்பல் நிறப் படலமும் தெரிகின்றன, இரவில் ஈரப்பதம் அதிகமாக உள்ளது, இதற்கு என்ன செய்ய வேண்டும் என்று விரிவாகச் சொல்லுங்கள்';

void breakUi() {
  testWidgets('break-ui: Jarvis long question + long answer @320dp 200% ta dark', (t) async {
    smallPhone(t);
    final jarvis = Jarvis(
      backend: FakeBackend([const LlmTurn(text: longTamil)]),
      snapshot: snap,
    );
    await t.pumpWidget(
      worstEnv(
        JarvisScreen(
          jarvis: jarvis,
          voice: FakeVoice(canListen: false),
          pump: FakePump(),
          pumpResults: const Stream.empty(),
          online: false,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.enterText(find.byType(TextField), longTamil);
    await t.testTextInput.receiveAction(TextInputAction.send);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text(longTamil), findsWidgets); // answer shown (list builds what is visible)
    await t.drag(find.byType(ListView), const Offset(0, 2000)); // scroll to the question
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text(longTamil), findsWidgets);
  });

  testWidgets('break-ui: camera long result @320dp 200% ta dark', (t) async {
    smallPhone(t);
    final b = FakeBackend([])
      ..vision =
          '{"is_tulsi_leaf":true,"image_ok":true,"issue_id":"spider_mites_thrips","confidence":0.93,"visible_signs_ta":"$longTamil"}';
    final h = PlantHub(
      repo: FixtureRepo(Fixture.worst, now),
      risk: RiskService(rulesJson),
      rulesJson: rulesJson,
      clock: () => now,
    );
    await t.pumpWidget(
      worstEnv(
        CameraScreen(
          finder: DiseaseFinder(backend: b, rulesDoc: rulesDoc),
          hub: h,
          voice: FakeVoice(),
          picker: (_) async {
            final im = img.Image(width: 320, height: 240);
            for (var y = 0; y < 240; y++) {
              for (var x = 0; x < 320; x++) {
                final on = ((x ~/ 8) + (y ~/ 8)).isEven;
                im.setPixelRgb(x, y, on ? 30 : 200, 140, 50);
              }
            }
            return Uint8List.fromList(img.encodeJpg(im));
          },
        ),
      ),
    );
    await t.tap(find.text('படம் எடு'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    final pct = find.textContaining(RegExp(r'^\d+%$'), skipOffstage: false);
    expect(pct, findsOneWidget);
    final v = int.parse((t.widget<Text>(pct).data!).replaceAll('%', ''));
    expect(v, lessThanOrEqualTo(95)); // never shown as 100 % sure
    h.dispose();
  });
}
