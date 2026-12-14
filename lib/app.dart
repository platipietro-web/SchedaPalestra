import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_scope.dart';
import 'data/backup_file.dart';
import 'data/plan_link.dart';
import 'l10n/strings.dart';
import 'services/file_transfer.dart';
import 'services/incoming.dart';
import 'ui/common.dart';
import 'ui/home_screen.dart';
import 'ui/language_screen.dart';
import 'ui/platform/web_safe_area.dart';
import 'ui/theme.dart';

class SchedaPalestraApp extends StatefulWidget {
  const SchedaPalestraApp({super.key});

  @override
  State<SchedaPalestraApp> createState() => _SchedaPalestraAppState();
}

class _SchedaPalestraAppState extends State<SchedaPalestraApp> {
  AppLifecycleListener? _lifecycle;
  bool _incomingStarted = false;
  final _incoming = <IncomingItem>[];
  bool _importing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    if (!_incomingStarted) {
      _incomingStarted = true;
      // Schede arrivate da un QR o da un file (anche all'avvio).
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => IncomingLinks.instance.start((item) {
          _incoming.add(item);
          _importIncoming();
        }),
      );
    }
    _lifecycle?.dispose();
    _lifecycle = AppLifecycleListener(
      // Tornando nell'app si rileggono allenamento e recupero: dalla
      // schermata di blocco si possono segnare serie, cambiare il peso,
      // saltare o allungare il recupero.
      onResume: () async {
        await scope.state.reloadSession();
        await scope.rest.resync();
      },
      onHide: scope.rest.pauseTicking,
    );
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  Future<void> _importIncoming() async {
    if (_importing) return;
    _importing = true;
    try {
      while (_incoming.isNotEmpty) {
        final item = _incoming.removeAt(0);
        final navigator = appNavigatorKey.currentState;
        if (navigator == null) break;
        final context = navigator.context;
        if (!context.mounted) break;
        final settings = AppScope.of(context).settings;
        // Primo avvio direttamente da un QR: la lingua è quella del telefono
        // (si cambia nelle impostazioni).
        if (settings.language == null) {
          settings.setLanguage(settings.effectiveLanguage);
        }
        final ImportedFile file;
        try {
          switch (item) {
            case IncomingLink(:final uri):
              if (!PlanLink.isPlanLink(uri)) continue;
              file = ImportedPlan(PlanLink.decode(uri));
            case IncomingFile(:final bytes):
              file = FileTransfer.decodeBytes(bytes);
          }
        } on FormatException catch (e) {
          showMessage(context, e.message);
          continue;
        }
        navigator.popUntil((r) => r.isFirst);
        await importContentFlow(context, file);
      }
    } finally {
      _importing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([scope.settings, scope.pro]),
      builder: (context, _) {
        final settings = scope.settings;
        final seed = settings.effectiveAccent(isPro: scope.pro.isPro).seed;
        return MaterialApp(
          navigatorKey: appNavigatorKey,
          title: 'Scheda Palestra',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light, seed: seed),
          darkTheme: buildTheme(Brightness.dark, seed: seed),
          themeMode: settings.themeMode,
          locale: settings.effectiveLanguage.locale,
          supportedLocales: [for (final l in AppLanguage.values) l.locale],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          // Web su iPhone: aree sicure (Dynamic Island, barra home).
          builder: (context, child) => WebSafeArea(child: child!),
          home: const _Root(),
        );
      },
    );
  }
}

/// Navigatore dell'app, per aprire schermate anche da fuori dei widget
/// (es. una scheda arrivata da un QR o da un file).
final appNavigatorKey = GlobalKey<NavigatorState>();

/// Primo avvio: scelta della lingua; poi la home.
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => settings.language == null
          ? const LanguageScreen()
          : const HomeScreen(),
    );
  }
}
