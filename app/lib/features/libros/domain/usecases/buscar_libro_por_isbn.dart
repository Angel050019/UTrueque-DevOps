import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../entities/isbn.dart';
import '../entities/libro.dart';
import '../errors/libros_failures.dart';
import '../repositories/libros_repository.dart';

/// Caso de uso: buscar un libro por su ISBN para llenar la publicación.
///
/// 1. Revisa el ISBN (dígito verificador) sin tocar la red.
/// 2. Revisa la conexión.
/// 3. Pregunta a las APIs de libros. Si nadie lo conoce, lo dice.
class BuscarLibroPorIsbn {
  BuscarLibroPorIsbn(this._repository, this._networkInfo);

  final LibrosRepository _repository;
  final NetworkInfo _networkInfo;

  Future<Libro> call(String texto) async {
    if (!Isbn.esValido(texto)) throw const IsbnInvalidoFailure();
    if (!await _networkInfo.estaConectado) throw const SinConexionFailure();
    final Libro? libro = await _repository.buscarPorIsbn(Isbn.limpiar(texto));
    if (libro == null) throw const LibroNoEncontradoFailure();
    return libro;
  }
}
