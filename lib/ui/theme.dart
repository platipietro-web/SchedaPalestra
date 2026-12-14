import 'package:flutter/material.dart';

/// Raggio delle card principali.
const double kRadius = 20;

// =============================================================================
// Sistema visivo
//
// - Neutri "pietra" (grigi caldi), uguali per tutti i colori dell'app: fondo
//   leggermente grigio, card bianche con filo sottile (in scuro: quasi nero,
//   card grafite).
// - Un solo colore d'accento, vivo e uguale al colore scelto: azioni
//   principali, esercizio in corso, progressi, timer. Le versioni tenui
//   (contenitori) sono lo stesso colore sfumato sul bianco/nero, senza
//   virate di tono.
// - Verde solo per ciò che è fatto (serie, esercizi completati).
// - Inter con una scala tipografica stretta: titoli pesanti, testo leggibile,
//   numeri a larghezza fissa dove cambiano (timer, pesi).

/// Colori neutri dell'app.
class _Neutrals {
  const _Neutrals({
    required this.page,
    required this.card,
    required this.raised,
    required this.inset,
    required this.border,
    required this.strongBorder,
    required this.text,
    required this.muted,
    required this.faint,
  });

  /// Fondo delle schermate.
  final Color page;

  /// Card e pannelli.
  final Color card;

  /// Superfici sopra le card: dialoghi, menu, bottom sheet (in scuro un po'
  /// più chiare delle card, come vuole la profondità).
  final Color raised;

  /// Riquadri dentro le card (pannello della serie, chip neutre).
  final Color inset;

  final Color border;
  final Color strongBorder;
  final Color text;
  final Color muted;
  final Color faint;

  static const light = _Neutrals(
    page: Color(0xFFF2F1EF),
    card: Color(0xFFFFFFFF),
    raised: Color(0xFFFFFFFF),
    inset: Color(0xFFF5F4F2),
    border: Color(0xFFE6E2DE),
    strongBorder: Color(0xFFD3CEC9),
    text: Color(0xFF1C1917),
    muted: Color(0xFF6B6460),
    faint: Color(0xFFA8A29E),
  );

  static const dark = _Neutrals(
    page: Color(0xFF0F0E0D),
    card: Color(0xFF1C1A18),
    raised: Color(0xFF262321),
    inset: Color(0xFF292624),
    border: Color(0xFF2E2A28),
    strongBorder: Color(0xFF45403C),
    text: Color(0xFFF5F4F2),
    muted: Color(0xFFA8A29E),
    faint: Color(0xFF6B6460),
  );
}

/// Accento dal colore scelto: pieno per le azioni, tenue per i fondi.
({Color primary, Color onPrimary, Color container, Color onContainer}) _brand(
  Color seed,
  Brightness brightness,
  _Neutrals n,
) {
  if (brightness == Brightness.light) {
    return (
      primary: seed,
      onPrimary: Colors.white,
      container: Color.alphaBlend(seed.withValues(alpha: 0.11), n.card),
      onContainer: Color.lerp(seed, Colors.black, 0.42)!,
    );
  }
  // In scuro il colore si schiarisce appena; se resta troppo scuro sul nero
  // (es. grafite) diventa un grigio chiaro con il testo scuro.
  var primary = Color.lerp(seed, Colors.white, 0.1)!;
  var onPrimary = Colors.white;
  if (primary.computeLuminance() < 0.12) {
    primary = Color.lerp(seed, Colors.white, 0.62)!;
    onPrimary = n.page;
  }
  return (
    primary: primary,
    onPrimary: onPrimary,
    container: Color.alphaBlend(primary.withValues(alpha: 0.2), n.card),
    onContainer: Color.lerp(primary, Colors.white, 0.45)!,
  );
}

/// Colore principale (e colore del testo sopra) che avrà l'app con questo
/// colore scelto: per le anteprime dei colori in Impostazioni.
({Color primary, Color onPrimary}) accentPreview(
  Color seed,
  Brightness brightness,
) {
  final b = _brand(
    seed,
    brightness,
    brightness == Brightness.dark ? _Neutrals.dark : _Neutrals.light,
  );
  return (primary: b.primary, onPrimary: b.onPrimary);
}

