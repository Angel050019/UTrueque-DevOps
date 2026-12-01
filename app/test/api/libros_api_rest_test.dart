// Pruebas del API REST de terceros con el patrón AAA (Sprint 10): CP-89 a
// CP-94. Buscar un libro por ISBN en Google Books y, de respaldo, en Open
// Library.
//
// Se ejercita la cadena REAL:
//
//   BuscarLibroPorIsbn -> LibrosRepositoryImpl -> GoogleBooksFuente / OpenLibraryFuente
//                      -> http.Client -> HTTP
//
// y solo se sustituye la red por un servidor simulado (MockClient).

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:utrueque/core/errors/failures.dart';
import 'package:utrueque/core/network/network_info.dart';
import 'package:utrueque/features/libros/data/fuentes/fuentes_libros.dart';
import 'package:utrueque/features/libros/data/repositories/libros_repository_impl.dart';
import 'package:utrueque/features/libros/domain/entities/libro.dart';
import 'package:utrueque/features/libros/domain/errors/libros_failures.dart';
import 'package:utrueque/features/libros/domain/usecases/buscar_libro_por_isbn.dart';

const String _isbn = '9780306406157';

class _Red implements NetworkInfo {
  _Red(this.conectado);

  final bool conectado;

  @override
  Future<bool> get estaConectado async => conectado;
}

http.Response _json(int codigo, Object? cuerpo) => http.Response.bytes(
      utf8.encode(jsonEncode(cuerpo)),
      codigo,
      headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
    );

Map<String, dynamic> _google({String titulo = 'Cálculo', String? thumbnail = 'http://books.google.com/portada.jpg'}) =>
    <String, dynamic>{
      'totalItems': 1,
      'items': <Object>[
        <String, dynamic>{
          'volumeInfo': <String, dynamic>{
            'title': titulo,
            'subtitle': 'Trascendentes tempranas',
            'authors': <String>['James Stewart'],
            'publisher': 'Cengage Learning',
            'publishedDate': '2012-05-01',
            'pageCount': 1100,
            if (thumbnail != null) 'imageLinks': <String, dynamic>{'thumbnail': thumbnail},
          },
        },
      ],
    };

Map<String, dynamic> _openLibrary() => <String, dynamic>{
      'ISBN:$_isbn': <String, dynamic>{
        'title': 'Física universitaria',
        'authors': <Object>[
          <String, dynamic>{'name': 'Hugh D. Young'},
          <String, dynamic>{'name': 'Roger A. Freedman'},
        ],
        'publishers': <Object>[<String, dynamic>{'name': 'Pearson'}],
        'publish_date': 'May 2013',
        'number_of_pages': 760,
        'cover': <String, dynamic>{'medium': 'https://covers.openlibrary.org/b/id/1-M.jpg'},
      },
    };

