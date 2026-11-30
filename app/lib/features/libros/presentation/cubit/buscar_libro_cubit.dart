import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/libro.dart';
import '../../domain/errors/libros_failures.dart';
import '../../domain/usecases/buscar_libro_por_isbn.dart';

/// Estado del buscador de libros por ISBN en "Publicar artículo".
class BuscarLibroState extends Equatable {
  const BuscarLibroState({this.buscando = false, this.libro, this.error});

  final bool buscando;

  /// El libro encontrado (se muestra para que el estudiante lo confirme).
  final Libro? libro;

  /// Por qué no se encontró (ISBN inválido, no existe, sin conexión...).
  final String? error;

  @override
  List<Object?> get props => [buscando, libro, error];
}

class BuscarLibroCubit extends Cubit<BuscarLibroState> {
  BuscarLibroCubit(this._buscar) : super(const BuscarLibroState());

  final BuscarLibroPorIsbn _buscar;

  Future<void> buscar(String isbn) async {
    if (state.buscando) return;
    _emitir(const BuscarLibroState(buscando: true));
    try {
      _emitir(BuscarLibroState(libro: await _buscar(isbn)));
    } on Failure catch (f) {
      _emitir(BuscarLibroState(error: f.mensaje));
    } catch (_) {
      _emitir(BuscarLibroState(error: const LibrosServicioFailure().mensaje));
    }
  }

  /// Después de usar los datos, o al cambiar el ISBN.
  void limpiar() => _emitir(const BuscarLibroState());

  void _emitir(BuscarLibroState nuevo) {
    if (!isClosed) emit(nuevo);
  }
}
