import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/animaciones/animaciones.dart';
import '../../../../core/theme/app_theme.dart';

/// Versión final · fotos a pantalla completa con zoom.
///
/// Referencia de mercados en línea: el comprador quiere ver de cerca el
/// estado del artículo. Se desliza entre fotos, se acerca con dos dedos
/// (o doble toque) y se cierra con la X o deslizando hacia abajo.
Future<void> abrirVisorFotos(BuildContext context, {required List<String> urls, int inicial = 0}) {
  HapticFeedback.selectionClick();
  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black,
      transitionDuration: AppMovimiento.normal,
      reverseTransitionDuration: AppMovimiento.normal,
      pageBuilder: (context, animacion, secundaria) => VisorFotos(urls: urls, inicial: inicial),
      transitionsBuilder: (context, animacion, secundaria, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animacion, curve: AppMovimiento.entrada),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1).animate(
            CurvedAnimation(parent: animacion, curve: AppMovimiento.entrada),
          ),
          child: child,
        ),
      ),
    ),
  );
}

class VisorFotos extends StatefulWidget {
  const VisorFotos({super.key, required this.urls, this.inicial = 0});

  final List<String> urls;
  final int inicial;

  @override
  State<VisorFotos> createState() => _VisorFotosState();
}

class _VisorFotosState extends State<VisorFotos> {
  late final PageController _paginas = PageController(initialPage: widget.inicial);
  late int _actual = widget.inicial;

  /// Mientras una foto está acercada no se cambia de página ni se cierra.
  bool _acercada = false;

  /// Arrastre vertical para cerrar.
  double _arrastre = 0;

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  void _cerrar() => Navigator.of(context).maybePop();

  @override
  Widget build(BuildContext context) {
    final double opacidadFondo = (1 - (_arrastre.abs() / 400)).clamp(0.3, 1.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black.withValues(alpha: opacidadFondo),
        body: GestureDetector(
          onVerticalDragUpdate: _acercada ? null : (d) => setState(() => _arrastre += d.delta.dy),
          onVerticalDragEnd: _acercada
              ? null
              : (d) {
                  if (_arrastre.abs() > 120 || (d.primaryVelocity ?? 0).abs() > 900) {
                    _cerrar();
                  } else {
                    setState(() => _arrastre = 0);
                  }
                },
          child: Stack(
            children: [
              AnimatedContainer(
                duration: _arrastre == 0 ? AppMovimiento.normal : Duration.zero,
                curve: AppMovimiento.entrada,
                transform: Matrix4.translationValues(0, _arrastre, 0),
                child: PageView.builder(
                  controller: _paginas,
                  physics: _acercada ? const NeverScrollableScrollPhysics() : const PageScrollPhysics(),
                  itemCount: widget.urls.length,
                  onPageChanged: (i) => setState(() => _actual = i),
                  itemBuilder: (context, i) => _FotoConZoom(
                    url: widget.urls[i],
                    alCambiarZoom: (acercada) {
                      if (acercada != _acercada) setState(() => _acercada = acercada);
                    },
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Cerrar',
                        onPressed: _cerrar,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          minimumSize: const Size(48, 48),
                        ),
                        icon: const Icon(Icons.close_rounded, color: Colors.white),
                      ),
                      const Spacer(),
                      if (widget.urls.length > 1)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${_actual + 1} de ${widget.urls.length}',
                            style: AppTexto.cuerpo(size: 13, color: Colors.white, peso: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      'Pellizca o toca dos veces para acercar',
                      textAlign: TextAlign.center,
                      style: AppTexto.cuerpo(size: 12, color: Colors.white.withValues(alpha: 0.7)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Una foto que se acerca con dos dedos o con doble toque.
class _FotoConZoom extends StatefulWidget {
  const _FotoConZoom({required this.url, required this.alCambiarZoom});

  final String url;
  final ValueChanged<bool> alCambiarZoom;

  @override
  State<_FotoConZoom> createState() => _FotoConZoomState();
}

class _FotoConZoomState extends State<_FotoConZoom> with SingleTickerProviderStateMixin {
  final TransformationController _transformacion = TransformationController();
  late final AnimationController _animacion = AnimationController(vsync: this, duration: AppMovimiento.normal)
    ..addListener(() {
      final Animation<Matrix4>? actual = _matriz;
      if (actual != null) _transformacion.value = actual.value;
    });
  Animation<Matrix4>? _matriz;
  TapDownDetails? _toque;

  @override
  void dispose() {
    _animacion.dispose();
    _transformacion.dispose();
    super.dispose();
  }

  void _avisar() => widget.alCambiarZoom(_transformacion.value.getMaxScaleOnAxis() > 1.01);

  void _dobleToque() {
    final bool acercada = _transformacion.value.getMaxScaleOnAxis() > 1.01;
    final Matrix4 destino;
    if (acercada) {
      destino = Matrix4.identity();
    } else {
      final Offset punto = _toque?.localPosition ?? Offset.zero;
      const double escala = 2.5;
      // Acercar 2.5 veces alrededor del punto que se tocó.
      destino = Matrix4.diagonal3Values(escala, escala, 1)
        ..setTranslationRaw(-punto.dx * (escala - 1), -punto.dy * (escala - 1), 0);
    }
    _matriz = Matrix4Tween(begin: _transformacion.value, end: destino)
        .animate(CurvedAnimation(parent: _animacion, curve: AppMovimiento.entrada));
    _animacion.forward(from: 0).whenComplete(_avisar);
    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (d) => _toque = d,
      onDoubleTap: _dobleToque,
      child: InteractiveViewer(
        transformationController: _transformacion,
        minScale: 1,
        maxScale: 4,
        onInteractionEnd: (_) => _avisar(),
        child: Center(
          child: Image.network(
            widget.url,
            fit: BoxFit.contain,
            loadingBuilder: (context, child, progreso) => progreso == null
                ? child
                : const Center(child: CircularProgressIndicator(color: AppColores.acento)),
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.broken_image_outlined,
              color: Colors.white54,
              size: 64,
            ),
          ),
        ),
      ),
    );
  }
}
