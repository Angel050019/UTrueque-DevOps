import 'package:flutter/material.dart';

/// Rediseño con animaciones: duraciones y curvas que comparte toda la app.
///
/// Todas las animaciones terminan solas (menos los esqueletos de carga),
/// así las pruebas con `pumpAndSettle` siguen funcionando. Ninguna usa
/// `Future.delayed`: los retrasos se hacen con `Interval`, sin timers.
class AppMovimiento {
  AppMovimiento._();

  static const Duration rapido = Duration(milliseconds: 140);
  static const Duration normal = Duration(milliseconds: 320);
  static const Duration lento = Duration(milliseconds: 520);

  /// Entre una tarjeta y la siguiente al aparecer en una lista.
  static const Duration escalon = Duration(milliseconds: 55);

  /// Solo las primeras tarjetas entran escalonadas; las demás, de inmediato.
  static const int maximoEscalonados = 8;

  static const Curve entrada = Curves.easeOutCubic;
  static const Curve salida = Curves.easeInCubic;
}

/// Auditoría de accesibilidad: `true` si el estudiante activó "quitar
/// animaciones" en su celular. Las animaciones decorativas se omiten.
bool sinAnimaciones(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Transición entre pantallas de UTrueque: la nueva entra deslizándose un
/// poco desde la derecha mientras aparece; la de atrás se corre a la
/// izquierda y se oscurece apenas. Se usa en todo el tema (ver AppTheme).
class TransicionUTrueque extends PageTransitionsBuilder {
  const TransicionUTrueque();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Auditoría: si el celular tiene "quitar animaciones", solo aparece.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return FadeTransition(opacity: animation, child: child);
    }
    final Animation<double> entra = CurvedAnimation(
      parent: animation,
      curve: AppMovimiento.entrada,
      reverseCurve: AppMovimiento.salida,
    );
    final Animation<double> queda = CurvedAnimation(
      parent: secondaryAnimation,
      curve: AppMovimiento.entrada,
      reverseCurve: AppMovimiento.salida,
    );
    return SlideTransition(
      position: Tween<Offset>(begin: Offset.zero, end: const Offset(-0.06, 0)).animate(queda),
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0.12, 0), end: Offset.zero).animate(entra),
        child: FadeTransition(opacity: entra, child: child),
      ),
    );
  }
}

/// Hace aparecer a [child] subiendo un poco y desvaneciéndose, una sola vez.
///
/// [orden] escalona la entrada en listas: la tarjeta 0 entra primero, la 1
/// un poco después, etc. (hasta [AppMovimiento.maximoEscalonados]).
class Aparecer extends StatelessWidget {
  const Aparecer({
    super.key,
    required this.child,
    this.orden = 0,
    this.desplazamiento = 18,
    this.duracion = AppMovimiento.lento,
  });

  final Widget child;
  final int orden;
  final double desplazamiento;
  final Duration duracion;

  @override
  Widget build(BuildContext context) {
    // Auditoría: se respeta "quitar animaciones" de accesibilidad.
    if (sinAnimaciones(context)) return child;
    final int pasos = orden.clamp(0, AppMovimiento.maximoEscalonados);
    final int retraso = AppMovimiento.escalon.inMilliseconds * pasos;
    final int total = duracion.inMilliseconds + retraso;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(retraso / total, 1, curve: AppMovimiento.entrada),
      child: child,
      builder: (context, valor, child) => Opacity(
        opacity: valor.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - valor) * desplazamiento),
          child: child,
        ),
      ),
    );
  }
}

/// Se encoge un poco mientras el dedo está encima y rebota al soltar.
/// No cambia qué pasa al tocar: solo se ve.
class Rebote extends StatefulWidget {
  const Rebote({super.key, required this.child, this.activo = true, this.escala = 0.96});

  final Widget child;
  final bool activo;
  final double escala;

  @override
  State<Rebote> createState() => _ReboteState();
}

class _ReboteState extends State<Rebote> {
  bool _presionado = false;

  void _cambiar(bool presionado) {
    // Soltar siempre se atiende (el botón pudo desactivarse con el dedo encima).
    if ((presionado && !widget.activo) || _presionado == presionado) return;
    setState(() => _presionado = presionado);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _cambiar(true),
      onPointerUp: (_) => _cambiar(false),
      onPointerCancel: (_) => _cambiar(false),
      child: AnimatedScale(
        scale: _presionado && widget.activo ? widget.escala : 1,
        duration: AppMovimiento.rapido,
        curve: _presionado ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Ícono que entra con un pequeño rebote (estados vacíos y de error).
class IconoAnimado extends StatelessWidget {
  const IconoAnimado({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (sinAnimaciones(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.elasticOut,
      child: child,
      builder: (context, valor, child) => Transform.scale(
        scale: 0.6 + 0.4 * valor,
        child: Opacity(opacity: valor.clamp(0.0, 1.0), child: child),
      ),
    );
  }
}
