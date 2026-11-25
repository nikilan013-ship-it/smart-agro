import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import 'theme.dart';

/// Pump confirmation as one readable sentence on a soft sheet
/// (design ref: owner's video 650): "Water the tulsi for [10 seconds] [now]".
/// Returns true only when the owner taps the confirm pill.
Future<bool> confirmPumpSheet(BuildContext context, int seconds) async {
  final s = S.of(context);
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) {
      final colors = AgroColors.of(c);
      final ink = Theme.of(c).colorScheme.onSurface;
      final quiet = TextStyle(color: colors.muted, fontSize: 28, height: 1.35, fontWeight: FontWeight.w500);
      final strong = TextStyle(color: ink, fontSize: 28, height: 1.35, fontWeight: FontWeight.w600);
      Widget token(IconData icon, String text) => Text.rich(
        TextSpan(
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Icon(icon, size: 24, color: colors.leaf),
              ),
            ),
            TextSpan(text: text, style: strong),
          ],
        ),
      );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.pumpConfirm(seconds), style: TextStyle(color: colors.muted, fontSize: 14)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(s.sheetWater, style: quiet),
                  token(Icons.water_drop_outlined, s.sheetSeconds(seconds)),
                  Text(s.sheetStarting, style: quiet),
                  token(Icons.schedule_outlined, s.sheetNow),
                ],
              ),
              const SizedBox(height: 16),
              Text(s.pumpConfirmNote, style: TextStyle(color: colors.muted, fontSize: 13)),
              const SizedBox(height: 24),
              FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(s.yesRun)),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: () => Navigator.pop(c, false),
                  child: Text(s.no),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  return ok == true;
}
