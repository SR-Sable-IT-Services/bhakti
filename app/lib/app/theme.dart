import 'package:material_ui/material_ui.dart';

/// Colours the Material scheme has no slot for: "good time" and "avoid" tints.
@immutable
class BhaktiColors extends ThemeExtension<BhaktiColors> {
  const BhaktiColors({
    required this.avoid,
    required this.onAvoid,
    required this.good,
    required this.onGood,
  });

  final Color avoid;
  final Color onAvoid;
  final Color good;
  final Color onGood;

  static const light = BhaktiColors(
    avoid: Color(0xFFFDE8E4),
    onAvoid: Color(0xFF8C1D12),
    good: Color(0xFFE8F3E4),
    onGood: Color(0xFF1F5A1A),
  );
  static const dark = BhaktiColors(
    avoid: Color(0xFF4A1F1A),
    onAvoid: Color(0xFFFFB4A8),
    good: Color(0xFF1F3A1C),
    onGood: Color(0xFFB6E8AE),
  );

  static BhaktiColors of(BuildContext context) =>
      Theme.of(context).extension<BhaktiColors>() ?? light;

  @override
  BhaktiColors copyWith({
    Color? avoid,
    Color? onAvoid,
    Color? good,
    Color? onGood,
  }) => BhaktiColors(
    avoid: avoid ?? this.avoid,
    onAvoid: onAvoid ?? this.onAvoid,
    good: good ?? this.good,
    onGood: onGood ?? this.onGood,
  );

  @override
  BhaktiColors lerp(ThemeExtension<BhaktiColors>? other, double t) {
    if (other is! BhaktiColors) return this;
    return BhaktiColors(
      avoid: Color.lerp(avoid, other.avoid, t)!,
      onAvoid: Color.lerp(onAvoid, other.onAvoid, t)!,
      good: Color.lerp(good, other.good, t)!,
      onGood: Color.lerp(onGood, other.onGood, t)!,
    );
  }
}

/// Bundled so Marathi looks the same on every phone (assets/fonts). The font
/// has no Latin letters, so those fall back to Roboto glyph by glyph.
const _devanagari = 'NotoSansDevanagari';

/// Saffron and cream, a deep maroon accent, warm dark mode. Body text is 16-17sp
/// with generous line height: Devanagari matras need it, and so do older eyes.
ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final base = ColorScheme.fromSeed(
    seedColor: const Color(0xFFE65100),
    brightness: brightness,
  );
  final scheme = dark
      ? base.copyWith(
          primary: const Color(0xFFFFB27A),
          onPrimary: const Color(0xFF4A1A00),
          primaryContainer: const Color(0xFF5C2A0C),
          onPrimaryContainer: const Color(0xFFFFE2CC),
          surface: const Color(0xFF1C1411),
          onSurface: const Color(0xFFF4E8E0),
          onSurfaceVariant: const Color(0xFFD8C4B8),
          tertiary: const Color(0xFFFFB0C8),
        )
      : base.copyWith(
          primary: const Color(0xFFA83E00),
          onPrimary: const Color(0xFFFFFFFF),
          primaryContainer: const Color(0xFFFFE2CC),
          onPrimaryContainer: const Color(0xFF4A1A00),
          surface: const Color(0xFFFFF8F2),
          onSurface: const Color(0xFF2A1A12),
          onSurfaceVariant: const Color(0xFF5E4A3E),
          tertiary: const Color(0xFF8E1B4A),
        );
  final base0 = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: _devanagari,
    fontFamilyFallback: const ['Roboto'],
    scaffoldBackgroundColor: scheme.surface,
  );
  TextStyle? s(TextStyle? t, {double? size, double? height, FontWeight? w}) =>
      t?.copyWith(fontSize: size, height: height, fontWeight: w);
  final t = base0.textTheme;
  return base0.copyWith(
    textTheme: t.copyWith(
      titleLarge: s(t.titleLarge, size: 22, height: 1.35, w: FontWeight.w700),
      titleMedium: s(t.titleMedium, size: 18, height: 1.35, w: FontWeight.w700),
      bodyLarge: s(t.bodyLarge, size: 17, height: 1.5),
      bodyMedium: s(t.bodyMedium, size: 16, height: 1.5),
      labelLarge: s(t.labelLarge, size: 15, height: 1.4, w: FontWeight.w700),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      color: dark ? const Color(0xFF2A1D17) : const Color(0xFFFFFFFF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: dark ? const Color(0xFF4A382E) : const Color(0xFFF0DCCB),
        ),
      ),
    ),
    extensions: [if (dark) BhaktiColors.dark else BhaktiColors.light],
  );
}