ThemeData buildTheme(
  Brightness brightness, {
  Color seed = const Color(0xFFE8590C), // arancio "energia"
}) {
  final isDark = brightness == Brightness.dark;
  final n = isDark ? _Neutrals.dark : _Neutrals.light;
  final brand = _brand(seed, brightness, n);
  // Toni di supporto (terziario: superserie, riscaldamento e drop; errore)
  // dallo schema di Material, il resto è definito qui.
  final base = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
  );
  final scheme = base.copyWith(
    primary: brand.primary,
    onPrimary: brand.onPrimary,
    primaryContainer: brand.container,
    onPrimaryContainer: brand.onContainer,
    // Pulsanti tonali, segmenti e chip selezionati: tinta dell'accento.
    secondaryContainer: brand.container,
    onSecondaryContainer: brand.onContainer,
    surface: n.card,
    onSurface: n.text,
    onSurfaceVariant: n.muted,
    surfaceDim: n.page,
    surfaceBright: n.raised,
    surfaceContainerLowest: n.card,
    surfaceContainerLow: n.card,
    surfaceContainer: n.raised,
    surfaceContainerHigh: n.raised,
    surfaceContainerHighest: n.inset,
    surfaceTint: Colors.transparent,
    outline: n.faint,
    outlineVariant: n.border,
    inverseSurface: isDark ? const Color(0xFFEDEBE8) : const Color(0xFF1F1C1A),
    onInverseSurface: isDark ? n.page : const Color(0xFFF5F4F2),
    inversePrimary: isDark
        ? Color.lerp(seed, Colors.black, 0.15)!
        : Color.lerp(seed, Colors.white, 0.35)!,
    shadow: Colors.black,
    scrim: Colors.black,
  );
  final surfaces = Surfaces(
    page: n.page,
    card: n.card,
    border: n.border,
    inset: n.inset,
    raised: n.raised,
    strongBorder: n.strongBorder,
  );
  final done = DoneColors.of(brightness);

  final typography = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'Inter',
  ).textTheme;
  TextStyle? style(
    TextStyle? s,
    double size,
    FontWeight weight, {
    double spacing = 0,
    double? height,
  }) => s?.copyWith(
    fontSize: size,
    fontWeight: weight,
    letterSpacing: spacing,
    height: height,
    color: n.text,
  );
  final text = typography.copyWith(
    displaySmall: style(
      typography.displaySmall,
      40,
      FontWeight.w800,
      spacing: -1.2,
      height: 1.05,
    ),
    headlineLarge: style(
      typography.headlineLarge,
      32,
      FontWeight.w800,
      spacing: -0.9,
      height: 1.1,
    ),
    headlineMedium: style(
      typography.headlineMedium,
      28,
      FontWeight.w800,
      spacing: -0.7,
      height: 1.15,
    ),
    headlineSmall: style(
      typography.headlineSmall,
      23,
      FontWeight.w700,
      spacing: -0.45,
      height: 1.2,
    ),
    titleLarge: style(
      typography.titleLarge,
      20,
      FontWeight.w700,
      spacing: -0.35,
      height: 1.25,
    ),
    titleMedium: style(
      typography.titleMedium,
      16.5,
      FontWeight.w600,
      spacing: -0.15,
      height: 1.3,
    ),
    titleSmall: style(
      typography.titleSmall,
      14.5,
      FontWeight.w600,
      spacing: -0.05,
      height: 1.3,
    ),
    bodyLarge: style(
      typography.bodyLarge,
      16,
      FontWeight.w400,
      spacing: -0.1,
      height: 1.45,
    ),
    bodyMedium: style(
      typography.bodyMedium,
      14.5,
      FontWeight.w400,
      spacing: -0.05,
      height: 1.4,
    ),
    bodySmall: style(typography.bodySmall, 12.5, FontWeight.w400, height: 1.35),
    labelLarge: style(
      typography.labelLarge,
      15,
      FontWeight.w600,
      spacing: -0.1,
    ),
    labelMedium: style(typography.labelMedium, 12.5, FontWeight.w600),
    labelSmall: style(typography.labelSmall, 11, FontWeight.w700, spacing: 0.5),
  );
  // Colori secondari del testo dove Material li prevede tenui.
  final themedText = text.copyWith(
    bodySmall: text.bodySmall?.copyWith(color: n.muted),
  );

  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(kRadius),
    side: BorderSide(color: n.border),
  );
  const buttonSize = Size(64, 52);
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  final buttonText = text.titleMedium?.copyWith(
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: 'Inter',
    textTheme: themedText,
    extensions: [done, surfaces],
    scaffoldBackgroundColor: n.page,
    canvasColor: n.page,
    dividerColor: n.border,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: n.page,
      foregroundColor: n.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      // Quando il contenuto scorre sotto: filo d'ombra appena visibile.
      scrolledUnderElevation: 1,
      shadowColor: Colors.black.withValues(alpha: isDark ? 0.6 : 0.18),
      centerTitle: false,
      titleSpacing: 16,
      titleTextStyle: text.titleLarge?.copyWith(
        fontSize: 19,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      iconTheme: IconThemeData(color: n.text, size: 24),
      actionsIconTheme: IconThemeData(color: n.text, size: 24),
    ),
    cardTheme: CardThemeData(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: n.card,
      surfaceTintColor: Colors.transparent,
      shape: shape,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      showDragHandle: true,
      backgroundColor: n.raised,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: n.strongBorder,
      dragHandleSize: const Size(36, 5),
      modalBarrierColor: Colors.black.withValues(alpha: isDark ? 0.6 : 0.35),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: n.raised,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      titleTextStyle: text.titleLarge,
      contentTextStyle: text.bodyMedium?.copyWith(color: n.muted),
      barrierColor: Colors.black.withValues(alpha: isDark ? 0.6 : 0.35),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: n.raised,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: isDark ? 0.7 : 0.25),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isDark ? BorderSide(color: n.border) : BorderSide.none,
      ),
      textStyle: text.bodyLarge,
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(n.raised),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    ),
    dividerTheme: DividerThemeData(color: n.border, thickness: 1, space: 1),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      iconColor: n.muted,
      titleTextStyle: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      subtitleTextStyle: text.bodyMedium?.copyWith(color: n.muted),
      minVerticalPadding: 10,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: buttonText,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        // Azioni secondarie neutre: l'accento resta per quella principale.
        foregroundColor: n.text,
        backgroundColor: n.card,
        side: BorderSide(color: n.strongBorder),
        textStyle: buttonText?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: buttonShape,
        textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 3,
      focusElevation: 3,
      hoverElevation: 4,
      highlightElevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      extendedTextStyle: buttonText,
      extendedPadding: const EdgeInsetsDirectional.fromSTEB(18, 0, 22, 0),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: text.bodyMedium?.copyWith(
        color: scheme.onInverseSurface,
        fontWeight: FontWeight.w500,
      ),
      actionTextColor: scheme.inversePrimary,
      elevation: 6,
      insetPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: n.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: text.bodyLarge?.copyWith(color: n.muted),
      floatingLabelStyle: text.bodyMedium?.copyWith(
        color: n.muted,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: text.bodyLarge?.copyWith(color: n.faint),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: n.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: n.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: n.card,
      selectedColor: brand.container,
      side: WidgetStateBorderSide.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.selected)
              ? scheme.primary.withValues(alpha: 0.5)
              : n.border,
        ),
      ),
      labelStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      checkmarkColor: brand.onContainer,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
        textStyle: WidgetStatePropertyAll(
          text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? brand.container : n.card,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? brand.onContainer : n.text,
        ),
        side: WidgetStatePropertyAll(BorderSide(color: n.border)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: n.text,
      unselectedLabelColor: n.muted,
      indicatorColor: scheme.primary,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: n.border,
      labelStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      unselectedLabelStyle: text.titleSmall,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
      indicator: UnderlineTabIndicator(
        borderRadius: BorderRadius.circular(2),
        borderSide: BorderSide(color: scheme.primary, width: 3),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.primary.withValues(alpha: 0.16),
      circularTrackColor: scheme.primary.withValues(alpha: 0.16),
    ),
    switchTheme: SwitchThemeData(
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? Colors.transparent
            : n.strongBorder,
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: scheme.inverseSurface,
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: text.bodySmall?.copyWith(color: scheme.onInverseSurface),
    ),
  );
}

