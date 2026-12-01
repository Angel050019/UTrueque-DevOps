import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Rediseño (versión final): la "etiqueta de trueque", el sello visual de
/// UTrueque. El precio (o "Gratis" / "Intercambio") va en una etiqueta con
/// punta y ojal, como las que se cuelgan de un artículo en un bazar.
///
/// [grande] se usa en el Detalle; la normal, en las tarjetas.
class EtiquetaPrecio extends StatelessWidget {
  const EtiquetaPrecio({super.key, required this.texto, this.grande = false, this.textoKey});

  final String texto;
  final bool grande;

  /// Key del texto, para que las pruebas lo encuentren igual que antes.
  final Key? textoKey;

  @override
  Widget build(BuildContext context) {
    final double alto = grande ? 40 : 26;
    final double punta = alto * 0.5;
    return ClipPath(
      clipper: _FormaEtiqueta(punta: punta, radio: grande ? 8 : 6),
      child: Container(
        height: alto,
        padding: EdgeInsets.only(left: punta + (grande ? 12 : 8), right: grande ? 16 : 10),
        decoration: const BoxDecoration(gradient: AppColores.degradado),
        // widthFactor 1: la etiqueta mide lo que mide el precio, no todo el
        // ancho disponible.
        child: Center(
          widthFactor: 1,
          child: Text(
            texto,
            key: textoKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: grande
                ? AppTexto.titulo(size: 19, color: AppColores.acento)
                : AppTexto.subtitulo(size: 13, color: AppColores.acento),
          ),
        ),
      ),
    );
  }
}

/// Rectángulo con esquinas redondeadas a la derecha, punta a la izquierda y
/// un ojal (agujero) cerca de la punta.
class _FormaEtiqueta extends CustomClipper<Path> {
  const _FormaEtiqueta({required this.punta, required this.radio});

  final double punta;
  final double radio;

  @override
  Path getClip(Size size) {
    final double w = size.width;
    final double h = size.height;
    final Path forma = Path()
      ..moveTo(punta, 0)
      ..lineTo(w - radio, 0)
      ..quadraticBezierTo(w, 0, w, radio)
      ..lineTo(w, h - radio)
      ..quadraticBezierTo(w, h, w - radio, h)
      ..lineTo(punta, h)
      ..lineTo(0, h / 2)
      ..close();
    final double ojal = h * 0.11;
    final Path agujero = Path()..addOval(Rect.fromCircle(center: Offset(punta * 0.85, h / 2), radius: ojal));
    return Path.combine(PathOperation.difference, forma, agujero);
  }

  @override
  bool shouldReclip(_FormaEtiqueta oldClipper) => oldClipper.punta != punta || oldClipper.radio != radio;
}
