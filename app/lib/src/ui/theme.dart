import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Design tokens, chosen for the subject (not a stock palette):
/// tulsi leaf greens, cool "paper" background, turmeric accent, soil brown,
/// sky blue. The one bold element is the kolam band (see [KolamPainter]).
/// Font: Android system (Roboto + Noto Sans Tamil) — renders Tamil, no download.
/// One dark colour for every dark surface (header band, Jarvis bar, call
/// screen, web backdrop): a leaf-tinted near-black, so the coloured voice
/// wave and the green/turmeric accents read clearly everywhere.
const kInk = Color(0xFF141B17);

class AgroColors extends ThemeExtension<AgroColors> {
  const AgroColors({
    required this.leaf,
    required this.band,
    required this.bandInk,
    required this.turmeric,
    required this.good,
    required this.warn,
    required this.bad,
    required this.temp,
    required this.humidity,
    required this.soil,
    required this.rain,
    required this.line,
    required this.muted,
  });

  final Color leaf, band, bandInk, turmeric;
  final Color good, warn, bad;
  final Color temp, humidity, soil, rain;
  final Color line, muted;

  static const light = AgroColors(
    leaf: Color(0xFF2E6B3F),
    band: kInk,
    bandInk: Color(0xFFF2F5F0),
    turmeric: Color(0xFFB8860B),
    good: Color(0xFF2E6B3F),
    warn: Color(0xFFA15C07),
    bad: Color(0xFFB42318),
    temp: Color(0xFFB4501E),
    humidity: Color(0xFF2F6F8F),
    soil: Color(0xFF7A5230),
    rain: Color(0xFF2F6F8F),
    line: Color(0xFFD6DED3),
    muted: Color(0xFF5B6B60),
  );

  static const dark = AgroColors(
    leaf: Color(0xFF7BC48E),
    band: kInk,
    bandInk: Color(0xFFE4EDE6),
    turmeric: Color(0xFFE0B54A),
    good: Color(0xFF7BC48E),
    warn: Color(0xFFF0B45A),
    bad: Color(0xFFF2877D),
    temp: Color(0xFFF0A070),
    humidity: Color(0xFF8CC4E0),
    soil: Color(0xFFD2A77C),
    rain: Color(0xFF8CC4E0),
    line: Color(0xFF2A3A2F),
    muted: Color(0xFF9AAC9F),
  );

  static AgroColors of(BuildContext c) => Theme.of(c).extension<AgroColors>() ?? light;

  @override
  AgroColors copyWith() => this;

  @override
  AgroColors lerp(AgroColors? other, double t) => t < 0.5 ? this : (other ?? this);
}

/// Pulli-kolam lattice: a dot grid with diamonds threaded between the dots,
/// like the rice-flour drawing in front of a tulsi maadam.
class KolamPainter extends CustomPainter {
  const KolamPainter(this.color, {this.gap = 22});
  final Color color;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final dot = Paint()..color = color;
    final line = Paint()
      ..color = color.withValues(alpha: color.a * 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final h = gap / 2;
    for (var y = 0.0; y < size.height + gap; y += gap) {
      for (var x = 0.0; x < size.width + gap; x += gap) {
        canvas.drawCircle(Offset(x, y), 1.4, dot);
        // diamond around every second dot, offset per row (woven look)
        if (((x / gap).round() + (y / gap).round()).isEven) {
          final p = Path()
            ..moveTo(x, y - h)
            ..lineTo(x + h, y)
            ..lineTo(x, y + h)
            ..lineTo(x - h, y)
            ..close();
          canvas.drawPath(p, line);
        }
      }
    }
    // one loop at the right edge: the kolam "signature"
    final c = Offset(size.width - gap * 2, gap * 2);
    canvas.drawArc(Rect.fromCircle(center: c, radius: gap * 1.2), 0, math.pi * 2, false, line);
  }

  @override
  bool shouldRepaint(KolamPainter old) => old.color != color || old.gap != gap;
}

ThemeData agroTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final t = dark ? AgroColors.dark : AgroColors.light;
  final scheme = ColorScheme.fromSeed(seedColor: t.leaf, brightness: b).copyWith(
    primary: t.leaf,
    onPrimary: dark ? const Color(0xFF0E1611) : Colors.white,
    secondary: t.turmeric,
    surface: dark ? const Color(0xFF0E1611) : const Color(0xFFF2F5F0),
    onSurface: dark ? const Color(0xFFE4EDE6) : const Color(0xFF1C2620),
    surfaceContainerLow: dark ? const Color(0xFF16211A) : Colors.white,
    outlineVariant: t.line,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, brightness: b);
  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    extensions: [t],
    dividerTheme: DividerThemeData(color: t.line, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
    ),
    // Panels: one quiet surface style; hierarchy comes from layout, not boxes.
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: t.line),
      ),
    ),
    // Soft sheets with big corners (design ref: owner's video 650).
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: const StadiumBorder(),
        side: BorderSide(color: t.line),
        foregroundColor: scheme.onSurface,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      indicatorColor: t.leaf.withValues(alpha: 0.14),
      height: 66,
      labelTextStyle: WidgetStatePropertyAll(
        base.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLow,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: t.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: t.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        // Pill buttons (design ref: owner's videos 649/650): ink on paper.
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        backgroundColor: scheme.onSurface,
        foregroundColor: scheme.surface,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(0, 44),
        selectedBackgroundColor: t.leaf.withValues(alpha: 0.14),
        selectedForegroundColor: t.leaf,
      ),
    ),
  );
}