/// Superfici dell'app: sfondo delle schermate leggermente grigio, card
/// chiare con bordo sottile, pannelli interni appena più scuri delle card.
class Surfaces extends ThemeExtension<Surfaces> {
  const Surfaces({
    required this.page,
    required this.card,
    required this.border,
    required this.inset,
    required this.raised,
    required this.strongBorder,
  });

  final Color page;
  final Color card;
  final Color border;
  final Color inset;

  /// Dialoghi, menu e bottom sheet.
  final Color raised;

  /// Bordo più marcato (pulsanti secondari, campi).
  final Color strongBorder;

  static Surfaces fromContext(BuildContext context) =>
      Theme.of(context).extension<Surfaces>()!;

  /// Ombra morbida delle card in rilievo (solo tema chiaro).
  static List<BoxShadow> softShadow(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const []
      : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ];

  @override
  Surfaces copyWith({
    Color? page,
    Color? card,
    Color? border,
    Color? inset,
    Color? raised,
    Color? strongBorder,
  }) => Surfaces(
    page: page ?? this.page,
    card: card ?? this.card,
    border: border ?? this.border,
    inset: inset ?? this.inset,
    raised: raised ?? this.raised,
    strongBorder: strongBorder ?? this.strongBorder,
  );

  @override
  Surfaces lerp(Surfaces? other, double t) {
    if (other == null) return this;
    return Surfaces(
      page: Color.lerp(page, other.page, t)!,
      card: Color.lerp(card, other.card, t)!,
      border: Color.lerp(border, other.border, t)!,
      inset: Color.lerp(inset, other.inset, t)!,
      raised: Color.lerp(raised, other.raised, t)!,
      strongBorder: Color.lerp(strongBorder, other.strongBorder, t)!,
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
    final n = b == Brightness.dark ? _Neutrals.dark : _Neutrals.light;
    if (b == Brightness.light) {
      const accent = Color(0xFF1E9E57);
      return DoneColors(
        container: Color.alphaBlend(accent.withValues(alpha: 0.09), n.card),
        onContainer: const Color(0xFF146A3B),
        accent: accent,
        onAccent: Colors.white,
      );
    }
    const accent = Color(0xFF3CCB7F);
    return DoneColors(
      container: Color.alphaBlend(accent.withValues(alpha: 0.13), n.card),
      onContainer: const Color(0xFF8EE3B6),
      accent: accent,
      onAccent: const Color(0xFF07210F),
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
