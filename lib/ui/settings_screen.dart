import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../data/settings.dart';
import '../legal/privacy_policy.dart';
import '../services/pro.dart';
import 'common.dart';
import 'privacy_screen.dart';
import 'pro_screen.dart';
import 'theme.dart';
import 'widgets/app_logo.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final pro = scope.pro;
    final settings = scope.settings;
    return ListenableBuilder(
      listenable: Listenable.merge([pro, settings]),
      builder: (context, _) {
        final theme = Theme.of(context);
        final isPro = pro.isPro;
        final accent = settings.effectiveAccent(isPro: isPro);
        return Scaffold(
          appBar: AppBar(title: const Text('Impostazioni')),
          body: ResponsiveBody(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                _ProCard(isPro: isPro),
                const _Section('Aspetto'),
                SegmentedButton<ThemeMode>(
                  expandedInsets: EdgeInsets.zero,
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('Automatico'),
                    ),
                    ButtonSegment(value: ThemeMode.light, label: Text('Chiaro')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Scuro')),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (s) => settings.setThemeMode(s.first),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Text('Colore', style: theme.textTheme.titleSmall),
                    if (!isPro) ...[const SizedBox(width: 8), const ProBadge()],
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  runSpacing: 10,
                  children: [
                    for (final a in AccentColor.values)
                      _ColorDot(
                        accent: a,
                        selected: a == accent,
                        locked: !isPro && !a.isFree,
                        onTap: () async {
                          if (!a.isFree &&
                              !await requirePro(context, ProReason.colors)) {
                            return;
                          }
                          settings.setAccent(a);
                        },
                      ),
                  ],
                ),
                const _Section('I tuoi dati'),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.backup_outlined),
                        title: const Text('Backup completo'),
                        subtitle: const Text('Schede e storico in un file'),
                        trailing: isPro ? null : const ProBadge(),
                        onTap: () async {
                          if (await requirePro(context, ProReason.backup) &&
                              context.mounted) {
                            exportBackupFlow(context);
                          }
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.file_open_outlined),
                        title: const Text('Importa da file'),
                        subtitle: const Text('Una scheda o un backup'),
                        onTap: () => importFromFileFlow(context),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                  child: Text(
                    'I tuoi dati restano solo su questo dispositivo: l\'app non '
                    'ha account e non raccoglie nessun dato.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                if (!pro.platformUnsupported) ...[
                  const _Section('Acquisti'),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: const Icon(Icons.restore),
                      title: const Text('Ripristina acquisti'),
                      subtitle: const Text(
                        'Se hai già comprato Pro con questo ID Apple',
                      ),
                      onTap: pro.busy
                          ? null
                          : () async {
                              final found = await pro.restore();
                              if (context.mounted) {
                                showMessage(
                                  context,
                                  found
                                      ? 'Acquisto ripristinato'
                                      : 'Nessun acquisto Pro trovato per questo ID Apple.',
                                );
                              }
                            },
                    ),
                  ),
                ],
                const _Section('Informazioni'),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.privacy_tip_outlined),
                        title: const Text('Privacy'),
                        subtitle: const Text('Nessun dato raccolto'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const PrivacyScreen()),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: const Text('Licenze open source'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => showLicensePage(
                          context: context,
                          applicationName: kAppName,
                          applicationLegalese: '© 2026 $kOwnerName',
                          applicationIcon: const Padding(
                            padding: EdgeInsets.all(12),
                            child: AppLogo(size: 64),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.mail_outline),
                        title: const Text('Contatti e assistenza'),
                        subtitle: const Text(kContactEmail),
                        trailing: const Icon(Icons.copy, size: 20),
                        onTap: () async {
                          await Clipboard.setData(
                            const ClipboardData(text: kContactEmail),
                          );
                          if (context.mounted) {
                            showMessage(context, 'Indirizzo email copiato');
                          }
                        },
                      ),
                    ],
                  ),
                ),
                if (kDebugMode) ...[
                  const _Section('Sviluppo'),
                  Card(
                    child: SwitchListTile(
                      title: const Text('Simula Pro'),
                      subtitle: const Text(
                        'Solo nelle build di sviluppo, non esiste nell\'app pubblicata',
                      ),
                      value: isPro,
                      onChanged: pro.debugSetPro,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

class _ProCard extends StatelessWidget {
  const _ProCard({required this.isPro});

  final bool isPro;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (isPro) {
      final done = DoneColors.fromContext(context);
      return Card(
        color: done.container,
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          leading: Icon(Icons.workspace_premium, color: done.onContainer, size: 32),
          title: Text(
            'Pro attivo',
            style: theme.textTheme.titleMedium?.copyWith(color: done.onContainer),
          ),
          subtitle: Text(
            kDeveloperPro
                ? 'Sbloccato su questo telefono (versione sviluppatore)'
                : 'Grazie per il supporto!',
            style: TextStyle(color: done.onContainer),
          ),
        ),
      );
    }
    return Card(
      color: scheme.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => requirePro(context, ProReason.general),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
          child: Row(
            children: [
              Icon(
                Icons.workspace_premium,
                color: scheme.onPrimaryContainer,
                size: 36,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Scheda Palestra Pro',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    Text(
                      'Schede illimitate, tutto lo storico, grafici avanzati, '
                      'backup e colori. Pagamento unico.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: scheme.onPrimaryContainer),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.accent,
    required this.selected,
    required this.locked,
    required this.onTap,
  });

  final AccentColor accent;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Colore come apparirebbe davvero nel tema.
    final color = ColorScheme.fromSeed(
      seedColor: accent.seed,
      brightness: theme.brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    ).primary;
    return Semantics(
      button: true,
      selected: selected,
      label: '${accent.label}${locked ? ', Pro' : ''}',
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? theme.colorScheme.onSurface : Colors.transparent,
                  width: 3,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check, color: Colors.white)
                  : locked
                  ? const Icon(Icons.lock_outline, color: Colors.white, size: 20)
                  : null,
            ),
            const SizedBox(height: 4),
            Text(accent.label, style: theme.textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}
