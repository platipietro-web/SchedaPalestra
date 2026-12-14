import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../data/settings.dart';
import '../l10n/strings.dart';
import '../legal/privacy_policy.dart';
import '../services/health.dart';
import '../services/pro.dart';
import 'common.dart';
import 'privacy_screen.dart';
import 'pro_screen.dart';
import 'theme.dart';
import 'widgets/app_logo.dart';
import 'widgets/ui_kit.dart';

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
        final t = S.of(context);
        final isPro = pro.isPro;
        final accent = settings.effectiveAccent(isPro: isPro);
        return Scaffold(
          appBar: AppBar(title: Text(t.settings)),
          body: ResponsiveBody(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                32 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                _ProCard(isPro: isPro),
                _Section(t.language),
                SegmentedButton<AppLanguage>(
                  expandedInsets: EdgeInsets.zero,
                  showSelectedIcon: false,
                  segments: [
                    for (final l in AppLanguage.values)
                      ButtonSegment(value: l, label: Text(l.nativeName)),
                  ],
                  selected: {settings.effectiveLanguage},
                  onSelectionChanged: (s) => settings.setLanguage(s.first),
                ),
                _Section(t.appearance),
                SegmentedButton<ThemeMode>(
                  expandedInsets: EdgeInsets.zero,
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text(t.themeAuto),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text(t.themeLight),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text(t.themeDark),
                    ),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (s) => settings.setThemeMode(s.first),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Text(t.color, style: theme.textTheme.titleSmall),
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
                if (HealthService.instance.isSupported) ...[
                  _Section(t.appleHealth),
                  const _HealthTile(),
                ],
                _Section(t.yourData),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.backup_outlined),
                        title: Text(t.fullBackup),
                        subtitle: Text(t.fullBackupSubtitle),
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
                        title: Text(t.importFromFile),
                        subtitle: Text(t.planOrBackup),
                        onTap: () => importFromFileFlow(context),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                  child: Text(
                    t.dataStaysHere,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                if (!pro.platformUnsupported) ...[
                  _Section(t.purchases),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: const Icon(Icons.restore),
                      title: Text(t.restorePurchases),
                      subtitle: Text(t.restorePurchasesSubtitle),
                      onTap: pro.busy
                          ? null
                          : () async {
                              final found = await pro.restore();
                              if (context.mounted) {
                                showMessage(
                                  context,
                                  found
                                      ? t.purchaseRestored
                                      : t.noPurchaseFound,
                                );
                              }
                            },
                    ),
                  ),
                ],
                _Section(t.information),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.privacy_tip_outlined),
                        title: const Text('Privacy'),
                        subtitle: Text(t.noDataCollected),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PrivacyScreen(),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: Text(t.openSourceLicenses),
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
                        title: Text(t.contactSupport),
                        subtitle: const Text(kContactEmail),
                        trailing: const Icon(Icons.copy, size: 20),
                        onTap: () async {
                          await Clipboard.setData(
                            const ClipboardData(text: kContactEmail),
                          );
                          if (context.mounted) {
                            showMessage(context, t.emailCopied);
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
                        "Solo nelle build di sviluppo, non esiste nell'app pubblicata",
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
    return SectionHeader(
      title,
      padding: const EdgeInsets.fromLTRB(4, 26, 4, 10),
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
          leading: Icon(
            Icons.workspace_premium,
            color: done.onContainer,
            size: 32,
          ),
          title: Text(
            S.of(context).proActive,
            style: theme.textTheme.titleMedium?.copyWith(
              color: done.onContainer,
            ),
          ),
          subtitle: Text(
            kDeveloperPro
                ? S.of(context).proDeveloper
                : S.of(context).thanksForSupport,
            style: TextStyle(color: done.onContainer),
          ),
        ),
      );
    }
    final on = scheme.onPrimary;
    return Card(
      color: scheme.primary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => requirePro(context, ProReason.general),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: on.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.workspace_premium, color: on, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Scheda Palestra Pro',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: on,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      S.of(context).proCardText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: on.withValues(alpha: 0.88),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: on),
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
    final (primary: color, :onPrimary) = accentPreview(
      accent.seed,
      theme.brightness,
    );
    return Semantics(
      button: true,
      selected: selected,
      label: '${S.of(context).accentName(accent.name)}${locked ? ', Pro' : ''}',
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
                  color: selected
                      ? theme.colorScheme.onSurface
                      : Colors.transparent,
                  width: 3,
                ),
              ),
              child: selected
                  ? Icon(Icons.check_rounded, color: onPrimary)
                  : locked
                  ? Icon(
                      Icons.lock_outline_rounded,
                      color: onPrimary.withValues(alpha: 0.9),
                      size: 20,
                    )
                  : null,
            ),
            const SizedBox(height: 4),
            Text(
              S.of(context).accentName(accent.name),
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Interruttore "Salva gli allenamenti in Salute". Quando si accende chiede
/// il permesso; se l'utente lo nega l'interruttore torna spento.
class _HealthTile extends StatefulWidget {
  const _HealthTile();

  @override
  State<_HealthTile> createState() => _HealthTileState();
}

class _HealthTileState extends State<_HealthTile> {
  bool _busy = false;

  Future<void> _toggle(bool on) async {
    final settings = AppScope.of(context).settings;
    final t = S.of(context);
    if (!on) {
      settings.setHealthEnabled(false);
      return;
    }
    setState(() => _busy = true);
    final ok = await HealthService.instance.requestAuthorization();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      settings.setHealthEnabled(true);
      showMessage(context, t.healthEnabledMessage);
    } else {
      showMessage(context, t.healthDenied);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    final t = S.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        secondary: const Icon(Icons.favorite_outline),
        title: Text(t.saveToHealth),
        subtitle: Text(t.saveToHealthSubtitle),
        value: settings.healthEnabled,
        onChanged: _busy ? null : _toggle,
      ),
    );
  }
}
