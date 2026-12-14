import 'package:flutter/material.dart';

/// Piccoli componenti grafici condivisi dalle schermate: stessi margini,
/// stessi pesi del testo, stessi raggi ovunque.

/// Titolo di una sezione della schermata ("Scegli il giorno di oggi").
class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(4, 8, 4, 10),
  });

  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Etichetta piccola e arrotondata: "Prossimo", "In corso", "ADESSO".
class Pill extends StatelessWidget {
  const Pill(
    this.text, {
    super.key,
    required this.color,
    required this.onColor,
    this.icon,
    this.strong = false,
  });

  final String text;
  final Color color;
  final Color onColor;
  final IconData? icon;

  /// Maiuscoletto più marcato (per gli stati: "ADESSO").
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(icon == null ? 9 : 7, 3, 9, 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: onColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  (strong
                          ? theme.textTheme.labelSmall
                          : theme.textTheme.labelMedium)
                      ?.copyWith(
                        color: onColor,
                        fontWeight: strong ? FontWeight.w800 : FontWeight.w700,
                        letterSpacing: strong ? 0.8 : 0,
                      ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cerchio con icona (avvia un giorno, aggiungi): pieno per l'azione
/// consigliata, tenue per le altre.
class RoundIcon extends StatelessWidget {
  const RoundIcon({
    super.key,
    required this.icon,
    this.filled = true,
    this.size = 48,
  });

  final IconData icon;
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? scheme.primary : scheme.primaryContainer,
      ),
      child: Icon(
        icon,
        size: size * 0.58,
        color: filled ? scheme.onPrimary : scheme.primary,
      ),
    );
  }
}
