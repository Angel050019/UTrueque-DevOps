import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Rediseño: palomita de "¡Listo!". El círculo aparece con rebote, una onda
/// se expande y la palomita se dibuja trazo a trazo. Se anima una sola vez.
class PalomitaAnimada extends StatefulWidget {
  const PalomitaAnimada({super.key, this.tamano = 96});

  final double tamano;

  @override
  State<PalomitaAnimada> createState() => _PalomitaAnimadaState();
}

class _PalomitaAnimadaState extends State<PalomitaAnimada> with SingleTickerProviderStateMixin {
  late final AnimationController _control = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  late final Animation<double> _circulo = CurvedAnimation(
    parent: _control,
    curve: const Interval(0, 0.55, curve: Curves.elasticOut),
  );
  late final Animation<double> _onda = CurvedAnimation(
    parent: _control,
    curve: const Interval(0.2, 1, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _trazo = CurvedAnimation(
    parent: _control,
    curve: const Interval(0.35, 0.85, curve: Curves.easeInOutCubic),
  );

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double lado = widget.tamano;
    return Semantics(
      label: 'Listo',
      child: SizedBox(
        width: lado * 1.5,
        height: lado * 1.5,
        child: AnimatedBuilder(
          animation: _control,
          builder: (context, _) => Stack(
            alignment: Alignment.center,
            children: [
              // Onda que se expande y se desvanece.
              Opacity(
                opacity: (1 - _onda.value).clamp(0.0, 1.0),
                child: Container(
                  width: lado * (1 + 0.5 * _onda.value),
                  height: lado * (1 + 0.5 * _onda.value),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColores.acento, width: 3),
                  ),
                ),
              ),
              Transform.scale(
                scale: _circulo.value,
                child: Container(
                  width: lado,
                  height: lado,
                  decoration: const BoxDecoration(color: AppColores.acentoSuave, shape: BoxShape.circle),
                  child: CustomPaint(painter: _Palomita(_trazo.value)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Palomita extends CustomPainter {
  _Palomita(this.avance);

  final double avance;

  @override
  void paint(Canvas canvas, Size size) {
    if (avance <= 0) return;
    final Path completa = Path()
      ..moveTo(size.width * 0.28, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.67)
      ..lineTo(size.width * 0.73, size.height * 0.36);
    final Path parcial = Path();
    double total = 0;
    for (final tramo in completa.computeMetrics()) {
      total += tramo.length;
    }
    double porDibujar = total * avance.clamp(0.0, 1.0);
    for (final tramo in completa.computeMetrics()) {
      final double largo = porDibujar < tramo.length ? porDibujar : tramo.length;
      parcial.addPath(tramo.extractPath(0, largo), Offset.zero);
      porDibujar -= largo;
      if (porDibujar <= 0) break;
    }
    canvas.drawPath(
      parcial,
      Paint()
        ..color = AppColores.primario
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.08
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Palomita oldDelegate) => oldDelegate.avance != avance;
}
