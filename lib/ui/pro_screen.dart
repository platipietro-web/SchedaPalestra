import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../services/pro.dart';
import 'common.dart';
import 'privacy_screen.dart';
import 'theme.dart';

/// Perché si sta mostrando la schermata Pro (per un titolo pertinente).
enum ProReason {
  general(null),
  plans(
    'Con la versione gratuita puoi avere ${FreeLimits.maxPlans} schede. '
    'Con Pro non hai limiti.',
  ),
  history(
    'La versione gratuita mostra gli ultimi ${FreeLimits.historyDays} giorni. '
    'I tuoi allenamenti più vecchi sono al sicuro: con Pro li rivedi tutti.',
  ),
  charts('Massimale stimato e volume sono grafici Pro.'),
  backup('Il backup completo di schede e storico fa parte di Pro.'),
  colors('I colori dell\'app fanno parte di Pro.');

  const ProReason(this.message);

  final String? message;
}

/// Se Pro è attivo ritorna subito true; altrimenti mostra la schermata Pro
/// e ritorna true solo se l'utente lo ha acquistato.
Future<bool> requirePro(BuildContext context, ProReason reason) async {
  final pro = AppScope.of(context).pro;
  if (pro.isPro) return true;
  await Navigator.push<void>(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => ProScreen(reason: reason),
    ),
  );
  return pro.isPro;
}

/// Ritorna true se si può aggiungere una scheda (sotto il limite o Pro).
Future<bool> canAddPlan(BuildContext context) async {
  final scope = AppScope.of(context);
  if (scope.pro.isPro || scope.state.plans.length < FreeLimits.maxPlans) {
    return true;
  }
  return requirePro(context, ProReason.plans);
}

class ProScreen extends StatelessWidget {
  const ProScreen({super.key, this.reason = ProReason.general});

  final ProReason reason;

  @override
  Widget build(BuildContext context) {
    final pro = AppScope.of(context).pro;
    return ListenableBuilder(
      listenable: pro,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Chiudi',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: pro.isPro ? const _Thanks() : _Offer(reason: reason, pro: pro),
      ),
    );
  }
}

class _Offer extends StatelessWidget {
  const _Offer({required this.reason, required this.pro});

  final ProReason reason;
  final ProStore pro;

