import 'package:material_ui/material_ui.dart';

import '../data/weather.dart';
import '../strings.dart';
import 'theme.dart';

/// Home: 3-day forecast (Open-Meteo) for the chosen district.
class ForecastCard extends StatefulWidget {
  const ForecastCard({super.key, required this.weather});
  final WeatherService weather;

  @override
  State<ForecastCard> createState() => _ForecastCardState();
}

class _ForecastCardState extends State<ForecastCard> {
  @override
  void initState() {
    super.initState();
    widget.weather.refresh();
  }

  Future<void> _pickDistrict() async {
    final s = S.of(context);
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(s.wxDistrict, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
            ),
            for (final d in districts)
              ListTile(
                title: Text(s.ta ? d.nameTa : d.nameEn),
                trailing: d.id == widget.weather.district.id ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(c, d.id),
              ),
          ],
        ),
      ),
    );
    if (id != null) await widget.weather.setDistrict(id);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    const tab = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);
    return ListenableBuilder(
      listenable: widget.weather,
      builder: (context, _) {
        final w = widget.weather;
        final f = w.forecast;
        final d = w.district;
        String day(int i) => switch (i) {
          0 => s.wxToday,
          1 => s.wxTomorrow,
          _ => s.wxDayAfter,
        };
        String n(double? v) => v == null ? '--' : v.toStringAsFixed(0);
        return Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.wxTitle,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _pickDistrict,
                      icon: const Icon(Icons.place_outlined, size: 18),
                      label: Text(s.ta ? d.nameTa : d.nameEn),
                    ),
                  ],
                ),
                if (f == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: w.loading
                        ? const LinearProgressIndicator()
                        : Text(s.wxUnavailable, style: TextStyle(color: c.muted)),
                  )
                else ...[
                  if ((f.rainProbNext6h ?? 0) >= 70)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8, right: 8),
                      child: Text(s.wxRainSoon(f.rainProbNext6h!), style: TextStyle(color: c.rain)),
                    ),
                  for (final (i, x) in f.days.indexed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          SizedBox(width: 96, child: Text(day(i))),
                          Icon(
                            (x.rainProb ?? 0) >= 50 ? Icons.water_drop : Icons.water_drop_outlined,
                            size: 16,
                            color: c.rain,
                          ),
                          const SizedBox(width: 4),
                          SizedBox(
                            width: 96,
                            child: Text('${x.rainProb ?? '--'}% · ${n(x.rainMm)} mm', style: tab),
                          ),
                          const Spacer(),
                          Text('${n(x.tMin)}–${n(x.tMax)}°', style: tab),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ),
                ],
                const SizedBox(height: 4),
                Text(s.wxSource, style: TextStyle(color: c.muted, fontSize: 11)),
              ],
            ),
          ),
        );
      },
    );
  }
}
