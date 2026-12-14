import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../services/rest_timer.dart';
import '../theme.dart';

/// Pannello in basso con il conto alla rovescia del recupero.
class RestTimerBar extends StatelessWidget {
  const RestTimerBar({super.key, required this.rest});

  final RestTimer rest;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: rest,
      builder: (context, _) {
        final Widget content;
        if (rest.isRunning) {
          content = _Running(rest: rest, key: const ValueKey('run'));
        } else if (rest.justFinished) {
          content = _Finished(rest: rest, key: const ValueKey('end'));
        } else {
          content = const SizedBox(
            width: double.infinity,
            key: ValueKey('off'),
          );
        }
        return AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: content,
          ),
        );
      },
    );
  }
}

/// Colori del pannello del recupero: scuro e ben leggibile da lontano (in
/// chiaro quasi nero, in scuro grafite con un filo in alto).
({Color ink, Color onInk}) _inkColors(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return dark
      ? (
          ink: Surfaces.fromContext(context).raised,
          onInk: Theme.of(context).colorScheme.onSurface,
        )
      : (ink: const Color(0xFF1F1C1A), onInk: Colors.white);
}

class _Panel extends StatelessWidget {
  const _Panel({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: color,
      elevation: 12,
      shadowColor: Colors.black.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        side: dark
            ? BorderSide(color: Surfaces.fromContext(context).strongBorder)
            : BorderSide.none,
      ),
      child: SafeArea(
        top: false,
        // heightFactor 1: il pannello è alto quanto il contenuto (un Center
        // normale occuperebbe tutta l'altezza disponibile).
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _Running extends StatelessWidget {
  const _Running({super.key, required this.rest});

  final RestTimer rest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (:ink, :onInk) = _inkColors(context);
    const ring = 88.0;
    return _Panel(
      color: ink,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              SizedBox.square(
                dimension: ring,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.square(
                      dimension: ring,
                      child: CircularProgressIndicator(
                        value: rest.fraction,
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        color: scheme.primary,
                        backgroundColor: onInk.withValues(alpha: 0.12),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          formatClock(rest.remaining),
                          semanticsLabel: S
                              .of(context)
                              .restSemantics(rest.remaining.inSeconds),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: onInk,
                            letterSpacing: -0.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      S.of(context).rest,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: onInk,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (rest.label.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        S.of(context).thenLabel(rest.label),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: onInk.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _SmallButton(
                  label: '−15s',
                  onPressed: () => rest.add(-15),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SmallButton(
                  label: '+15s',
                  onPressed: () => rest.add(15),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SmallButton(
                  label: S.of(context).skip,
                  icon: Icons.skip_next_rounded,
                  accent: true,
                  onPressed: rest.skip,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.accent = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback onPressed;

  /// "Salta": l'azione più usata, nel colore principale.
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (ink: _, :onInk) = _inkColors(context);
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        backgroundColor: accent
            ? scheme.primary
            : onInk.withValues(alpha: 0.12),
        foregroundColor: accent ? scheme.onPrimary : onInk,
        textStyle: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20),
              const SizedBox(width: 4),
            ],
            Text(label),
          ],
        ),
      ),
    );
  }
}

class _Finished extends StatelessWidget {
  const _Finished({super.key, required this.rest});

  final RestTimer rest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = DoneColors.fromContext(context);
    return _Panel(
      color: done.accent,
      child: Row(
        children: [
          Icon(Icons.bolt_rounded, size: 44, color: done.onAccent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  S.of(context).liveRestOver,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: done.onAccent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (rest.label.isNotEmpty)
                  Text(
                    rest.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: done.onAccent.withValues(alpha: 0.9),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: S.of(context).close,
            onPressed: rest.skip,
            icon: Icon(Icons.close, color: done.onAccent),
          ),
        ],
      ),
    );
  }
}
