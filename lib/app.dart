import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_scope.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';

class SchedaPalestraApp extends StatefulWidget {
  const SchedaPalestraApp({super.key});

  @override
  State<SchedaPalestraApp> createState() => _SchedaPalestraAppState();
}

class _SchedaPalestraAppState extends State<SchedaPalestraApp> {
  AppLifecycleListener? _lifecycle;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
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

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([scope.settings, scope.pro]),
      builder: (context, _) {
        final seed = scope.settings
            .effectiveAccent(isPro: scope.pro.isPro)
            .seed;
        return _app(
          theme: buildTheme(Brightness.light, seed: seed),
          darkTheme: buildTheme(Brightness.dark, seed: seed),
          themeMode: scope.settings.themeMode,
        );
      },
    );
  }

  Widget _app({
    required ThemeData theme,
    required ThemeData darkTheme,
    required ThemeMode themeMode,
  }) {
    return MaterialApp(
      title: 'Scheda Palestra',
      debugShowCheckedModeBanner: false,
      theme: theme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      locale: const Locale('it'),
      supportedLocales: const [Locale('it')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const HomeScreen(),
    );
  }
}
