import 'package:flutter/material.dart';

const _doneSeed = Color(0xFF2F9E44); // verde per le serie completate

const double kRadius = 22;

ThemeData buildTheme(
  Brightness brightness, {
  Color seed = const Color(0xFFE8590C), // arancio "energia"
}) {
  // Accenti arancio vivi, superfici neutre (grigi caldi): l'arancio resta
  // per ciò che conta (azioni, esercizio corrente, timer).
  final accent = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
  );
  final neutral = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.neutral,
  );
  final scheme = accent.copyWith(
    surface: neutral.surface,
    onSurface: neutral.onSurface,
    onSurfaceVariant: neutral.onSurfaceVariant,
    surfaceDim: neutral.surfaceDim,
    surfaceBright: neutral.surfaceBright,
    surfaceContainerLowest: neutral.surfaceContainerLowest,
    surfaceContainerLow: neutral.surfaceContainerLow,
    surfaceContainer: neutral.surfaceContainer,
    surfaceContainerHigh: neutral.surfaceContainerHigh,
    surfaceContainerHighest: neutral.surfaceContainerHighest,
    outline: neutral.outline,
    outlineVariant: neutral.outlineVariant,
    secondaryContainer: neutral.secondaryContainer,
    onSecondaryContainer: neutral.onSecondaryContainer,
  );
  final surfaces = Surfaces.of(neutral, brightness);
  final base = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'Inter',
  );
  final text = base.textTheme;
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(kRadius),
    side: BorderSide(color: surfaces.border),
  );
  const buttonSize = Size(64, 52);
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

  return base.copyWith(
    extensions: [DoneColors.of(brightness), surfaces],
    scaffoldBackgroundColor: surfaces.page,
    canvasColor: surfaces.page,
    // Inter: titoli un po' più stretti, come nelle app recenti.
    textTheme: text.copyWith(
      headlineMedium: text.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      headlineSmall: text.headlineSmall?.copyWith(letterSpacing: -0.4),
      titleLarge: text.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      titleMedium: text.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: surfaces.page,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
        color: scheme.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: surfaces.card,
      shape: shape,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      showDragHandle: true,
      backgroundColor: surfaces.card,
    ),
    dividerTheme: DividerThemeData(color: surfaces.border),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: buttonShape,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      extendedTextStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaces.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: surfaces.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: surfaces.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}

Color _desaturate(Color c, double keep) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withSaturation(hsl.saturation * keep).toColor();
}

/// Superfici dell'app: sfondo delle schermate leggermente grigio, card
/// chiare con bordo sottile, pannelli interni appena più scuri delle card.
class Surfaces extends ThemeExtension<Surfaces> {
  const Surfaces({
    required this.page,
    required this.card,
    required this.border,
    required this.inset,
  });

  final Color page;
  final Color card;
  final Color border;
  final Color inset;

  factory Surfaces.of(ColorScheme neutral, Brightness b) => b == Brightness.light
      ? Surfaces(
          // Grigio caldo appena accennato (senza la punta del colore accento).
          page: _desaturate(neutral.surfaceContainer, 0.35),
          card: neutral.surfaceContainerLowest,
          border: neutral.outlineVariant.withValues(alpha: 0.6),
          inset: neutral.surfaceContainerLow,
        )
      : Surfaces(
          page: neutral.surface,
          card: neutral.surfaceContainer,
          border: Colors.white.withValues(alpha: 0.07),
          inset: neutral.surfaceContainerLow,
        );

  static Surfaces fromContext(BuildContext context) =>
      Theme.of(context).extension<Surfaces>()!;

  @override
  Surfaces copyWith({Color? page, Color? card, Color? border, Color? inset}) =>
      Surfaces(
        page: page ?? this.page,
        card: card ?? this.card,
        border: border ?? this.border,
        inset: inset ?? this.inset,
      );

  @override
  Surfaces lerp(Surfaces? other, double t) {
    if (other == null) return this;
    return Surfaces(
      page: Color.lerp(page, other.page, t)!,
      card: Color.lerp(card, other.card, t)!,
      border: Color.lerp(border, other.border, t)!,
      inset: Color.lerp(inset, other.inset, t)!,
    );
  }
}

/// Colori per gli esercizi completati.
class DoneColors extends ThemeExtension<DoneColors> {
  const DoneColors({
    required this.container,
    required this.onContainer,
    required this.accent,
    required this.onAccent,
  });

  final Color container;
  final Color onContainer;
  final Color accent;
  final Color onAccent;

  factory DoneColors.of(Brightness b) {
    final s = ColorScheme.fromSeed(seedColor: _doneSeed, brightness: b);
    // Verde più vivo per "Serie fatta" e i completati.
    final vivid = ColorScheme.fromSeed(
      seedColor: _doneSeed,
      brightness: b,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    return DoneColors(
      container: s.primaryContainer,
      onContainer: s.onPrimaryContainer,
      accent: vivid.primary,
      onAccent: vivid.onPrimary,
    );
  }

  static DoneColors fromContext(BuildContext context) =>
      Theme.of(context).extension<DoneColors>()!;

  @override
  DoneColors copyWith({
    Color? container,
    Color? onContainer,
    Color? accent,
    Color? onAccent,
  }) => DoneColors(
    container: container ?? this.container,
    onContainer: onContainer ?? this.onContainer,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
  );

  @override
  DoneColors lerp(DoneColors? other, double t) {
    if (other == null) return this;
    return DoneColors(
      container: Color.lerp(container, other.container, t)!,
      onContainer: Color.lerp(onContainer, other.onContainer, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
    );
  }
}
