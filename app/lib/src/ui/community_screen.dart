import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import 'theme.dart';

/// P8 exhibition cut: community map on OpenStreetMap with SAMPLE growers
/// (clearly labelled; no real people or farms).
class Grower {
  const Grower(this.town, this.townTa, this.at, this.risk);
  final String town;
  final String townTa;
  final LatLng at;
  final String risk; // none | low | medium | high (sample)
}

const sampleGrowers = [
  Grower('Madurai', 'மதுரை', LatLng(9.9252, 78.1198), 'none'),
  Grower('Coimbatore', 'கோயம்புத்தூர்', LatLng(11.0168, 76.9558), 'medium'),
  Grower('Tiruchirappalli', 'திருச்சிராப்பள்ளி', LatLng(10.7905, 78.7047), 'low'),
  Grower('Salem', 'சேலம்', LatLng(11.6643, 78.1460), 'none'),
  Grower('Thanjavur', 'தஞ்சாவூர்', LatLng(10.7870, 79.1378), 'high'),
];

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key, this.showTiles = true});
  final bool showTiles; // tests run without network tiles
  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  Grower? _picked;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    Color colorOf(String r) => switch (r) {
          'high' => c.bad,
          'medium' => c.warn,
          'low' => c.turmeric,
          _ => c.good,
        };
    final g = _picked;
    return Scaffold(
      appBar: AppBar(title: Text(s.community)),
      body: Stack(
        children: [
          FlutterMap(
            options: const MapOptions(
              initialCenter: LatLng(10.9, 78.2),
              initialZoom: 6.6,
            ),
            children: [
              if (widget.showTiles)
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.smartagro.smart_agro',
                ),
              MarkerLayer(
                markers: [
                  for (final x in sampleGrowers)
                    Marker(
                      point: x.at,
                      width: 48,
                      height: 48,
                      child: Semantics(
                        button: true,
                        label: s.ta ? x.townTa : x.town,
                        child: GestureDetector(
                          onTap: () => setState(() => _picked = x),
                          child: Icon(Icons.location_on, size: 40, color: colorOf(x.risk)),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          Positioned(
            left: 12,
            top: 12,
            right: 12,
            child: Material(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 18, color: c.warn),
                    const SizedBox(width: 8),
                    Expanded(child: Text(s.sampleNote, style: const TextStyle(fontSize: 13))),
                  ],
                ),
              ),
            ),
          ),
          // OpenStreetMap attribution (required by the tile usage policy).
          // A wrapping label: the package's fixed row overflowed at 200 % text.
          Positioned(
            right: 8,
            bottom: 8,
            left: 8,
            child: Align(
              alignment: Alignment.bottomRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                color: Colors.white.withValues(alpha: 0.85),
                child: const Text('© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 11, color: Color(0xFF1C2620))),
              ),
            ),
          ),
          if (g != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: 40,
              child: Card(
                child: ListTile(
                  leading: Icon(Icons.spa_outlined, color: colorOf(g.risk)),
                  title: Text('${s.ta ? g.townTa : g.town} (${s.sampleWord})'),
                  subtitle: Text(g.risk == 'none' ? s.noRisk : s.sampleRisk(s.level(g.risk))),
                  trailing: IconButton(
                    tooltip: s.close,
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _picked = null),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
