import 'package:material_ui/material_ui.dart';

import '../data/plants.dart';
import '../strings.dart';
import 'iks_screen.dart';
import 'theme.dart';

/// Home title: the selected plant + a dropdown of every plant in the garden,
/// with the total and how many have a sensor board.
class PlantPicker extends StatelessWidget {
  const PlantPicker({super.key, required this.choice});
  final PlantChoice choice;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final connected = gardenPlants.where((p) => p.connected).length;
    return ValueListenableBuilder<String>(
      valueListenable: choice,
      builder: (context, _, _) {
        final p = choice.plant;
        return PopupMenuButton<String>(
          tooltip: s.plantPick,
          // wide enough for the Tamil status line on one row
          constraints: const BoxConstraints(minWidth: 300, maxWidth: 360),
          onSelected: choice.pick,
          itemBuilder: (_) => [
            PopupMenuItem<String>(
              enabled: false,
              child: Text(
                s.plantTotal(gardenPlants.length, connected),
                style: TextStyle(color: c.muted, fontSize: 13),
              ),
            ),
            const PopupMenuDivider(),
            for (final x in gardenPlants)
              PopupMenuItem<String>(
                value: x.id,
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: x.connected ? c.good : c.line),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            s.ta ? x.nameTa : x.nameEn,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          Text(
                            x.connected ? s.plantLive : s.plantNotConnected,
                            style: TextStyle(color: c.muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    if (x.id == choice.value) Icon(Icons.check, size: 18, color: c.leaf),
                  ],
                ),
              ),
          ],
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: Text(s.ta ? p.nameTa : p.nameEn, overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 4),
              const Icon(Icons.expand_more),
            ],
          ),
        );
      },
    );
  }
}

/// Home for a plant that has no sensor board yet.
class PlantNotConnected extends StatelessWidget {
  const PlantNotConnected({super.key, required this.plant});
  final GardenPlant plant;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(Icons.local_florist_outlined, size: 56, color: c.leaf),
        const SizedBox(height: 16),
        Text(
          s.ta ? plant.nameTa : plant.nameEn,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w500),
        ),
        Text(
          plant.nameEn,
          textAlign: TextAlign.center,
          style: TextStyle(color: c.muted),
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.plantCare, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                const SizedBox(height: 12),
                if (plant.care.isEmpty)
                  Text(s.plantNoCare, style: TextStyle(color: c.muted, height: 1.5))
                else
                  for (final (ta, en) in plant.care)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 8, right: 12),
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: c.leaf),
                            ),
                          ),
                          Expanded(child: Text(s.ta ? ta : en, style: const TextStyle(height: 1.5))),
                        ],
                      ),
                    ),
                if (plant.source != null) ...[
                  const SizedBox(height: 4),
                  Text('${s.plantSource}: ${plant.source}', style: TextStyle(color: c.muted, fontSize: 12)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.plantNoBoard, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                Text(s.plantNoBoardHow, style: TextStyle(color: c.muted, height: 1.5)),
              ],
            ),
          ),
        ),
        if (iksHerbIndex[plant.id] != null) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.spa_outlined, size: 18, color: c.leaf),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.ta ? 'பாரம்பரியப் பயன் (IKS)' : 'Traditional use (IKS)',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.ta ? iksHerbs[iksHerbIndex[plant.id]!].$3 : iksHerbs[iksHerbIndex[plant.id]!].$4,
                    style: const TextStyle(height: 1.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.ta ? 'பாரம்பரியப் பயன் மட்டும், மருத்துவ ஆலோசனை அல்ல.' : 'Traditional use only, not medical advice.',
                    style: TextStyle(color: c.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
