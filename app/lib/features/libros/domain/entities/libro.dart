import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_constants.dart';
import 'texto_seguro.dart';

/// Datos de un libro que llegan de una API de terceros (Google Books u Open
/// Library) al buscarlo por su ISBN (Sprint 10).
class Libro extends Equatable {
  const Libro({
    required this.isbn,
    required this.titulo,
    required this.fuente,
    this.autores = const <String>[],
    this.editorial,
    this.anio,
    this.paginas,
    this.portadaUrl,
  });

  final String isbn;
  final String titulo;
  final List<String> autores;
  final String? editorial;
  final String? anio;
  final int? paginas;

  /// Solo se guarda si es `https://` (SEGURIDAD: nada de contenido sin cifrar).
  final String? portadaUrl;

  /// "Google Books" u "Open Library", para dar el crédito en pantalla.
  final String fuente;

  /// "Ana López y Juan Pérez", o `null` si no trae autores.
  String? get autoresTexto {
    if (autores.isEmpty) return null;
    if (autores.length == 1) return autores.first;
    return '${autores.sublist(0, autores.length - 1).join(', ')} y ${autores.last}';
  }

  /// El título como se pone en la publicación: solo caracteres permitidos
  /// (Sprint 6) y como máximo el largo del título.
  String get tituloParaPublicacion =>
      TextoSeguro.paraTitulo(titulo, maximo: AppConstants.tituloLongitudMaxima);

  /// Una descripción lista para la publicación, con los datos del libro.
  /// El estudiante la completa con el estado de SU ejemplar.
  String get descripcionParaPublicacion {
    final List<String> lineas = <String>[
      'Libro: $titulo',
      if (autoresTexto != null) 'Autor: $autoresTexto',
      if (editorial != null) 'Editorial: $editorial',
      if (anio != null) 'Año: $anio',
      if (paginas != null) 'Páginas: $paginas',
      'ISBN: $isbn',
      'Estado del ejemplar: ',
    ];
    return TextoSeguro.paraDescripcion(lineas.join('\n'), maximo: AppConstants.descripcionLongitudMaxima);
  }

  @override
  List<Object?> get props => [isbn, titulo, autores, editorial, anio, paginas, portadaUrl, fuente];
}
