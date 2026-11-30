import '../../domain/entities/libro.dart';
import '../../domain/errors/libros_failures.dart';
import '../../domain/repositories/libros_repository.dart';
import '../fuentes/fuentes_libros.dart';

/// Pregunta a las [fuentes] en orden (Google Books primero, Open Library de
/// respaldo) y regresa el primer libro que encuentre.
///
/// Si una fuente falla se intenta con la siguiente. Solo si TODAS fallan
/// (y ninguna lo encontró) se lanza [LibrosServicioFailure].
class LibrosRepositoryImpl implements LibrosRepository {
  LibrosRepositoryImpl(this.fuentes);

  final List<FuenteLibros> fuentes;

  @override
  Future<Libro?> buscarPorIsbn(String isbn) async {
    bool algunaRespondio = false;
    for (final FuenteLibros fuente in fuentes) {
      try {
        final Libro? libro = await fuente.buscar(isbn);
        algunaRespondio = true;
        if (libro != null) return libro;
      } on LibrosServicioFailure {
        continue;
      }
    }
    if (!algunaRespondio) throw const LibrosServicioFailure();
    return null;
  }
}
