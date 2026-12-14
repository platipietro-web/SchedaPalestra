import 'package:flutter/material.dart';

import '../platform/web_safe_area.dart';
import '../theme.dart';

/// Barra superiore a tinta unita per le schermate senza AppBar.
///
/// Su iPhone (iOS 26) la web app aperta dalla Home parte subito sotto la
/// barra di stato e il sistema sfoca i primi ~15–17 pt della pagina: una
/// lista che scorre fin lì apparirebbe sfocata. Questa barra occupa l'area
/// della barra di stato più 20 pt, con fondo pieno, filo e ombra leggera
/// (nessuna sfumatura); il contenuto comincia sotto.
///
/// Si usa come `Scaffold.appBar`, tramite [maybeOf]: altrove (computer,
/// Android, app iOS nativa) non c'è e il layout resta quello di sempre.
class TopEdgeBar extends StatelessWidget implements PreferredSizeWidget {
  const TopEdgeBar({super.key});

  /// Spazio sotto la barra di stato: copre la fascia sfocata da iOS.
  static const double extent = 20;

  /// La barra solo dove serve (web su iPhone), altrimenti null.
  static PreferredSizeWidget? maybeOf() => isIosWeb ? const TopEdgeBar() : null;

  // Scaffold aggiunge da sé il margine della barra di stato.
  @override
  Size get preferredSize => const Size.fromHeight(extent);

  @override
  Widget build(BuildContext context) {
    final surfaces = Surfaces.fromContext(context);
    return IgnorePointer(
      child: Container(
        height: MediaQuery.paddingOf(context).top + extent,
        decoration: BoxDecoration(
          color: surfaces.page,
          border: Border(bottom: BorderSide(color: surfaces.border)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      ),
    );
  }
}
