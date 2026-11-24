import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_agro/src/ui/community_screen.dart';
import 'package:smart_agro/src/ui/theme.dart';

Widget app({String lang = 'en', double scale = 1}) => MaterialApp(
      theme: agroTheme(Brightness.light),
      locale: Locale(lang),
      supportedLocales: const [Locale('ta'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)), child: w!),
      home: const CommunityScreen(showTiles: false), // no network in tests
    );

void main() {
  testWidgets('sample data is labelled; tapping a marker shows the town', (t) async {
    t.view.physicalSize = const Size(800, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    expect(find.textContaining('Sample data'), findsOneWidget);
    expect(find.byIcon(Icons.location_on), findsNWidgets(sampleGrowers.length));
    await t.tap(find.bySemanticsLabel('Thanjavur'));
    await t.pumpAndSettle();
    expect(find.text('Thanjavur (sample)'), findsOneWidget);
    expect(find.text('Risk: High (sample)'), findsOneWidget);
  });

  testWidgets('break-ui: 320 dp, 200 %, Tamil: no overflow', (t) async {
    t.view.physicalSize = const Size(320 * 2, 640 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(app(lang: 'ta', scale: 2));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