  static const _benefits = <(ProReason, IconData, String, String)>[
    (
      ProReason.plans,
      Icons.library_add_outlined,
      'Schede illimitate',
      'Una per ogni periodo, obiettivo o allenatore.',
    ),
    (
      ProReason.history,
      Icons.history,
      'Tutto lo storico',
      'Ogni allenamento dal primo giorno, non solo gli ultimi '
          '${FreeLimits.historyDays} giorni.',
    ),
    (
      ProReason.charts,
      Icons.insights,
      'Grafici avanzati',
      'Massimale stimato e volume per ogni esercizio.',
    ),
    (
      ProReason.backup,
      Icons.backup_outlined,
      'Backup completo',
      'Schede e storico in un file, per cambiare telefono o usarli sul PC.',
    ),
    (
      ProReason.colors,
      Icons.palette_outlined,
      'Colori dell\'app',
      'Scegli il colore che preferisci.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Il vantaggio legato al motivo per cui si è arrivati qui va in cima.
    final benefits = [
      ..._benefits.where((b) => b.$1 == reason),
      ..._benefits.where((b) => b.$1 != reason),
    ];

    return Column(
      children: [
        Expanded(
          child: ResponsiveBody(
            maxWidth: 560,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              children: [
                Center(
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [scheme.primaryContainer, scheme.primary],
                      ),
                    ),
                    child: Icon(
                      Icons.workspace_premium,
                      size: 48,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Scheda Palestra Pro',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  reason.message ?? 'Sblocca tutto, per sempre.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                for (final (r, icon, title, subtitle) in benefits)
                  _Benefit(
                    icon: icon,
                    title: title,
                    subtitle: subtitle,
                    highlighted: r == reason,
                  ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: DoneColors.fromContext(context).container,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.favorite_outline,
                        color: DoneColors.fromContext(context).onContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Sempre gratis: allenamento, timer di recupero, peso '
                          'proposto e condivisione delle schede.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: DoneColors.fromContext(context).onContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        _BuyBar(pro: pro),
      ],
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.highlighted,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
      decoration: BoxDecoration(
        color: highlighted
            ? scheme.primaryContainer
            : Surfaces.fromContext(context).card,
        borderRadius: BorderRadius.circular(16),
        border: highlighted
            ? null
            : Border.all(color: Surfaces.fromContext(context).border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: highlighted
                  ? scheme.surface
                  : Surfaces.fromContext(context).inset,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: scheme.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: highlighted ? scheme.onPrimaryContainer : null,
                  ),
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: highlighted
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BuyBar extends StatelessWidget {
  const _BuyBar({required this.pro});

  final ProStore pro;

  Future<void> _buy(BuildContext context) async {
    final result = await pro.buy();
    if (!context.mounted) return;
    switch (result) {
      case PurchaseResult.purchased:
      case PurchaseResult.cancelled:
        break;
      case PurchaseResult.pending:
        showMessage(
          context,
          'Acquisto in attesa di approvazione: Pro si attiverà da solo.',
        );
      case PurchaseResult.failed:
        showMessage(context, 'Acquisto non riuscito. Riprova tra poco.');
      case PurchaseResult.unavailable:
        showMessage(context, 'Il negozio non è disponibile in questo momento.');
    }
  }

  Future<void> _restore(BuildContext context) async {
    final found = await pro.restore();
    if (!context.mounted) return;
    showMessage(
      context,
      found
          ? 'Acquisto ripristinato'
          : 'Nessun acquisto Pro trovato per questo ID Apple.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final caption = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    final List<Widget> children;
    if (pro.platformUnsupported) {
      children = [
        Text(
          'Pro si acquista dall\'app Scheda Palestra per iPhone.',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleSmall,
        ),
      ];
    } else {
      children = [
        FilledButton(
          onPressed: pro.canPurchase && !pro.busy ? () => _buy(context) : null,
          child: pro.busy
              ? const SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              : Text(
                  pro.price == null ? 'Sblocca Pro' : 'Sblocca Pro · ${pro.price}',
                ),
        ),
        const SizedBox(height: 8),
        Text(
          pro.canPurchase
              ? 'Pagamento unico, nessun abbonamento. Vale su tutti i tuoi '
                    'dispositivi con lo stesso ID Apple.'
              : 'Il negozio non è raggiungibile in questo momento. Riprova più tardi.',
          textAlign: TextAlign.center,
          style: caption,
        ),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton(
              onPressed: pro.busy ? null : () => _restore(context),
              child: const Text('Ripristina acquisti'),
            ),
            Text('·', style: caption),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PrivacyScreen()),
              ),
              child: const Text('Privacy'),
            ),
          ],
        ),
      ];
    }

    return Material(
      color: Surfaces.fromContext(context).card,
      shape: Border(top: BorderSide(color: Surfaces.fromContext(context).border)),
      child: SafeArea(
        top: false,
        child: ResponsiveBody(
          maxWidth: 560,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...children,
                if (kDebugMode)
                  TextButton(
                    onPressed: () => pro.debugSetPro(true),
                    child: const Text('Simula acquisto (solo sviluppo)'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Thanks extends StatelessWidget {
  const _Thanks();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = DoneColors.fromContext(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.6, end: 1),
              duration: const Duration(milliseconds: 500),
              curve: Curves.elasticOut,
              builder: (context, s, child) =>
                  Transform.scale(scale: s, child: child),
              child: CircleAvatar(
                radius: 44,
                backgroundColor: done.accent,
                child: Icon(Icons.check_rounded, size: 52, color: done.onAccent),
              ),
            ),
            const SizedBox(height: 20),
            Text('Pro attivo', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'Grazie per il supporto! Ora hai tutto sbloccato.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Continua'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Piccola etichetta "PRO" accanto alle funzioni a pagamento.
class ProBadge extends StatelessWidget {
  const ProBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'PRO',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: scheme.onPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
