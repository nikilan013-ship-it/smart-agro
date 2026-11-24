import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_agro/src/ui/market_screen.dart';
import 'package:smart_agro/src/ui/theme.dart';

Widget app({String lang = 'en', double scale = 1, Brightness b = Brightness.light}) => MaterialApp(
      theme: agroTheme(b),
      locale: Locale(lang),
      supportedLocales: const [Locale('ta'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)), child: w!),
      home: Scaffold(body: MarketScreen(today: DateTime(2026, 11, 25))),
    );

void main() {
  testWidgets('profit, loss, what-if from owner-entered numbers', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(app());
    expect(find.text('Enter the price and the yield.'), findsOneWidget); // no made-up price
    final fields = find.byType(TextField);
    await t.enterText(fields.at(0), '100');
    await t.enterText(fields.at(1), '5');
    await t.enterText(fields.at(2), '300');
    await t.pumpAndSettle();
    expect(find.text('₹500'), findsOneWidget); // revenue
    expect(find.text('₹200'), findsNWidgets(2)); // profit now + what-if at 0 %
    expect(find.text('Break-even price: ₹60 / kg'), findsOneWidget);
    await t.enterText(fields.at(0), '40');
    await t.pumpAndSettle();
    expect(find.text('Loss'), findsNWidgets(2));
  });

  testWidgets('break-ui: 320 dp, 200 % text, Tamil, dark: no overflow', (t) async {
    t.view.physicalSize = const Size(320 * 2, 5000 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(app(lang: 'ta', scale: 2, b: Brightness.dark));
    final fields = find.byType(TextField);
    await t.enterText(fields.at(0), '123456');
    await t.enterText(fields.at(1), '99999');
    await t.enterText(fields.at(2), '1');
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
