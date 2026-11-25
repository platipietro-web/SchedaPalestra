import 'package:flutter_test/flutter_test.dart';
import 'package:scheda_palestra/data/storage.dart';
import 'package:scheda_palestra/services/rest_timer.dart';

class FakeAlarm implements RestAlarm {
  DateTime? scheduledAt;
  String? label;
  int cancels = 0;

  @override
  Future<void> schedule(DateTime at, String label) async {
    scheduledAt = at;
    this.label = label;
  }

  @override
  Future<void> cancel() async {
    scheduledAt = null;
    cancels++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryStore store;
  late FakeAlarm alarm;
  late DateTime now;
  late RestTimer rest;

  setUp(() {
    store = MemoryStore();
    alarm = FakeAlarm();
    now = DateTime(2026, 11, 19, 18);
    rest = RestTimer(store: store, alarm: alarm, clock: () => now);
  });

  tearDown(() => rest.dispose());

  test('avvio: conto alla rovescia e notifica programmata', () {
    rest.start(90, 'Panca · serie 2 di 4');
    expect(rest.isRunning, isTrue);
    expect(rest.remaining, const Duration(seconds: 90));
    expect(alarm.scheduledAt, now.add(const Duration(seconds: 90)));
    expect(alarm.label, 'Panca · serie 2 di 4');

    now = now.add(const Duration(seconds: 30));
    expect(rest.remaining, const Duration(seconds: 60));
    expect(formatClock(rest.remaining), '1:00');
  });

  test('+15 / −15 spostano la fine e la notifica', () {
    rest.start(60, 'x');
    rest.add(15);
    expect(rest.remaining, const Duration(seconds: 75));
    expect(alarm.scheduledAt, now.add(const Duration(seconds: 75)));
    rest.add(-15);
    rest.add(-15);
    expect(rest.remaining, const Duration(seconds: 45));
    rest.add(-60); // oltre lo zero: il recupero termina
    expect(rest.isRunning, isFalse);
  });

  test('salta: niente avviso e notifica annullata', () {
    rest.start(60, 'x');
    rest.skip();
    expect(rest.isRunning, isFalse);
    expect(rest.justFinished, isFalse);
    expect(alarm.scheduledAt, isNull);
  });

  test('fine del recupero: messaggio "finito" per qualche secondo', () {
    rest.start(10, 'x');
    now = now.add(const Duration(seconds: 10));
    rest.tick();
    expect(rest.isRunning, isFalse);
    expect(rest.justFinished, isTrue);
    now = now.add(RestTimer.finishedBannerDuration);
    rest.tick();
    expect(rest.justFinished, isFalse);
  });

  test('tornando nell\'app molto dopo la fine non si avvisa di nuovo', () {
    rest.start(10, 'x');
    now = now.add(const Duration(minutes: 5));
    rest.tick();
    expect(rest.isRunning, isFalse);
    expect(rest.justFinished, isFalse);
  });

  test('il recupero riprende dopo il riavvio dell\'app', () async {
    rest.start(120, 'Squat');
    now = now.add(const Duration(seconds: 20));
    final again = RestTimer(store: store, alarm: alarm, clock: () => now);
    await again.restore();
    expect(again.isRunning, isTrue);
    expect(again.remaining, const Duration(seconds: 100));
    expect(again.label, 'Squat');
    again.dispose();
  });
}
