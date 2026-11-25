import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/plant_hub.dart';
import '../strings.dart';
import 'pump_sheet.dart';
import 'theme.dart';

/// Manual pump control on Home (owner request). Sends a REQUEST only: the
/// board's firmware enforces max 20 s and a 10 min gap and reports the real
/// result, which is shown here. Always confirmed on the sentence sheet first.
class PumpControlCard extends StatefulWidget {
  const PumpControlCard({super.key, required this.pump, required this.pumpResults});
  final PumpController pump;
  final Stream<String?> pumpResults;

  @override
  State<PumpControlCard> createState() => _PumpControlCardState();
}

class _PumpControlCardState extends State<PumpControlCard> {
  int _seconds = 10;
  bool _busy = false;
  String? _status;

  Future<void> _water() async {
    final s = S.of(context);
    if (!await confirmPumpSheet(context, _seconds) || !mounted) return;
    setState(() {
      _busy = true;
      _status = s.pumpSent;
    });
    try {
      // Listen BEFORE sending so a fast board reply is not missed.
      final first = widget.pumpResults.where((r) => r != null).first.timeout(const Duration(seconds: 30));
      await widget.pump.request(_seconds, source: 'app');
      final r = await first;
      if (mounted) setState(() => _status = s.pumpSays(s.pumpResultText(r!)));
    } on TimeoutException {
      if (mounted) setState(() => _status = s.pumpNoReply);
    } catch (_) {
      if (mounted) setState(() => _status = s.pumpFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.water_drop_outlined, size: 18, color: c.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(s.pumpManual, style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(s.pumpManualNote, style: TextStyle(color: c.muted, fontSize: 12)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final n in const [5, 10, 20])
                  ChoiceChip(
                    label: Text(s.pumpSecs(n)),
                    selected: _seconds == n,
                    onSelected: _busy ? null : (_) => setState(() => _seconds = n),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _busy ? null : _water,
              icon: _busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.water_drop_outlined),
              label: Text(s.pumpWater),
            ),
            if (_status != null) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(_status!, style: TextStyle(color: c.muted, fontSize: 13)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
