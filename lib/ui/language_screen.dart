import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import 'widgets/app_logo.dart';
import 'widgets/top_edge_bar.dart';

/// Primo avvio: scelta della lingua (si può cambiare in Impostazioni).
class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  AppLanguage? _selected;

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    final selected = _selected ?? settings.effectiveLanguage;
    final t = S(selected);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: TopEdgeBar.maybeOf(),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: AppLogo(size: 96)),
                  const SizedBox(height: 20),
                  Text(
                    'Scheda Palestra',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Scegli la lingua · Choose your language',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 28),
                  for (final lang in AppLanguage.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        shape: lang == selected
                            ? RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                                side: BorderSide(
                                  color: theme.colorScheme.primary,
                                  width: 2,
                                ),
                              )
                            : null,
                        child: ListTile(
                          contentPadding: const EdgeInsets.fromLTRB(
                            20,
                            8,
                            16,
                            8,
                          ),
                          title: Text(
                            lang.nativeName,
                            style: theme.textTheme.titleMedium,
                          ),
                          trailing: Icon(
                            lang == selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: lang == selected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.outline,
                          ),
                          onTap: () => setState(() => _selected = lang),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => settings.setLanguage(selected),
                    child: Text(t.continueLabel),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    t.languageChangeLater,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
