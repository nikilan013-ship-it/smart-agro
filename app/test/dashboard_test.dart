import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_agro/src/data/reading.dart';
import 'package:smart_agro/src/data/risk.dart';
import 'package:smart_agro/src/data/sensor_repo.dart';
import 'package:smart_agro/src/ui/dashboard.dart';
import 'package:smart_agro/src/ui/theme.dart';

const now = 1767268800;

class FakeRepo implements SensorRepo {
  FakeRepo(this.latestReading, this.rows);
  final Reading? latestReading;
  final List<Reading> rows;
  final asked = <int>[];

  @override
  Stream<Reading?> latest() => Stream.value(latestReading);
  @override
  Future<List<Reading>> history(int fromSec) async {
    asked.add(fromSec);
    return rows.where((r) => r.t! >= fromSec).toList();
  }

  @override
  Stream<String?> pumpResult() => Stream.value('done');
}

class FakeRisk implements RiskService {
  FakeRisk(this.alerts);
  final List<RiskAlert> alerts;
  @override
  List<RiskAlert> assess(List<Reading> history, int nowSec) => alerts;
}

Widget app(
  Widget child, {
  String lang = 'en',
  Brightness b = Brightness.light,
}) => MaterialApp(
  theme: agroTheme(b),
  locale: Locale(lang),
  supportedLocales: const [Locale('ta'), Locale('en')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: Scaffold(body: child),
);

List<Reading> day() => [
  for (var i = 0; i < 24 * 60; i += 10)
    Reading(t: now - 86400 + i * 60, tempC: 30, soilPct: 50, raining: false),
];

void tall(WidgetTester t) {
  t.view.physicalSize = const Size(800, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('small phone (360 dp), Tamil, dark: no overflow', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 3000 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final repo = FakeRepo(
      const Reading(
        t: now - 60,
        tempC: 31.2,
        humidityPct: 77,
        soilPct: 42,
        raining: false,
        pumpOn: true,
      ),
      day(),
    );
    await tester.pumpWidget(
      app(
        DashboardScreen(
          repo: repo,
          clock: () => now,
          risk: FakeRisk(const [
            RiskAlert(
              id: 'x',
              level: 'medium',
              nameEn: 'X',
              nameTa: 'நீண்ட பெயருடைய பூஞ்சை நோய் அபாயம்',
              adviceTa: 'இரவில் காற்றோட்டம் கொடுங்கள். காலையில் வேரில் மட்டும் தண்ணீர் ஊற்றுங்கள்.',
              inspectOnly: true,
            ),
          ]),
        ),
        lang: 'ta',
        b: Brightness.dark,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('இயங்குகிறது'), findsOneWidget); // pump ON chip
  });

  testWidgets('shows live values, rain, pump, no-risk, and only asks 72 h', (
    tester,
  ) async {
    tall(tester);
    final repo = FakeRepo(
      const Reading(
        t: now - 60,
        tempC: 31.24,
        humidityPct: 77,
        soilPct: 42,
        raining: true,
        pumpOn: false,
      ),
      day(),
    );
    await tester.pumpWidget(
      app(
        DashboardScreen(repo: repo, risk: FakeRisk(const []), clock: () => now),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('31.2'), findsOneWidget);
    expect(find.text('77.0'), findsOneWidget);
    expect(find.text('42.0'), findsOneWidget);
    expect(find.text('Raining'), findsOneWidget);
    expect(find.text('OFF'), findsOneWidget);
    expect(find.text('Last run: Finished'), findsOneWidget);
    expect(find.text('Updated 1 min ago'), findsOneWidget);
    expect(find.text('No risk found in recent readings'), findsOneWidget);
    expect(find.text('The plant is doing well'), findsOneWidget);
    expect(repo.asked, [now - 72 * 3600]); // time-range query only

    expect(find.text('30.0 °C'), findsNWidgets(3)); // min, avg, max
    expect(find.text('Rain: 0.0 hours'), findsOneWidget);
  });

  testWidgets('7 days loads the week range only when picked', (tester) async {
    tall(tester);
    final repo = FakeRepo(const Reading(t: now - 60), day());
    await tester.pumpWidget(
      app(
        DashboardScreen(repo: repo, risk: FakeRisk(const []), clock: () => now),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('7 days'));
    await tester.pumpAndSettle();
    expect(repo.asked.last, now - 7 * 86400);
  });

  testWidgets('stale board, missing values and a Tamil risk alert', (
    tester,
  ) async {
    tall(tester);
    final repo = FakeRepo(const Reading(t: now - 600), const []);
    await tester.pumpWidget(
      app(
        DashboardScreen(
          repo: repo,
          clock: () => now,
          risk: FakeRisk(const [
            RiskAlert(
              id: 'downy_mildew',
              level: 'high',
              nameEn: 'Downy mildew',
              nameTa: 'அடிச்சாம்பல் நோய்',
              adviceTa: 'காற்றோட்டம் கொடுங்கள்.',
              inspectOnly: true,
            ),
          ]),
        ),
        lang: 'ta',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('பலகை 10 நிமிடமாக தரவு அனுப்பவில்லை'), findsOneWidget);
    expect(
      find.text('--'),
      findsNWidgets(5),
    ); // temp, humidity, soil, rain, pump
    expect(find.text('அடிச்சாம்பல் நோய்'), findsOneWidget);
    expect(find.text('அதிகம்'), findsOneWidget);
    expect(find.text('1 அபாயத்தை கவனிக்க வேண்டும்'), findsOneWidget);
    expect(
      find.text('இது அபாய எச்சரிக்கை மட்டும், நோய் கண்டறிதல் அல்ல'),
      findsOneWidget,
    );
  });

  testWidgets('load error shows a simple message', (tester) async {
    tall(tester);
    final repo = _ErrorRepo();
    await tester.pumpWidget(
      app(
        DashboardScreen(repo: repo, risk: FakeRisk(const []), clock: () => now),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(
      find.text('Could not load data. Check the internet.'),
      findsOneWidget,
    );
  });
}

class _ErrorRepo implements SensorRepo {
  @override
  Stream<Reading?> latest() => const Stream.empty();
  @override
  Future<List<Reading>> history(int fromSec) =>
      Future.error(StateError('offline'));
  @override
  Stream<String?> pumpResult() => const Stream.empty();
}
