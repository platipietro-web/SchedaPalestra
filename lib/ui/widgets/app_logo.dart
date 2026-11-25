import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Varianti del marchio: icona normale, icona scura (iOS in modalità scura)
/// e icona "tinta" (iOS la colora a piacere dell'utente).
enum AppLogoStyle { normal, dark, tinted }

/// Il marchio dell'app: un anello diviso in 4 serie, 3 fatte e 1 da fare
/// (lo stesso anello "3 di 4" che si vede in allenamento), con un
/// manubrio al centro. L'asse del manubrio punta alle due pause dell'anello.
///
/// Disegnato in codice: è anche la sorgente dell'icona dell'app
/// (rigenerare le icone con tool/genera_icone.sh).
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 96,
    this.style = AppLogoStyle.normal,
    this.rounded = true,
  });

  final double size;
  final AppLogoStyle style;

  /// Angoli arrotondati come le icone di iOS (per l'uso dentro l'app).
  final bool rounded;

  @override
  Widget build(BuildContext context) {
    final logo = CustomPaint(
      size: Size.square(size),
      painter: AppLogoPainter(style: style),
    );
    return Semantics(
      label: 'Scheda Palestra',
      image: true,
      child: rounded
          ? ClipRSuperellipse(
              borderRadius: BorderRadius.circular(size * 0.225),
              child: logo,
            )
          : logo,
    );
  }
}

class AppLogoPainter extends CustomPainter {
  const AppLogoPainter({this.style = AppLogoStyle.normal});

  final AppLogoStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 1024; // disegno su griglia 1024×1024
    final rect = Offset.zero & size;
    final c = rect.center;

    final (bgTop, bgBottom, done, pending, bell) = switch (style) {
      AppLogoStyle.normal => (
        const Color(0xFFF2711F),
        const Color(0xFFD9480F),
        Colors.white,
        Colors.white.withValues(alpha: 0.30),
        Colors.white,
      ),
      AppLogoStyle.dark => (
        const Color(0xFF241A15),
        const Color(0xFF140E0B),
        const Color(0xFFFF7A2E),
        const Color(0xFFFF7A2E).withValues(alpha: 0.28),
        const Color(0xFFFFF1E8),
      ),
      AppLogoStyle.tinted => (
        const Color(0xFF000000),
        const Color(0xFF000000),
        Colors.white,
        Colors.white.withValues(alpha: 0.35),
        Colors.white,
      ),
    };

    // Sfondo: un solo colore con una sfumatura appena percettibile.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bgTop, bgBottom],
        ).createShader(rect),
    );

    // Anello: 4 serie. Pause a ore 3 e ore 9 (dove punta il manubrio) e a
    // ore 12 e ore 6. Si parte da ore 12 in senso orario: le prime 3 sono
    // fatte, l'ultima (in alto a sinistra) è ancora da fare.
    const radius = 344.0;
    const stroke = 80.0;
    const visibleGap = 54.0;
    // Con gli estremi arrotondati ogni arco "sporge" di mezzo spessore.
    const gapAngle = (visibleGap + stroke) / radius;
    const sweep = math.pi / 2 - gapAngle;
    final arcRect = Rect.fromCircle(center: c, radius: radius * s);
    for (var i = 0; i < 4; i++) {
      final start = -math.pi / 2 + gapAngle / 2 + i * math.pi / 2;
      canvas.drawArc(
        arcRect,
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke * s
          ..strokeCap = StrokeCap.round
          ..color = i < 3 ? done : pending,
      );
    }

    // Manubrio orizzontale, simmetrico.
    final paint = Paint()..color = bell;
    RRect box(double cx, double w, double h, double r) => RRect.fromRectAndRadius(
      Rect.fromCenter(center: c + Offset(cx * s, 0), width: w * s, height: h * s),
      Radius.circular(r * s),
    );
    // Asta
    canvas.drawRRect(box(0, 560, 56, 28), paint);
    for (final side in const [-1.0, 1.0]) {
      // Disco grande
      canvas.drawRRect(box(side * 150, 84, 300, 30), paint);
      // Disco piccolo
      canvas.drawRRect(box(side * 226, 52, 196, 22), paint);
    }
  }

  @override
  bool shouldRepaint(AppLogoPainter oldDelegate) => oldDelegate.style != style;
}
