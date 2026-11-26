// DEV ONLY: the real app screens with a scripted, offline assistant, for
// screenshots, posters and the walkthrough video. No Firebase, no Gemini.
// Build:  flutter build web --profile --dart-define=FIXTURE=showcase
// main.dart never builds this in release mode.
import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../ai/ai_kit.dart';
import '../ai/disease_finder.dart';
import '../ai/jarvis.dart';
import '../ai/llm.dart';
import '../ai/voice.dart';
import '../data/plant_hub.dart';
import '../data/risk.dart';
import '../ui/shell.dart';
import '../ui/theme.dart';
import 'fixtures.dart';

/// Answers like the real assistant would, but scripted: it always calls the
/// tool first and builds the sentence from the tool's real (demo) numbers.
class ShowcaseBackend extends LlmBackend {
  ShowcaseBackend() {
    active.value = 'gemini-3.5-flash-lite';
  }

  @override
  Future<LlmTurn> chat(List<Msg> history) async {
    await Future<void>.delayed(const Duration(milliseconds: 900)); // feels like a real answer
    final last = history.last;
    if (last.role == 'user') {
      final q = (last.text ?? '').toLowerCase();
      final tool = q.contains('நோய்') || q.contains('நலம') || q.contains('okay') || q.contains('risk')
          ? 'get_disease_risks'
          : q.contains('மழை') || q.contains('rain') || q.contains('வானிலை')
          ? 'get_forecast'
          : 'get_sensor_data';
      return LlmTurn(calls: [ToolCall(tool, const {})]);
    }
    if (last.role == 'tool' && last.results.isNotEmpty) {
      final (name, r) = last.results.first;
      return LlmTurn(text: _answer(name, r));
    }
    return const LlmTurn(text: 'சரி. உங்கள் செடி பற்றி வேறு கேள்வி இருந்தால் கேளுங்கள்.');
  }

  String _answer(String tool, Map<String, Object?> r) {
    String n(Object? v) => v is num ? v.round().toString() : '--';
    switch (tool) {
      case 'get_disease_risks':
        final alerts = (r['alerts'] as List?) ?? const [];
        if (alerts.isEmpty) return 'இப்போது எந்த நோய் அபாயமும் இல்லை. செடி நலமாக உள்ளது.';
        final a = alerts.first as Map;
        return '${a['name_ta']} அபாயம் ${a['level'] == 'high' ? 'அதிகமாக' : 'நடுத்தரமாக'} உள்ளது. '
            '${a['advice_ta'] ?? ''} இது ஒரு அபாய எச்சரிக்கை மட்டுமே.';
      case 'get_forecast':
        return 'முன்னறிவிப்பு இப்போது இணைக்கப்படவில்லை. வானிலை அட்டையைப் பாருங்கள்.';
      default:
        final state = r['soil_state'];
        return 'மண் ஈரம் ${n(r['soil_moisture_pct'])} சதவீதம், வெப்பநிலை ${n(r['temperature_c'])} டிகிரி. '
            '${state == 'dry' ? 'மண் காய்ந்துள்ளது, தண்ணீர் தேவை.' : 'இப்போது தண்ணீர் தேவையில்லை.'}';
    }
  }

  @override
  Future<String> visionJson(String prompt, Uint8List jpeg, Map<String, Object?> schema) async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    // Real Gemini result for the owner's own leaf photo (2026-11-26, gemini-3.5-flash-lite):
    // spider_mites_thrips, confidence 0.75. Its Tamil sentence was garbled, so the
    // same observation is written here in clean Tamil.
    return '{"image_ok": true, "is_tulsi_leaf": true, "issue_id": "spider_mites_thrips", "confidence": 0.75, '
        '"visible_signs_ta": "இலைகளில் சிறிய கருப்பு பூச்சிகளும் வெளிர் புள்ளிகளும் தெரிகின்றன"}';
  }
}

/// Silent voice: the showcase never uses the microphone or speaker.
class ShowcaseVoice extends VoiceIO {
  @override
  Future<({bool listen, bool speakTamil})> init() async => (listen: true, speakTamil: true);
  @override
  Future<void> listen({
    required String localeId,
    required void Function(String words, bool isFinal) onWords,
    required void Function() onEnd,
  }) async => onEnd();
  @override
  Future<void> stopListening() async {}
  @override
  Future<void> speak(String text, {required bool tamil}) async =>
      Future<void>.delayed(Duration(milliseconds: 400 + text.length * 25));
  @override
  Future<void> stopSpeaking() async {}
}

class ShowcasePump implements PumpController {
  ShowcasePump(this.results);
  final StreamController<String?> results;
  @override
  Future<String> request(int seconds, {String source = 'app'}) async {
    Timer(const Duration(milliseconds: 1200), () => results.add('started'));
    return 'showcase';
  }
}

class ShowcaseApp extends StatelessWidget {
  ShowcaseApp({super.key, required this.risk, required this.rulesJson});
  final RiskService risk;
  final String rulesJson;
  final _pumpResults = StreamController<String?>.broadcast();

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final repo = FixtureRepo(Fixture.demo, now);
    final hub = PlantHub(repo: repo, risk: risk, rulesJson: rulesJson);
    final backend = ShowcaseBackend();
    Jarvis newJarvis() => Jarvis(backend: backend, snapshot: hub.snapshot);
    final kit = AiKit(
      hub: hub,
      jarvis: newJarvis(),
      finder: DiseaseFinder(backend: backend, rulesDoc: hub.rulesDoc),
      voice: ShowcaseVoice(),
      pump: ShowcasePump(_pumpResults),
      online: true,
      newJarvis: newJarvis,
      activeModel: backend.active,
    );
    return MaterialApp(
      title: 'Smart Agro',
      theme: agroTheme(Brightness.light),
      locale: const Locale('ta'),
      supportedLocales: const [Locale('ta'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      home: HomeShell(
        repo: repo,
        risk: risk,
        ai: kit,
        tamil: true,
        onLanguage: (_) {},
        onSignOut: () {},
        watchCalls: false,
      ),
    );
  }
}
