import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../legal/privacy_policy.dart';
import 'common.dart';

/// Informativa sulla privacy, leggibile anche offline.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final policy = privacyPolicyFor(S.of(context).lang.code);
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy')),
      body: ResponsiveBody(
        child: SelectionArea(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              40 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Text(policy.title, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                '${policy.lastUpdateLabel}: ${policy.lastUpdate}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: _RichParagraph(
                  policy.summary,
                  color: scheme.onSecondaryContainer,
                ),
              ),
              for (final section in policy.sections) ...[
                const SizedBox(height: 24),
                Text(section.title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                for (final p in section.paragraphs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: p.startsWith('• ')
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(left: 4, right: 10),
                                child: Text('•'),
                              ),
                              Expanded(child: _RichParagraph(p.substring(2))),
                            ],
                          )
                        : _RichParagraph(p),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RichParagraph extends StatelessWidget {
  const _RichParagraph(this.text, {this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: color, height: 1.45);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          for (final (part, bold) in splitBold(text))
            TextSpan(
              text: part,
              style: bold ? const TextStyle(fontWeight: FontWeight.w700) : null,
            ),
        ],
      ),
    );
  }
}
