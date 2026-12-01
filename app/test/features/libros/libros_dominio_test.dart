import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:utrueque/core/errors/failures.dart';
import 'package:utrueque/core/network/network_info.dart';
import 'package:utrueque/core/utils/caracteres_permitidos.dart';
import 'package:utrueque/features/libros/domain/entities/isbn.dart';
import 'package:utrueque/features/libros/domain/entities/libro.dart';
import 'package:utrueque/features/libros/domain/entities/texto_seguro.dart';
import 'package:utrueque/features/libros/domain/errors/libros_failures.dart';
import 'package:utrueque/features/libros/domain/repositories/libros_repository.dart';
import 'package:utrueque/features/libros/domain/usecases/buscar_libro_por_isbn.dart';
import 'package:utrueque/features/libros/presentation/cubit/buscar_libro_cubit.dart';

class _MockRepo extends Mock implements LibrosRepository {}

class _MockRed extends Mock implements NetworkInfo {}

const Libro calculo = Libro(
  isbn: '9780306406157',
  titulo: 'Cálculo',
  autores: <String>['James Stewart'],
  editorial: 'Cengage',
  anio: '2012',
  paginas: 1100,
  portadaUrl: 'https://books.google.com/portada.jpg',
  fuente: 'Google Books',
);

void main() {
  group('Isbn', () {
    test('acepta ISBN-13 e ISBN-10 (también con X), con guiones o espacios', () {
      expect(Isbn.esValido('9780306406157'), isTrue);
      expect(Isbn.esValido('978-0-306-40615-7'), isTrue);
      expect(Isbn.esValido('0306406152'), isTrue);
      expect(Isbn.esValido('0 8044 2957 x'), isTrue);
      expect(Isbn.limpiar('978-0 306'), '9780306');
    });

    test('rechaza dígito verificador incorrecto, largo incorrecto o letras', () {
      expect(Isbn.esValido('9780306406158'), isFalse);
      expect(Isbn.esValido('0306406153'), isFalse);
      expect(Isbn.esValido('12345'), isFalse);
      expect(Isbn.esValido('97803064061AB'), isFalse);
      expect(Isbn.esValido(''), isFalse);
    });
  });

  group('TextoSeguro (SEGURIDAD: texto de terceros)', () {
    test('quita lo no permitido y cambia signos comunes', () {
      expect(TextoSeguro.paraTitulo('Física <b>"Universitaria"</b>; Vol. 1 & 2', maximo: 80),
          'Física bUniversitaria/b, Vol. 1 y 2');
      expect(TextoSeguro.paraTitulo('C++ — guía\npráctica 😀', maximo: 80), 'C++ - guía práctica');
    });

    test('respeta el largo máximo y los saltos de línea de la descripción', () {
      expect(TextoSeguro.paraTitulo('a' * 100, maximo: 80).length, 80);
      expect(TextoSeguro.paraDescripcion('Uno\n  dos   tres  ', maximo: 500), 'Uno\ndos tres');
    });

    test('el resultado siempre pasa la validación del Sprint 6', () {
      const String sucio = "Programación en C#: 'Edición' [3ra] — 50% {oferta} …";
      expect(CaracteresPermitidos.esTituloValido(TextoSeguro.paraTitulo(sucio, maximo: 80)), isTrue);
      expect(CaracteresPermitidos.esDescripcionValida(TextoSeguro.paraDescripcion('$sucio\n$sucio', maximo: 500)), isTrue);
    });
  });

  group('Libro', () {
    test('autores en texto', () {
      expect(calculo.autoresTexto, 'James Stewart');
      expect(const Libro(isbn: 'x', titulo: 't', fuente: 'f').autoresTexto, isNull);
      expect(const Libro(isbn: 'x', titulo: 't', fuente: 'f', autores: ['A', 'B', 'C']).autoresTexto, 'A, B y C');
    });

    test('título y descripción listos para la publicación', () {
      expect(calculo.tituloParaPublicacion, 'Cálculo');
      expect(
        calculo.descripcionParaPublicacion,
        'Libro: Cálculo\nAutor: James Stewart\nEditorial: Cengage\nAño: 2012\nPáginas: 1100\nISBN: 9780306406157\nEstado del ejemplar:',
      );
      expect(CaracteresPermitidos.esDescripcionValida(calculo.descripcionParaPublicacion), isTrue);
      expect(const Libro(isbn: '1', titulo: 'T', fuente: 'f').descripcionParaPublicacion, 'Libro: T\nISBN: 1\nEstado del ejemplar:');
    });

    test('igualdad por valor', () {
      expect(calculo, const Libro(
        isbn: '9780306406157',
        titulo: 'Cálculo',
        autores: <String>['James Stewart'],
        editorial: 'Cengage',
        anio: '2012',
        paginas: 1100,
        portadaUrl: 'https://books.google.com/portada.jpg',
        fuente: 'Google Books',
      ));
    });
  });

  group('BuscarLibroPorIsbn y BuscarLibroCubit', () {
    late _MockRepo repo;
    late _MockRed red;

    setUp(() {
      repo = _MockRepo();
      red = _MockRed();
      when(() => red.estaConectado).thenAnswer((_) async => true);
    });

    test('busca con el ISBN limpio', () async {
      when(() => repo.buscarPorIsbn('9780306406157')).thenAnswer((_) async => calculo);
      expect(await BuscarLibroPorIsbn(repo, red)('978-0-306-40615-7'), calculo);
    });

    test('ISBN inválido no toca la red', () async {
      await expectLater(BuscarLibroPorIsbn(repo, red)('123'), throwsA(isA<IsbnInvalidoFailure>()));
      verifyNever(() => red.estaConectado);
      verifyNever(() => repo.buscarPorIsbn(any()));
    });

    test('sin conexión no se consulta', () async {
      when(() => red.estaConectado).thenAnswer((_) async => false);
      await expectLater(BuscarLibroPorIsbn(repo, red)('9780306406157'), throwsA(isA<SinConexionFailure>()));
      verifyNever(() => repo.buscarPorIsbn(any()));
    });

    test('nadie lo conoce → LibroNoEncontrado', () async {
      when(() => repo.buscarPorIsbn(any())).thenAnswer((_) async => null);
      await expectLater(BuscarLibroPorIsbn(repo, red)('9780306406157'), throwsA(isA<LibroNoEncontradoFailure>()));
    });

    test('el Cubit muestra el libro, el error y se limpia', () async {
      when(() => repo.buscarPorIsbn('9780306406157')).thenAnswer((_) async => calculo);
      final BuscarLibroCubit cubit = BuscarLibroCubit(BuscarLibroPorIsbn(repo, red));

      await cubit.buscar('9780306406157');
      expect(cubit.state, const BuscarLibroState(libro: calculo));

      await cubit.buscar('1');
      expect(cubit.state.error, Isbn.mensajeInvalido);

      when(() => repo.buscarPorIsbn('9780306406157')).thenThrow(Exception('x'));
      await cubit.buscar('9780306406157');
      expect(cubit.state.error, const LibrosServicioFailure().mensaje);

      cubit.limpiar();
      expect(cubit.state, const BuscarLibroState());
      await cubit.close();
      await cubit.buscar('9780306406157');
      expect(cubit.state, const BuscarLibroState());
    });

    test('no busca dos veces al mismo tiempo', () async {
      when(() => repo.buscarPorIsbn(any())).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return calculo;
      });
      final BuscarLibroCubit cubit = BuscarLibroCubit(BuscarLibroPorIsbn(repo, red));
      final Future<void> primera = cubit.buscar('9780306406157');
      await cubit.buscar('9780306406157');
      await primera;
      verify(() => repo.buscarPorIsbn(any())).called(1);
      await cubit.close();
    });

    test('los mensajes de error son claros', () {
      expect(const LibroNoEncontradoFailure().mensaje, 'No encontramos ese libro. Puedes llenar los datos a mano.');
      expect(const IsbnInvalidoFailure().mensaje, Isbn.mensajeInvalido);
    });
  });
}
