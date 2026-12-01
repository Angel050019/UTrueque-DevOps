import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_ui.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/resolver_destino_inicial.dart';
import '../navegacion_inicial.dart';

/// Pantalla 1 - Splash (carga inicial).
/// Verifica en segundo plano si hay una sesión activa guardada y
/// redirige a Feed principal o a Inicio de sesión según corresponda.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  /// Rediseño: entrada del logo, la frase y el indicador (una vez).
  late final AnimationController _entrada = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  /// Rediseño: los círculos del fondo flotan despacio mientras carga.
  late final AnimationController _flotar = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat(reverse: true);

  late final Animation<double> _logo = CurvedAnimation(
    parent: _entrada,
    curve: const Interval(0, 0.65, curve: Curves.easeOutBack),
  );
  late final Animation<double> _frase = CurvedAnimation(
    parent: _entrada,
    curve: const Interval(0.35, 0.85, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _indicador = CurvedAnimation(
    parent: _entrada,
    curve: const Interval(0.6, 1, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _verificarSesion());
  }

  @override
  void dispose() {
    _entrada.dispose();
    _flotar.dispose();
    super.dispose();
  }

  Future<void> _verificarSesion() async {
    // Tiempo mínimo para que se vea la animación del logo.
    final Future<void> minimo = Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;

    // HU-02: sin sesión → Login; perfil incompleto → Completar perfil;
    // perfil completo → Feed. La regla vive en ResolverDestinoInicial.
    final DestinoInicial destino =
        await ResolverDestinoInicial(context.read<AuthRepository>())();
    await minimo;
    if (!mounted) return;

    Navigator.of(context).pushReplacementNamed(rutaParaDestino(destino));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColores.primario,
      body: Stack(
        children: [
          // Círculos decorativos del diseño, flotando.
          AnimatedBuilder(
            animation: _flotar,
            builder: (context, _) {
              final double t = Curves.easeInOut.transform(_flotar.value);
              return Stack(
                children: [
                  Positioned(
                    top: -90 + 18 * t,
                    right: -140 + 10 * t,
                    child: _Circulo(diametro: 320, color: AppColores.sobrePrimario.withValues(alpha: 0.06)),
                  ),
                  Positioned(
                    bottom: -60 + 22 * t,
                    left: -110 - 8 * t,
                    child: _Circulo(diametro: 260, color: AppColores.acento.withValues(alpha: 0.18)),
                  ),
                  Positioned(
                    top: 140 - 16 * t,
                    left: -30 + 12 * t,
                    child: _Circulo(diametro: 70, color: AppColores.acento.withValues(alpha: 0.10)),
                  ),
                ],
              );
            },
          ),
          SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FadeTransition(
                    opacity: _entrada.drive(CurveTween(curve: const Interval(0, 0.4))),
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.7, end: 1).animate(_logo),
                      child: const AppLogo(ancho: 260),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FadeTransition(
                    opacity: _frase,
                    child: SlideTransition(
                      position: Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero).animate(_frase),
                      child: Text(
                        'Compra, vende e intercambia\ndentro de tu universidad',
                        textAlign: TextAlign.center,
                        style: AppTexto.cuerpo(
                          color: AppColores.sobrePrimario.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  FadeTransition(
                    opacity: _indicador,
                    child: const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: AppColores.acento,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 32,
            child: FadeTransition(
              opacity: _indicador,
              child: Text(
                'Universidad Tecnológica de San Juan del Río',
                textAlign: TextAlign.center,
                style: AppTexto.cuerpo(
                  size: 12,
                  color: AppColores.sobrePrimario.withValues(alpha: 0.7),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Circulo extends StatelessWidget {
  const _Circulo({required this.diametro, required this.color});

  final double diametro;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diametro,
      height: diametro,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}
