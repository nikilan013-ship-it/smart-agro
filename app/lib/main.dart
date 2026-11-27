import 'dart:async';
import 'dart:convert';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
import 'package:flutter/semantics.dart' show SemanticsBinding;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

// Generated, gitignored: scripts/app_check_token.py
import 'app_check_token.dart';
// Generated, gitignored: scripts/app_firebase_config.py
import 'firebase_options.dart';
import 'src/ai/ai_kit.dart';
import 'src/ai/alert_notifier.dart';
import 'src/ai/keep_alive.dart';
import 'src/ai/call_schedule.dart';
import 'src/ai/disease_finder.dart';
import 'src/ai/jarvis.dart';
import 'src/ai/llm.dart';
import 'src/ai/voice.dart';
import 'src/data/plant_hub.dart';
import 'src/data/plants.dart';
import 'src/data/weather.dart';
import 'src/data/risk.dart';
import 'src/data/sensor_repo.dart';
import 'src/dev/fixture_app.dart';
import 'src/dev/fixtures.dart';
import 'src/dev/showcase_app.dart';
import 'src/ui/shell.dart';
import 'src/ui/theme.dart';

/// Which board this app watches (FIREBASE_LAYOUT.md). Override with
/// --dart-define=DEVICE_ID=...
const deviceId = String.fromEnvironment('DEVICE_ID', defaultValue: 'tulsi-01');

/// DEV ONLY data toggle (break-ui): --dart-define=FIXTURE=demo|worst|empty|one|week.
/// Ignored in release builds, so it can never ship.
const fixtureName = String.fromEnvironment('FIXTURE');

/// Text assets shared with the PC tests (shared/jarvis, shared/disease_rules.json).
class Assets {
  const Assets(this.rules, this.prompt, this.tools);
  final String rules;
  final String prompt;
  final Map<String, dynamic> tools;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final assets = Assets(
    await rootBundle.loadString('assets/disease_rules.json'),
    await rootBundle.loadString('assets/jarvis_prompt.md'),
    jsonDecode(await rootBundle.loadString('assets/jarvis_tools.json')) as Map<String, dynamic>,
  );
  if (!kReleaseMode && fixtureName == 'showcase') {
    SemanticsBinding.instance.ensureSemantics(); // the capture robot clicks by text
    runApp(ShowcaseApp(risk: RiskService(assets.rules), rulesJson: assets.rules));
    return;
  }
  if (!kReleaseMode && fixtureName.isNotEmpty) {
    final f = Fixture.values.where((x) => x.name == fixtureName);
    runApp(FixtureApp(risk: RiskService(assets.rules), initial: f.isEmpty ? Fixture.demo : f.first));
    return;
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // AI Logic enforces App Check. The exhibition APK is side-loaded (no Play
  // Store), so it uses the debug provider with the token the owner registered.
  // Web (Chrome emergency view): no App Check — a debug token must never be
  // put in a public web page. There Jarvis may fall back to offline answers.
  // Web: App Check via reCAPTCHA v3 when a (public) site key is given at build
  // time with --dart-define=RECAPTCHA_SITE_KEY=... Without it the website
  // shows live data and says the AI is in the phone app.
  const webSiteKey = String.fromEnvironment('RECAPTCHA_SITE_KEY');
  if (kIsWeb && webSiteKey.isNotEmpty) {
    try {
      await FirebaseAppCheck.instance.activate(providerWeb: ReCaptchaV3Provider(webSiteKey));
    } catch (_) {}
  }
  if (!kIsWeb) {
    try {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: const AndroidDebugProvider(debugToken: appCheckDebugToken),
      );
    } catch (_) {
      // App still works; Jarvis falls back to offline answers.
    }
  }
  await CallSchedule.instance.load();
  await PlantChoice.instance.load();
  await WeatherService.instance.load();
  if (!kIsWeb) await AlertNotifier.instance.init();
  runApp(SmartAgroApp(assets: assets));
  // Keep the plant watcher alive with the screen locked (Android foreground service).
  if (!kIsWeb) unawaited(PlantWatchService.start(tamil: true));
}

class SmartAgroApp extends StatefulWidget {
  const SmartAgroApp({super.key, required this.assets});
  final Assets assets;

  @override
  State<SmartAgroApp> createState() => _SmartAgroAppState();
}

class _SmartAgroAppState extends State<SmartAgroApp> with WidgetsBindingObserver {
  bool _tamil = true; // Tamil first
  String? _uid;
  SensorRepo? _repo;
  AiKit? _kit;
  late final RiskService _risk = RiskService(widget.assets.rules);
  FirebaseLlmBackend? _backend;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Every time the app comes back to the front: find a working model again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _backend?.warmUp();
  }

  /// One repo + AI kit per signed-in user (not rebuilt on language change).
  void _ensure(String uid) {
    if (_uid == uid) return;
    _kit?.hub.dispose();
    _uid = uid;
    final repo = FirebaseSensorRepo(deviceId);
    // Tell the board when rain is likely soon, so automatic watering pauses.
    WeatherService.instance.onForecast = (f) {
      final p = f.rainProbNext6h;
      if (p == null) return;
      FirebaseDatabase.instance
          .ref('devices/$deviceId/rain_hint')
          .set({'prob_6h': p.clamp(0, 100), 'at': ServerValue.timestamp})
          .catchError((Object _) {});
    };
    final hub = PlantHub(repo: repo, risk: _risk, rulesJson: widget.assets.rules);
    hub.history(); // load 7 days in the background so Jarvis's first answer is fast
    final backend = FirebaseLlmBackend(systemPrompt: widget.assets.prompt, toolsJson: widget.assets.tools);
    _repo = repo;
    _backend = backend;
    // App start: quietly connect to the first Gemini model that answers,
    // whether or not Jarvis is opened (owner request 2026-11-25).
    backend.warmUp();
    _kit = AiKit(
      hub: hub,
      jarvis: Jarvis(backend: backend, snapshot: hub.snapshot),
      finder: DiseaseFinder(backend: backend, rulesDoc: hub.rulesDoc),
      voice: DeviceVoice(),
      pump: FirebasePumpController(deviceId),
      online: true,
      newJarvis: () => Jarvis(backend: backend, snapshot: hub.snapshot),
      activeModel: backend.active,
      aiUnreachable: backend.unreachable,
      retryAi: backend.warmUp,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Agro',
      theme: agroTheme(Brightness.light),
      darkTheme: agroTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      debugShowCheckedModeBanner: false,
      locale: Locale(_tamil ? 'ta' : 'en'),
      supportedLocales: const [Locale('ta'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // Chrome / wide screens: keep the phone layout, centred (emergency web view).
      builder: (context, child) => MediaQuery.sizeOf(context).width <= 640
          ? child!
          : ColoredBox(
              color: kInk,
              child: Center(
                child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: child),
              ),
            ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (snap.data == null) return const LoginScreen();
          _ensure(snap.data!.uid);
          return HomeShell(
            key: ValueKey(snap.data!.uid),
            repo: _repo!,
            risk: _risk,
            ai: _kit,
            tamil: _tamil,
            onLanguage: (v) => setState(() => _tamil = v),
            onSignOut: () => FirebaseAuth.instance.signOut(),
          );
        },
      ),
    );
  }
}
