import 'package:flutter/material.dart';

import '../animaciones/animaciones.dart';
import '../theme/app_theme.dart';

/// Pantalla de aviso a pantalla completa: ícono en círculo, título, texto y
/// una acción opcional (por ejemplo "Reintentar"). La usan el Feed y el
/// Detalle para los estados de vacío, error y "ya no está disponible".
///
/// Es una lista con scroll siempre activo para que "jalar para actualizar"
/// también funcione sobre el aviso.
class AvisoPantalla extends StatelessWidget {
  const AvisoPantalla({
    super.key,
    required this.icono,
    required this.titulo,
    required this.texto,
    this.accion,
    this.margen = const EdgeInsets.fromLTRB(16, 24, 16, 88),
  });

  final IconData icono;
  final String titulo;
  final String texto;
  final Widget? accion;

  /// Espacio alrededor del contenido (el Feed deja lugar abajo para el
  /// botón "Publicar").
  final EdgeInsetsGeometry margen;

  @override
  Widget build(BuildContext context) {
    final Widget? boton = accion;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: margen,
      children: [
        // Rediseño: el ícono entra con rebote sobre dos círculos (azul y menta)
        // y el texto y el botón aparecen después.
        Center(
          child: IconoAnimado(
            child: Container(
              width: 140,
              height: 140,
              decoration: const BoxDecoration(color: AppColores.acentoSuave, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  color: AppColores.primarioSuave,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColores.superficie, width: 4),
                ),
                child: Icon(icono, size: 48, color: AppColores.primario),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Aparecer(
          orden: 2,
          child: Text(titulo, textAlign: TextAlign.center, style: AppTexto.subtitulo(size: 18)),
        ),
        const SizedBox(height: 8),
        Aparecer(
          orden: 3,
          child: Text(texto, textAlign: TextAlign.center, style: AppTexto.cuerpo(size: 14)),
        ),
        if (boton != null) ...[const SizedBox(height: 20), Aparecer(orden: 5, child: boton)],
      ],
    );
  }
}
