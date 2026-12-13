import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/plan_link.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import 'common.dart';

/// Mostra il QR di una scheda (o avvisa se è troppo lunga per un QR).
Future<void> showPlanQr(BuildContext context, WorkoutPlan plan) async {
  final link = PlanLink.encode(plan);
  if (!PlanLink.fitsInQr(link)) {
    final t = S.of(context);
    final share = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.qrTitle),
        content: Text(t.qrTooBig),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(t.shareAsFile),
          ),
        ],
      ),
    );
    if (share == true && context.mounted) exportPlanFlow(context, plan);
    return;
  }
  await Navigator.push<void>(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => PlanQrScreen(plan: plan, link: link),
    ),
  );
}

class PlanQrScreen extends StatelessWidget {
  const PlanQrScreen({super.key, required this.plan, required this.link});

  final WorkoutPlan plan;
  final String link;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final t = S.of(context);
    final exercises = plan.days.fold(0, (n, d) => n + d.exercises.length);
    return Scaffold(
      appBar: AppBar(title: Text(t.qrTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    plan.name,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${t.daysCount(plan.days.length)} · ${t.exercisesCount(exercises)}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Sempre nero su bianco, anche col tema scuro: le fotocamere
                  // leggono meglio i QR "classici".
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Semantics(
                        label: t.qrSemantics(plan.name),
                        child: QrImageView(
                          data: link,
                          errorCorrectionLevel: QrErrorCorrectLevel.L,
                          backgroundColor: Colors.white,
                          padding: EdgeInsets.zero,
                          eyeStyle: const QrEyeStyle(
                            eyeShape: QrEyeShape.square,
                            color: Colors.black,
                          ),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.square,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.photo_camera_outlined, color: scheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          t.qrHowTo,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    t.qrNeedsApp,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Builder(
                    builder: (context) => OutlinedButton.icon(
                      icon: const Icon(Icons.ios_share),
                      label: Text(t.shareAsFile),
                      onPressed: () => exportPlanFlow(context, plan),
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
