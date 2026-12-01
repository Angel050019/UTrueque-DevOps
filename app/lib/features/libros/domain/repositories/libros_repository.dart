import '../entities/libro.dart';

/// Contrato para buscar libros en APIs de terceros (Sprint 10).
abstract class LibrosRepository {
  /// El libro con ese ISBN (ya limpio y válido), o `null` si nadie lo conoce.
  Future<Libro?> buscarPorIsbn(String isbn);
}
