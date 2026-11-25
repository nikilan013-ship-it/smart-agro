import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_agro/src/data/plants.dart';
import 'package:smart_agro/src/ui/plant_picker.dart';

import 'ai_screens_test.dart' show wrap;

void main() {
  test('garden list: max 4, ids unique, tulsi first and connected, others not yet', () {
    expect(gardenPlants.length, lessThanOrEqualTo(4));
    expect(gardenPlants.map((p) => p.id).toSet(), hasLength(gardenPlants.length));
    expect(gardenPlants.first.id, 'tulsi');
    expect(gardenPlants.first.device, 'tulsi-01');
    expect(gardenPlants.where((p) => p.connected), hasLength(1));
  });

  testWidgets('dropdown shows total, lists plants, switching shows the not-connected page', (t) async {
    final choice = PlantChoice(persist: false);
    await t.pumpWidget(
      wrap(
        Column(
          children: [
            PlantPicker(choice: choice),
            Expanded(
              child: ValueListenableBuilder<String>(
                valueListenable: choice,
                builder: (_, _, _) => choice.plant.connected
                    ? const Text('LIVE DASHBOARD')
                    : PlantNotConnected(plant: choice.plant),
              ),
            ),
          ],
        ),
      ),
    );
    expect(find.text('துளசி'), findsOneWidget);
    expect(find.text('LIVE DASHBOARD'), findsOneWidget);
    await t.tap(find.text('துளசி'));
    await t.pumpAndSettle();
    expect(find.text('மொத்தம் 4 செடிகள் · 1 இணைப்பில்'), findsOneWidget);
    await t.tap(find.text('கற்றாழை'));
    await t.pumpAndSettle();
    expect(choice.value, 'kattralai');
    expect(find.text('LIVE DASHBOARD'), findsNothing);
    expect(find.text('இந்த செடிக்கு இன்னும் சென்சார் பலகை இல்லை'), findsOneWidget);
    expect(find.text('நட்ட 6 முதல் 7 மாதங்களில் அறுவடை'), findsOneWidget); // TNAU aloe fact
  });
}
