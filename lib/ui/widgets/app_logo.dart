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

/// Colori del marchio.
class LogoPalette {
  const LogoPalette({
    required this.bgCenter,
    required this.bgEdge,
    required this.ring,
    required this.pending,
    required this.bell,
  });

  /// Sfondo: centro un filo più chiaro dei bordi (profondità senza effetti).
  final Color bgCenter;
  final Color bgEdge;

  /// Colori delle serie fatte, lungo l'anello in senso orario (uno = pieno).
  final List<Color> ring;

  /// La serie ancora da fare.
  final Color pending;

  /// Manubrio.
  final Color bell;

  /// Antracite con anello "fuoco" (ambra → arancio → rosso).
  static const fire = LogoPalette(
    bgCenter: Color(0xFF2A2624),
    bgEdge: Color(0xFF0E0D0C),
    ring: [Color(0xFFFFB21E), Color(0xFFFF6A14), Color(0xFFE8341A)],
    pending: Color(0x2EFFFFFF),
    bell: Color(0xFFFFFFFF),
  );

  /// Variante per iOS in modalità scura: stesso anello, fondo nero.
  static const fireDark = LogoPalette(
    bgCenter: Color(0xFF151312),
    bgEdge: Color(0xFF050505),
    ring: [Color(0xFFFFB21E), Color(0xFFFF6A14), Color(0xFFE8341A)],
    pending: Color(0x2EFFFFFF),
    bell: Color(0xFFF4F1EE),
  );

  /// Variante "tinta" di iOS: in scala di grigi, la colora il sistema.
  static const tinted = LogoPalette(
    bgCenter: Color(0xFF000000),
    bgEdge: Color(0xFF000000),
    ring: [Color(0xFFFFFFFF)],
    pending: Color(0x59FFFFFF),
    bell: Color(0xFFFFFFFF),
  );

  static LogoPalette of(AppLogoStyle style) => switch (style) {
    AppLogoStyle.normal => fire,
    AppLogoStyle.dark => fireDark,
    AppLogoStyle.tinted => tinted,
  };
}

class AppLogoPainter extends CustomPainter {
  const AppLogoPainter({this.style = AppLogoStyle.normal, this.palette});

  final AppLogoStyle style;

  /// Colori personalizzati (per provare varianti); di norma quelli dello stile.
  final LogoPalette? palette;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 1024; // disegno su griglia 1024×1024
    final rect = Offset.zero & size;
    final c = rect.center;
    final p = palette ?? LogoPalette.of(style);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.15),
          radius: 0.95,
          colors: [p.bgCenter, p.bgEdge],
        ).createShader(rect),
    );

    // Anello: 4 serie. Pause a ore 3 e ore 9 (dove punta il manubrio) e a
    // ore 12 e ore 6. Si parte da ore 12 in senso orario: le prime 3 sono
    // fatte, l'ultima (in alto a sinistra) è ancora da fare.
    const radius = 344.0;
    const stroke = 84.0;
    const visibleGap = 54.0;
    // Con gli estremi arrotondati ogni arco "sporge" di mezzo spessore.
    const gapAngle = (visibleGap + stroke) / radius;
    const sweep = math.pi / 2 - gapAngle;
    final arcRect = Rect.fromCircle(center: c, radius: radius * s);
    // Il colore scorre lungo le serie fatte (da ore 12 a ore 9).
    final ringShader = p.ring.length == 1
        ? null
        : SweepGradient(
            // 0 = ore 12 (la rotazione evita angoli negativi, non supportati).
            transform: const GradientRotation(-math.pi / 2),
            colors: [...p.ring, p.ring.last],
            stops: [
              for (var i = 0; i < p.ring.length; i++) 0.72 * i / (p.ring.length - 1),
              1,
            ],
          ).createShader(arcRect);
    for (var i = 0; i < 4; i++) {
      final start = -math.pi / 2 + gapAngle / 2 + i * math.pi / 2;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * s
        ..strokeCap = StrokeCap.round;
      if (i < 3) {
        if (ringShader != null) {
          paint.shader = ringShader;
        } else {
          paint.color = p.ring.first;
        }
      } else {
        paint.color = p.pending;
      }
      canvas.drawArc(arcRect, start, sweep, false, paint);
    }

    // Manubrio orizzontale, simmetrico e bello pieno.
    final paint = Paint()..color = p.bell;
    RRect box(double cx, double w, double h, double r) => RRect.fromRectAndRadius(
      Rect.fromCenter(center: c + Offset(cx * s, 0), width: w * s, height: h * s),
      Radius.circular(r * s),
    );
    // Asta
    canvas.drawRRect(box(0, 548, 60, 30), paint);
    for (final side in const [-1.0, 1.0]) {
      // Disco grande
      canvas.drawRRect(box(side * 148, 92, 316, 32), paint);
      // Disco piccolo
      canvas.drawRRect(box(side * 228, 54, 206, 24), paint);
    }
  }

  @override
  bool shouldRepaint(AppLogoPainter oldDelegate) =>
      oldDelegate.style != style || oldDelegate.palette != palette;
}
