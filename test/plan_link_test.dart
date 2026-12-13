import 'package:flutter_test/flutter_test.dart';
import 'package:scheda_palestra/data/plan_link.dart';
import 'package:scheda_palestra/data/sample_plan.dart';
import 'package:scheda_palestra/l10n/strings.dart';

void main() {
  setUp(() => S.current = const S(AppLanguage.it));

  test('QR: la scheda di esempio entra in un codice e torna identica', () {
    final plan = buildSamplePlan();
    final link = PlanLink.encode(plan);
    expect(link, startsWith('schedapalestra://scheda?v=1&d='));
    expect(PlanLink.fitsInQr(link), isTrue, reason: '${link.length} caratteri');

    final back = PlanLink.decode(Uri.parse(link));
    expect(back.id, plan.id);
    expect(back.name, plan.name);
    expect(back.toJson(), plan.toJson());
  });

  test('QR: codici estranei o rovinati danno un messaggio chiaro', () {
    expect(
      () => PlanLink.decode(Uri.parse('https://example.com/?d=abc')),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => PlanLink.decode(Uri.parse('schedapalestra://scheda?v=1&d=xxxx')),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          S.current.invalidPlanLink,
        ),
      ),
    );
    expect(
      () => PlanLink.decode(Uri.parse('schedapalestra://scheda?v=9&d=xxxx')),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('versione più recente'),
        ),
      ),
    );
  });

  test('scheda di esempio in inglese', () {
    S.current = const S(AppLanguage.en);
    final plan = buildSamplePlan();
    expect(plan.name, 'Sample plan');
    expect(plan.days.first.exercises.first.name, 'Bench press');
  });
}
