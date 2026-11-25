// Genera le immagini dell'icona dal marchio disegnato in codice.
// Non fa parte dei test normali: si avvia con tool/genera_icone.sh.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scheda_palestra/ui/widgets/app_logo.dart';

const _out = String.fromEnvironment('ICON_OUT');

void main() {
  for (final style in AppLogoStyle.values) {
    testWidgets('icona ${style.name}', skip: _out.isEmpty, (t) async {
      t.view.physicalSize = const Size(1024, 1024);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            key: const ValueKey('icona'),
            child: AppLogo(size: 1024, style: style, rounded: false),
          ),
        ),
      );
      await expectLater(
        find.byKey(const ValueKey('icona')),
        matchesGoldenFile('$_out/${style.name}.png'),
      );
    });
  }
}
