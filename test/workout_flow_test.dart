import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scheda_palestra/app.dart';
import 'package:scheda_palestra/app_scope.dart';
import 'package:scheda_palestra/data/app_state.dart';
import 'package:scheda_palestra/data/plan_link.dart';
import 'package:scheda_palestra/data/sample_plan.dart';
import 'package:scheda_palestra/data/settings.dart';
import 'package:scheda_palestra/data/storage.dart';
import 'package:scheda_palestra/l10n/strings.dart';
import 'package:scheda_palestra/models/models.dart';
import 'package:scheda_palestra/services/pro.dart';
import 'package:scheda_palestra/services/rest_timer.dart';

void main() {
  late FakeProStore pro;

  Future<(AppState, RestTimer)> pumpApp(
    WidgetTester tester, {
    DateTime Function()? clock,
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final store = MemoryStore();
    // Lingua già scelta (la schermata del primo avvio ha il suo test).
    final settings = AppSettings(store);
    await settings.load();
    settings.setLanguage(AppLanguage.it);
    final state = AppState(store, clock: clock);
    await state.load();
    final rest = RestTimer(store: store);
    addTearDown(rest.dispose);
    pro = FakeProStore(store);
    await pro.init();
    await tester.pumpWidget(
      AppScope(
        state: state,
        rest: rest,
        notifications: null,
        pro: pro,
        settings: settings,
        child: const SchedaPalestraApp(),
      ),
    );
    return (state, rest);
  }

  testWidgets('primo avvio: scelta della lingua, poi tutto in inglese', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final store = MemoryStore();
    final settings = AppSettings(store);
    await settings.load();
    final state = AppState(store);
    await state.load();
    final rest = RestTimer(store: store);
    addTearDown(rest.dispose);
    final pro = FakeProStore(store);
    await pro.init();
    await tester.pumpWidget(
      AppScope(
        state: state,
        rest: rest,
        notifications: null,
        pro: pro,
        settings: settings,
        child: const SchedaPalestraApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Italiano'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(settings.language, AppLanguage.en);
    expect(find.text('Create my plan'), findsOneWidget);
    await tester.tap(find.text('Try a sample plan'));
    await tester.pumpAndSettle();
    expect(find.text('A – Chest and triceps'), findsOneWidget);
    expect(find.text("Choose today's workout"), findsOneWidget);
    S.current = const S(AppLanguage.it);
  });

  testWidgets('QR inquadrato con la fotocamera: la scheda si importa', (
    tester,
  ) async {
    S.current = const S(AppLanguage.it);
    final shared = buildSamplePlan();
    final link = PlanLink.encode(shared);
    const channel = MethodChannel('scheda_palestra/incoming');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      if (call.method == 'ready') {
        return [
          {'kind': 'url', 'url': link},
        ];
      }
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final (state, _) = await pumpApp(tester);
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;

    expect(state.plans.single.id, shared.id);
    expect(state.activePlan!.name, 'Scheda di esempio');
    expect(find.text('Scheda "Scheda di esempio" importata'), findsOneWidget);
    expect(find.text('A – Petto e tricipiti'), findsOneWidget);
  });

  testWidgets('primo avvio → scheda di esempio → tocco esercizio → recupero', (
    tester,
  ) async {
    final (state, rest) = await pumpApp(tester);

    expect(find.text('Crea la mia scheda'), findsOneWidget);
    await tester.tap(find.text('Prova con una scheda di esempio'));
    await tester.pumpAndSettle();

    expect(find.text('A – Petto e tricipiti'), findsOneWidget);
    await tester.tap(find.text('A – Petto e tricipiti'));
    await tester.pumpAndSettle();

    // Panca piana 4 × 10: ancora da iniziare.
    expect(find.text('Panca piana'), findsOneWidget);
    expect(find.text('4 × 10'), findsOneWidget);
    expect(find.text('0/16 serie'), findsOneWidget);
    expect(find.text('0/4'), findsOneWidget); // anello: serie fatte

    await tester.tap(find.text('Serie fatta'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('3 × 10 mancanti'), findsOneWidget);
    expect(find.text('1/4'), findsOneWidget);
    expect(find.text('1/16 serie'), findsOneWidget);
    expect(rest.isRunning, isTrue);
    expect(find.text('Recupero'), findsOneWidget);
    expect(find.text('Poi: Panca piana · serie 2 di 4'), findsOneWidget);

    // Annulla dalla SnackBar.
    await tester.tap(find.text('Annulla'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('0/16 serie'), findsOneWidget);
    expect(rest.isRunning, isFalse);

    // Torno alla home: l'allenamento resta "in corso" e si può riprendere.
    await tester.tap(find.text('Serie fatta'));
    await tester.pump(const Duration(milliseconds: 500));
    rest.skip();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Allenamento in corso'), findsOneWidget);
    expect(find.text('Riprendi'), findsOneWidget);
    expect(state.session, isNotNull);
  });

  testWidgets('cambio il peso, segno la serie, finisco → storico e grafico', (
    tester,
  ) async {
    final (state, rest) = await pumpApp(tester);
    final plan = state.addSamplePlan();
    await tester.pumpAndSettle();
    await tester.tap(find.text(plan.days.first.name));
    await tester.pumpAndSettle();

    // Card "ADESSO" della panca: 60 kg proposti → +2,5.
    expect(find.text('ADESSO'), findsOneWidget);
    expect(find.text('60'), findsOneWidget);
    await tester.tap(find.byTooltip('Più peso'));
    await tester.pump();
    expect(find.text('62,5'), findsOneWidget);

    await tester.tap(find.text('Serie fatta'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('62,5×10'), findsOneWidget); // serie fatta
    final panca = plan.days.first.exercises.first;
    expect(state.session!.setsFor(panca).single.weightKg, 62.5);

    rest.skip();
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.byTooltip('Opzioni allenamento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Termina allenamento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Termina').last); // conferma
    await tester.pumpAndSettle();
    expect(state.history.single.exercises.single.sets.single.weightKg, 62.5);
    expect(find.text('Allenamento salvato nello storico'), findsOneWidget);

    await tester.tap(find.byTooltip('Progressi'));
    await tester.pumpAndSettle();
    expect(find.text('Panca piana'), findsOneWidget);
    expect(find.text('Peso max: 62,5 kg'), findsOneWidget);
    await tester.tap(find.text('Panca piana'));
    await tester.pumpAndSettle();
    expect(find.text('Record'), findsOneWidget);
    expect(find.text('62,5×10'), findsOneWidget);
  });

  testWidgets('tocco su un\'altra card la apre; ⋮ apre le opzioni', (
    tester,
  ) async {
    final (state, rest) = await pumpApp(tester);
    final plan = state.addSamplePlan();
    await tester.pumpAndSettle();
    await tester.tap(find.text(plan.days.first.name));
    await tester.pumpAndSettle();

    // All'inizio è aperta la prima; toccare la card non segna serie.
    expect(find.text('Serie fatta'), findsOneWidget);
    await tester.tap(find.text('Croci ai cavi'));
    await tester.pumpAndSettle();
    expect(find.text('Serie fatta'), findsOneWidget);
    expect(state.session!.totalLogged, 0);
    // La card aperta viene portata in vista: il pulsante è sullo schermo.
    expect(
      tester.getRect(find.text('Serie fatta')).bottom,
      lessThan(tester.view.physicalSize.height / tester.view.devicePixelRatio),
    );

    await tester.tap(find.text('Serie fatta'));
    await tester.pump(const Duration(milliseconds: 500));
    final croci = plan.days.first.exercises[2];
    expect(state.session!.doneFor(croci), 1);

    await tester.tap(find.byTooltip('Opzioni esercizio').at(2));
    await tester.pumpAndSettle();
    expect(find.text("Togli l'ultima serie"), findsOneWidget);
    rest.skip();
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('modifica: aggiungo un giorno e un esercizio', (tester) async {
    final (state, _) = await pumpApp(tester);

    await tester.tap(find.text('Crea la mia scheda'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'La mia scheda');
    await tester.pump();
    await tester.tap(find.text('Crea'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Aggiungi giorno'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Giorno A'), findsOneWidget);
    await tester.tap(find.text('Aggiungi'));
    await tester.pumpAndSettle();

    // Si apre direttamente il giorno, vuoto.
    expect(find.text('Aggiungi il primo esercizio'), findsOneWidget);
    await tester.tap(find.text('Aggiungi il primo esercizio'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Nome esercizio'),
      'Stacco da terra',
    );
    await tester.tap(find.byTooltip('Più serie')); // 3 → 4
    await tester.scrollUntilVisible(
      find.widgetWithText(ChoiceChip, '2 min'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.widgetWithText(ChoiceChip, '2 min'));
    await tester.pump();
    await tester.tap(find.text('Salva').first);
    await tester.pumpAndSettle();

    final e = state.activePlan!.days.single.exercises.single;
    expect(e.name, 'Stacco da terra');
    expect(e.sets, 4);
    expect(e.restSeconds, 120);
    expect(find.text('4 × 10 · rec. 2 min'), findsOneWidget);
  });

  testWidgets('Impostazioni → Privacy mostra l\'informativa', (tester) async {
    final (state, _) = await pumpApp(tester);
    state.addSamplePlan();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Altro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Impostazioni'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Privacy'), 200);
    await tester.tap(find.text('Privacy'));
    await tester.pumpAndSettle();
    expect(find.text('Informativa sulla privacy'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('I tuoi diritti'), 300);
    expect(find.text('I tuoi diritti'), findsOneWidget);
  });

  group('Pro', () {
    testWidgets('terza scheda: schermata Pro, acquisto, poi si crea', (
      tester,
    ) async {
      final (state, _) = await pumpApp(tester);
      state.createPlan('Uno');
      state.createPlan('Due');
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Altro'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Le mie schede'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nuova scheda'));
      await tester.pumpAndSettle();

      expect(find.text('Scheda Palestra Pro'), findsOneWidget);
      expect(find.textContaining('puoi avere 2 schede'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Sempre gratis'),
        200,
      );
      expect(find.textContaining('Sempre gratis'), findsOneWidget);
      await tester.tap(find.text('Sblocca Pro · 9,99 €'));
      await tester.pumpAndSettle();
      expect(pro.isPro, isTrue);
      expect(find.text('Pro attivo'), findsOneWidget);
      await tester.tap(find.text('Continua'));
      await tester.pumpAndSettle();

      // Dopo l'acquisto si prosegue con la creazione.
      expect(find.text('Nuova scheda'), findsWidgets);
      await tester.enterText(find.byType(TextField), 'Tre');
      await tester.pump();
      await tester.tap(find.text('Crea'));
      await tester.pumpAndSettle();
      expect(state.plans.length, 3);
    });

    testWidgets('chiudere la schermata Pro non crea la scheda', (tester) async {
      final (state, _) = await pumpApp(tester);
      state.createPlan('Uno');
      final second = state.createPlan('Due');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Altro'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Le mie schede'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Opzioni scheda').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duplica'));
      await tester.pumpAndSettle();
      expect(find.text('Scheda Palestra Pro'), findsOneWidget);
      await tester.tap(find.byTooltip('Chiudi'));
      await tester.pumpAndSettle();
      expect(state.plans.length, 2);
      expect(state.planById(second.id), isNotNull);
    });

    testWidgets('storico: ultimi 30 giorni gratis, il resto con Pro', (
      tester,
    ) async {
      var now = DateTime.now().subtract(const Duration(days: 45));
      final (state, _) = await pumpApp(tester, clock: () => now);
      final plan = state.addSamplePlan();
      final day = plan.days.first;
      final panca = day.exercises.first;
      for (final daysAgo in [45, 10]) {
        now = DateTime.now().subtract(Duration(days: daysAgo));
        state.startSession(plan.id, day.id);
        state.setNextValues(
          panca,
          SetValues(weightKg: 100.0 - daysAgo, reps: 5),
        );
        state.completeSet(panca);
        state.endSession();
      }
      now = DateTime.now();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Progressi'));
      await tester.pumpAndSettle();
      expect(
        find.text('1 allenamento più vecchio di 30 giorni'),
        findsOneWidget,
      );

      await tester.tap(find.text('Panca piana'));
      await tester.pumpAndSettle();
      expect(find.text('55×5'), findsNothing); // 45 giorni fa: nascosto
      expect(find.text('90×5'), findsOneWidget);

      // Grafico avanzato bloccato → schermata Pro.
      await tester.tap(find.text('1RM stimato'));
      await tester.pumpAndSettle();
      expect(
        find.text('Massimale stimato e volume sono grafici Pro.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Sblocca Pro · 9,99 €'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continua'));
      await tester.pumpAndSettle();

      // Con Pro: tutto lo storico e il grafico scelto.
      expect(find.text('55×5'), findsOneWidget);
      expect(find.text('Massimale stimato'), findsOneWidget);
      expect(state.history.length, 2, reason: 'niente è stato cancellato');
    });

    testWidgets('backup completo richiede Pro, importare è sempre gratis', (
      tester,
    ) async {
      final (state, _) = await pumpApp(tester);
      state.addSamplePlan();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Altro'));
      await tester.pumpAndSettle();
      expect(find.text('PRO'), findsOneWidget);
      await tester.tap(find.text('Backup completo'));
      await tester.pumpAndSettle();
      expect(
        find.text('Il backup completo di schede e storico fa parte di Pro.'),
        findsOneWidget,
      );
    });
  });
}
