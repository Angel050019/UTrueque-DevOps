import '../../../../core/errors/failures.dart';
import '../entities/isbn.dart';

/// El ISBN no tiene 10 o 13 dígitos válidos.
class IsbnInvalidoFailure extends Failure {
  const IsbnInvalidoFailure() : super(Isbn.mensajeInvalido);
}

/// Ninguna de las APIs conoce ese libro.
class LibroNoEncontradoFailure extends Failure {
  const LibroNoEncontradoFailure() : super('No encontramos ese libro. Puedes llenar los datos a mano.');
}

/// Las APIs de libros no respondieron o respondieron con error.
/// SEGURIDAD: el mensaje no dice qué servicio falló ni por qué.
class LibrosServicioFailure extends Failure {
  const LibrosServicioFailure() : super('No pudimos consultar el catálogo de libros. Inténtalo de nuevo.');
}