void main() {
  late List<http.Request> peticiones;
  late http.Response Function(http.Request) google;
  late http.Response Function(http.Request) openLibrary;
  late BuscarLibroPorIsbn buscar;

  setUp(() {
    peticiones = <http.Request>[];
    google = (_) => _json(200, <String, dynamic>{'totalItems': 0});
    openLibrary = (_) => _json(200, <String, dynamic>{});
    final MockClient cliente = MockClient((http.Request p) async {
      peticiones.add(p);
      return p.url.host == 'www.googleapis.com' ? google(p) : openLibrary(p);
    });
    buscar = BuscarLibroPorIsbn(
      LibrosRepositoryImpl(<FuenteLibros>[
        GoogleBooksFuente(cliente, tiempoLimite: const Duration(milliseconds: 200)),
        OpenLibraryFuente(cliente, tiempoLimite: const Duration(milliseconds: 200)),
      ]),
      _Red(true),
    );
  });

  group('API REST de libros (Sprint 10) — patrón AAA', () {
    test(
        'CP-89: Google Books — GET https://www.googleapis.com/books/v1/volumes?q=isbn:… → 200; '
        'solo se manda el ISBN y la portada se pide por HTTPS', () async {
      // ARRANGE
      google = (_) => _json(200, _google());

      // ACT
      final Libro libro = await buscar('978-0-306-40615-7');

      // ASSERT
      expect(libro.titulo, 'Cálculo: Trascendentes tempranas');
      expect(libro.autoresTexto, 'James Stewart');
      expect(libro.editorial, 'Cengage Learning');
      expect(libro.anio, '2012');
      expect(libro.paginas, 1100);
      expect(libro.portadaUrl, 'https://books.google.com/portada.jpg');
      expect(libro.fuente, 'Google Books');
      final http.Request p = peticiones.single;
      expect(p.method, 'GET');
      expect(p.url.scheme, 'https');
      expect(p.url.path, '/books/v1/volumes');
      expect(p.url.queryParameters['q'], 'isbn:$_isbn');
      // SEGURIDAD: ni token de sesión ni datos del estudiante.
      expect(p.headers.keys.map((k) => k.toLowerCase()), isNot(contains('authorization')));
    });

    test('CP-90: Google no lo tiene → se pregunta a Open Library (respaldo) → 200', () async {
      // ARRANGE
      openLibrary = (_) => _json(200, _openLibrary());

      // ACT
      final Libro libro = await buscar(_isbn);

      // ASSERT
      expect(libro.fuente, 'Open Library');
      expect(libro.titulo, 'Física universitaria');
      expect(libro.autoresTexto, 'Hugh D. Young y Roger A. Freedman');
      expect(libro.editorial, 'Pearson');
      expect(libro.anio, '2013');
      expect(peticiones.map((p) => p.url.host), ['www.googleapis.com', 'openlibrary.org']);
      expect(peticiones.last.url.queryParameters, <String, String>{
        'bibkeys': 'ISBN:$_isbn',
        'format': 'json',
        'jscmd': 'data',
      });
    });

    test('CP-91: ninguna lo conoce (200 vacío y 404) → "No encontramos ese libro."', () async {
      // ARRANGE
      openLibrary = (_) => _json(404, <String, dynamic>{});

      // ACT + ASSERT
      await expectLater(buscar(_isbn), throwsA(isA<LibroNoEncontradoFailure>()));
      expect(peticiones, hasLength(2));
    });

    test(
        'CP-92: Google falla (500, error de red o tarda demasiado) → Open Library; si las dos fallan → '
        'mensaje genérico', () async {
      // ARRANGE: Google 500, Open Library responde
      google = (_) => _json(500, <String, dynamic>{'error': 'backend 10.0.0.8'});
      openLibrary = (_) => _json(200, _openLibrary());

      // ACT + ASSERT
      expect((await buscar(_isbn)).fuente, 'Open Library');

      // ARRANGE: las dos fallan (error de red y JSON roto)
      google = (_) => throw http.ClientException('sin red');
      openLibrary = (_) => http.Response('<html>no es JSON</html>', 200);

      // ACT + ASSERT
      await expectLater(
        buscar(_isbn),
        throwsA(isA<LibrosServicioFailure>()
            .having((f) => f.mensaje, 'mensaje', 'No pudimos consultar el catálogo de libros. Inténtalo de nuevo.')
            .having((f) => f.mensaje, 'sin detalles', isNot(contains('10.0.0.8')))),
      );

      // ARRANGE: Google tarda más del tiempo límite y Open Library 503
      google = (_) => throw TimeoutException('lento');
      openLibrary = (_) => _json(503, null);
      await expectLater(buscar(_isbn), throwsA(isA<LibrosServicioFailure>()));
    });

    test(
        'CP-93 (SEGURIDAD): el texto de terceros se limpia antes de usarlo y solo se aceptan portadas '
        'HTTPS', () async {
      // ARRANGE
      google = (_) => _json(200, _google(titulo: 'Cálculo <script>alert(1)</script>; "tomo 1"', thumbnail: 'javascript:alert(1)'));

      // ACT
      final Libro libro = await buscar(_isbn);

      // ASSERT
      expect(libro.portadaUrl, isNull);
      expect(libro.tituloParaPublicacion, isNot(contains('<')));
      expect(libro.tituloParaPublicacion, isNot(contains(';')));
      expect(libro.tituloParaPublicacion, isNot(contains('"')));
      expect(libro.descripcionParaPublicacion, contains('ISBN: $_isbn'));
    });

    test('CP-94: ISBN inválido o sin conexión → no se hace ninguna petición', () async {
      // ACT + ASSERT
      await expectLater(buscar('978-0-306-40615-8'), throwsA(isA<IsbnInvalidoFailure>()));
      await expectLater(buscar('abc'), throwsA(isA<IsbnInvalidoFailure>()));
      final BuscarLibroPorIsbn sinRed = BuscarLibroPorIsbn(
        LibrosRepositoryImpl(<FuenteLibros>[GoogleBooksFuente(MockClient((p) async {
          peticiones.add(p);
          return _json(200, _google());
        }))]),
        _Red(false),
      );
      await expectLater(sinRed(_isbn), throwsA(isA<SinConexionFailure>()));
      expect(peticiones, isEmpty);
    });
  });

  group('Adaptadores con respuestas raras', () {
    test('Google: sin título, item raro o JSON que no es objeto → no encontrado', () {
      final GoogleBooksFuente g = GoogleBooksFuente(MockClient((_) async => _json(200, null)));
      expect(g.adaptar(<String, dynamic>{'items': <Object>[<String, dynamic>{'volumeInfo': <String, dynamic>{}}]}, _isbn), isNull);
      expect(g.adaptar(<String, dynamic>{'items': <Object>['x']}, _isbn), isNull);
      expect(g.adaptar(<String, dynamic>{'items': <Object>[<String, dynamic>{'volumeInfo': 3}]}, _isbn), isNull);
      expect(g.adaptar(<Object>[], _isbn), isNull);
      expect(g.adaptar(<String, dynamic>{'items': <Object>[<String, dynamic>{'volumeInfo': <String, dynamic>{'title': '  T  '}}]}, _isbn),
          const Libro(isbn: _isbn, titulo: 'T', fuente: 'Google Books'));
    });

    test('Open Library: sin título u objeto raro → no encontrado', () {
      final OpenLibraryFuente o = OpenLibraryFuente(MockClient((_) async => _json(200, null)));
      expect(o.adaptar(<String, dynamic>{'ISBN:$_isbn': <String, dynamic>{'title': ''}}, _isbn), isNull);
      expect(o.adaptar(<String, dynamic>{'ISBN:$_isbn': 'x'}, _isbn), isNull);
      expect(o.adaptar('x', _isbn), isNull);
      expect(
        o.adaptar(<String, dynamic>{'ISBN:$_isbn': <String, dynamic>{'title': 'T', 'subtitle': 'S', 'authors': <Object>['x', 3]}}, _isbn),
        const Libro(isbn: _isbn, titulo: 'T: S', fuente: 'Open Library'),
      );
    });

    test('utilidades: texto, año y portada', () {
      expect(FuenteLibros.texto(3), isNull);
      expect(FuenteLibros.texto('  '), isNull);
      expect(FuenteLibros.anio('sin fecha'), isNull);
      expect(FuenteLibros.anio(null), isNull);
      expect(FuenteLibros.portadaSegura('ftp://x'), isNull);
      expect(FuenteLibros.portadaSegura('https://x/y.jpg'), 'https://x/y.jpg');
    });
  });
}
