import 'package:flutter/widgets.dart';

/// Keys del buscador de libros por ISBN (Sprint 10). Si rediseñas, CONSERVA
/// las Keys.
class LibrosKeys {
  LibrosKeys._();

  static const Key buscador = Key('libros_buscador');
  static const Key isbnField = Key('libros_isbn');
  static const Key buscarBoton = Key('libros_buscar');
  static const Key error = Key('libros_error');
  static const Key resultado = Key('libros_resultado');
  static const Key usarBoton = Key('libros_usar');
}
