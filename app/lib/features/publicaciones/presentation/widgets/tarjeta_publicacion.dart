import 'package:flutter/material.dart';

import '../../../../core/animaciones/animaciones.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/etiqueta_precio.dart';
import '../../../../core/utils/formato_precio.dart';
import '../../domain/entities/modalidad.dart';
import '../../domain/entities/publicacion.dart';
import '../publicacion_keys.dart';
import 'etiqueta_publicacion.dart';

/// Tarjeta de una publicación en el Feed: portada a la izquierda y, a la
/// derecha, categoría, título, dueño, etiqueta de precio y estado.
class TarjetaPublicacion extends StatelessWidget {
  const TarjetaPublicacion({super.key, required this.publicacion, this.onTap});

  static const double _ladoPortada = 96;

  /// Rediseño: la portada "vuela" de la tarjeta al Detalle con esta
  /// etiqueta (animación Hero). El Detalle usa la misma.
  static String etiquetaPortada(String id) => 'portada-$id';

  final Publicacion publicacion;

  /// Qué pasa al tocar la tarjeta (HU-04: abre el Detalle).
  final VoidCallback? onTap;

  String get _textoModalidad {
    final double? precio = publicacion.precio;
    if (publicacion.modalidad == Modalidad.venta && precio != null) {
      return formatearPrecio(precio);
    }
    return publicacion.modalidad.etiqueta;
  }

  @override
  Widget build(BuildContext context) {
    final String? categoria = publicacion.categoriaNombre;
    final String? dueno = publicacion.duenoNombre;
    // Rediseño (versión final): categoría arriba, título, dueño y, abajo,
    // la etiqueta de trueque con el precio junto al estado.
    // Auditoría: el lector de pantalla lee la tarjeta como un solo botón
    // ("Calculadora Casio, $150, Disponible") en lugar de pieza por pieza.
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: Rebote(
          escala: 0.98,
          activo: onTap != null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppMedidas.radioTarjeta),
              boxShadow: AppSombras.tarjeta,
            ),
            child: Material(
              key: PublicacionKeys.tarjeta(publicacion.id),
              color: AppColores.superficie,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppMedidas.radioTarjeta),
                side: BorderSide(color: AppColores.borde.withValues(alpha: 0.5)),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      Hero(
                        tag: etiquetaPortada(publicacion.id),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppMedidas.radioCampo),
                          child: SizedBox(
                            width: _ladoPortada,
                            height: _ladoPortada,
                            child: _Portada(url: publicacion.portadaUrl),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (categoria != null)
                              Text(
                                categoria,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTexto.etiqueta(color: AppColores.primarioClaro).copyWith(fontSize: 12),
                              ),
                            const SizedBox(height: 2),
                            Text(
                              publicacion.titulo,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTexto.subtitulo(size: 15),
                            ),
                            if (dueno != null) ...[
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  const Icon(Icons.person_outline_rounded, size: 14, color: AppColores.textoSecundario),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      dueno,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTexto.cuerpo(size: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Flexible(child: EtiquetaPrecio(texto: _textoModalidad)),
                                const SizedBox(width: 8),
                                EtiquetaPublicacion.estado(publicacion.estado),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Portada extends StatelessWidget {
  const _Portada({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    const Widget sinFoto = ColoredBox(
      color: AppColores.primarioSuave,
      child: Icon(Icons.image_outlined, color: AppColores.primario),
    );
    final String? direccion = url;
    if (direccion == null) return sinFoto;
    return Image.network(
      direccion,
      fit: BoxFit.cover,
      // Auditoría: se decodifica al tamaño de la miniatura y no a la
      // resolución original de la cámara (menos memoria y scroll fluido).
      cacheWidth: (TarjetaPublicacion._ladoPortada * MediaQuery.devicePixelRatioOf(context)).round(),
      errorBuilder: (context, error, stackTrace) => sinFoto,
      // Rediseño: la foto aparece suavemente cuando termina de bajar.
      frameBuilder: (context, child, cuadro, yaEstaba) => yaEstaba
          ? child
          : AnimatedOpacity(
              opacity: cuadro == null ? 0 : 1,
              duration: AppMovimiento.normal,
              curve: AppMovimiento.entrada,
              child: child,
            ),
      loadingBuilder: (context, child, progreso) =>
          progreso == null ? child : const ColoredBox(color: AppColores.primarioSuave),
    );
  }
}
