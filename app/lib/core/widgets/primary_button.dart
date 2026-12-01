import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../animaciones/animaciones.dart';
import '../theme/app_theme.dart';

/// Botón primario estándar de UTrueque, con estado de carga integrado.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.texto,
    required this.onPressed,
    this.cargando = false,
  });

  final String texto;
  final VoidCallback? onPressed;
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    // Rediseño: el botón se encoge al tocarlo y el texto cambia al
    // indicador de carga con un desvanecido.
    final bool activo = !cargando && onPressed != null;
    // Rediseño: degradado de la marca con sombra suave; sin sombra cuando
    // está desactivado o cargando.
    return Rebote(
      activo: activo,
      child: AnimatedContainer(
        duration: AppMovimiento.normal,
        width: double.infinity,
        height: AppMedidas.altoBoton,
        decoration: BoxDecoration(
          gradient: AppColores.degradado,
          borderRadius: BorderRadius.circular(AppMedidas.radioBoton),
          boxShadow: activo ? AppSombras.boton : const <BoxShadow>[],
        ),
        child: ElevatedButton(
          // Versión final: vibración corta al tocar el botón principal.
          onPressed: cargando || onPressed == null
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  onPressed!();
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: AppColores.sobrePrimario,
            disabledBackgroundColor: AppColores.fondo.withValues(alpha: 0.35),
            disabledForegroundColor: AppColores.sobrePrimario,
            shadowColor: Colors.transparent,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppMedidas.radioBoton),
            ),
            textStyle: AppTexto.subtitulo(color: AppColores.sobrePrimario),
          ),
          child: AnimatedSwitcher(
            duration: AppMovimiento.rapido,
            transitionBuilder: (child, animacion) => FadeTransition(
              opacity: animacion,
              child: ScaleTransition(scale: animacion, child: child),
            ),
            child: cargando
                ? const SizedBox(
                    key: ValueKey<String>('cargando'),
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColores.sobrePrimario,
                    ),
                  )
                : Text(texto, key: const ValueKey<String>('texto')),
          ),
        ),
      ),
    );
  }
}

/// Botón secundario (contorno), para acciones como "Editar perfil".
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({super.key, required this.texto, required this.onPressed});

  final String texto;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Rebote(
      activo: onPressed != null,
      child: SizedBox(
        width: double.infinity,
        height: AppMedidas.altoBoton,
        child: OutlinedButton(
          onPressed: onPressed == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onPressed!();
                },
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColores.primario,
            backgroundColor: AppColores.superficie,
            side: const BorderSide(color: AppColores.primario, width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppMedidas.radioBoton),
            ),
            textStyle: AppTexto.subtitulo(color: AppColores.primario),
          ),
          child: Text(texto),
        ),
      ),
    );
  }
}
