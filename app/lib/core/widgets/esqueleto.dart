import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Rediseño: "esqueleto" de carga. En lugar de un círculo girando se ve la
/// forma del contenido que viene, con un brillo que recorre cada caja.
///
/// [Esqueleto] lleva el reloj del brillo; cada [CajaEsqueleto] de adentro
/// lo usa. Fuera de un [Esqueleto], la caja se ve gris sin brillo.
class Esqueleto extends StatefulWidget {
  const Esqueleto({super.key, required this.child});

  final Widget child;

  @override
  State<Esqueleto> createState() => _EsqueletoState();
}

class _EsqueletoState extends State<Esqueleto> with SingleTickerProviderStateMixin {
  late final AnimationController _brillo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _brillo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Cargando',
      child: _BrilloEsqueleto(brillo: _brillo, child: widget.child),
    );
  }
}

class _BrilloEsqueleto extends InheritedWidget {
  const _BrilloEsqueleto({required this.brillo, required super.child});

  final Animation<double> brillo;

  static Animation<double>? de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_BrilloEsqueleto>()?.brillo;

  @override
  bool updateShouldNotify(_BrilloEsqueleto oldWidget) => brillo != oldWidget.brillo;
}

/// Mueve el brillo de izquierda a derecha.
class _Deslizar extends GradientTransform {
  const _Deslizar(this.avance);

  final double avance;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * (avance * 2 - 1), 0, 0);
}

/// Caja gris del esqueleto (una línea de texto, una foto, un avatar).
class CajaEsqueleto extends StatelessWidget {
  const CajaEsqueleto({super.key, this.ancho, required this.alto, this.radio = 8, this.circulo = false});

  final double? ancho;
  final double alto;
  final double radio;
  final bool circulo;

  static const Color _base = Color(0xFFE4EBEF);
  static const Color _luz = Color(0xFFF7FAFB);

  BoxDecoration _decoracion(double? avance) => BoxDecoration(
        color: avance == null ? _base : null,
        gradient: avance == null
            ? null
            : LinearGradient(
                colors: const <Color>[_base, _luz, _base],
                stops: const <double>[0.3, 0.5, 0.7],
                transform: _Deslizar(avance),
              ),
        shape: circulo ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circulo ? null : BorderRadius.circular(radio),
      );

  @override
  Widget build(BuildContext context) {
    final Animation<double>? brillo = _BrilloEsqueleto.de(context);
    final double? ancho = circulo ? alto : this.ancho;
    if (brillo == null) {
      return Container(width: ancho, height: alto, decoration: _decoracion(null));
    }
    return AnimatedBuilder(
      animation: brillo,
      builder: (context, _) => Container(width: ancho, height: alto, decoration: _decoracion(brillo.value)),
    );
  }
}

/// Esqueleto de una tarjeta de publicación (Feed y Mis publicaciones).
class EsqueletoTarjeta extends StatelessWidget {
  const EsqueletoTarjeta({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColores.superficie,
        borderRadius: BorderRadius.circular(AppMedidas.radioTarjeta),
        border: Border.all(color: AppColores.borde.withValues(alpha: 0.5)),
        boxShadow: AppSombras.tarjeta,
      ),
      child: const Row(
        children: [
          CajaEsqueleto(ancho: 96, alto: 96, radio: AppMedidas.radioCampo),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CajaEsqueleto(alto: 14),
                SizedBox(height: 8),
                FractionallySizedBox(widthFactor: 0.6, child: CajaEsqueleto(alto: 14)),
                SizedBox(height: 10),
                FractionallySizedBox(widthFactor: 0.45, child: CajaEsqueleto(alto: 10)),
                SizedBox(height: 12),
                Row(
                  children: [
                    CajaEsqueleto(ancho: 64, alto: 22, radio: 999),
                    SizedBox(width: 6),
                    CajaEsqueleto(ancho: 72, alto: 22, radio: 999),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Esqueleto de una conversación de la bandeja de mensajes.
class EsqueletoConversacion extends StatelessWidget {
  const EsqueletoConversacion({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: AppMedidas.margen, vertical: 12),
      child: Row(
        children: [
          CajaEsqueleto(alto: 48, circulo: true),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FractionallySizedBox(widthFactor: 0.5, child: CajaEsqueleto(alto: 14)),
                SizedBox(height: 8),
                CajaEsqueleto(alto: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lista de esqueletos que ocupa la pantalla mientras carga.
class ListaEsqueleto extends StatelessWidget {
  const ListaEsqueleto({
    super.key,
    required this.elemento,
    this.cantidad = 6,
    this.separacion = 10,
    this.padding = EdgeInsets.zero,
  });

  final Widget elemento;
  final int cantidad;
  final double separacion;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Esqueleto(
      child: ListView.separated(
        padding: padding,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: cantidad,
        separatorBuilder: (context, _) => SizedBox(height: separacion),
        itemBuilder: (context, _) => elemento,
      ),
    );
  }
}
