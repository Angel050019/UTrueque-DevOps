import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/entities/libro.dart';
import '../../domain/errors/libros_failures.dart';

/// Sprint 10 · **Patrón Adapter**: cada API de libros responde con un
/// formato distinto. Cada fuente "adapta" su respuesta al mismo [Libro], así
/// el repositorio las usa igual y se puede agregar otra sin tocar la app.
///
/// SEGURIDAD: solo se manda el ISBN (ningún dato del estudiante), siempre
/// por HTTPS, con tiempo límite, y la respuesta se valida antes de usarla.
abstract class FuenteLibros {
  FuenteLibros(this.cliente, {this.tiempoLimite = const Duration(seconds: 8)});

  final http.Client cliente;
  final Duration tiempoLimite;

  /// Nombre para dar el crédito en pantalla.
  String get nombre;

  /// La dirección que se consulta para [isbn].
  Uri direccion(String isbn);

  /// Convierte la respuesta JSON en un [Libro], o `null` si no lo encontró.
  Libro? adaptar(Object? json, String isbn);

  /// Consulta la API. Lanza [LibrosServicioFailure] si no responde bien.
  Future<Libro?> buscar(String isbn) async {
    final http.Response r;
    try {
      r = await cliente.get(direccion(isbn), headers: const {'Accept': 'application/json'}).timeout(tiempoLimite);
    } on TimeoutException {
      throw const LibrosServicioFailure();
    } on Exception {
      throw const LibrosServicioFailure();
    }
    if (r.statusCode == 404) return null;
    if (r.statusCode != 200) throw const LibrosServicioFailure();
    try {
      return adaptar(jsonDecode(utf8.decode(r.bodyBytes)), isbn);
    } on FormatException {
      throw const LibrosServicioFailure();
    } on TypeError {
      throw const LibrosServicioFailure();
    }
  }

  /// Texto no vacío o `null`.
  static String? texto(Object? valor) {
    if (valor is! String) return null;
    final String t = valor.trim();
    return t.isEmpty ? null : t;
  }

  /// Solo direcciones HTTPS (Google a veces manda http://; se cambia).
  static String? portadaSegura(Object? valor) {
    final String? url = texto(valor);
    if (url == null) return null;
    final String segura = url.startsWith('http://') ? 'https://${url.substring(7)}' : url;
    return segura.startsWith('https://') ? segura : null;
  }

  /// "2016-05-01" o "May 2016" → "2016".
  static String? anio(Object? valor) {
    final String? t = texto(valor);
    if (t == null) return null;
    return RegExp(r'\d{4}').firstMatch(t)?.group(0);
  }
}

/// Google Books: `GET https://www.googleapis.com/books/v1/volumes?q=isbn:<isbn>`.
/// No pide llave para pocas consultas al día.
class GoogleBooksFuente extends FuenteLibros {
  GoogleBooksFuente(super.cliente, {super.tiempoLimite});

  @override
  String get nombre => 'Google Books';

  @override
  Uri direccion(String isbn) => Uri.https('www.googleapis.com', '/books/v1/volumes', <String, String>{
        'q': 'isbn:$isbn',
        'maxResults': '1',
        'fields': 'totalItems,items(volumeInfo(title,subtitle,authors,publisher,publishedDate,pageCount,imageLinks))',
      });

  @override
  Libro? adaptar(Object? json, String isbn) {
    if (json is! Map<String, dynamic>) return null;
    final Object? items = json['items'];
    if (items is! List || items.isEmpty) return null;
    final Object? primero = items.first;
    if (primero is! Map<String, dynamic>) return null;
    final Object? info = primero['volumeInfo'];
    if (info is! Map<String, dynamic>) return null;
    final String? titulo = FuenteLibros.texto(info['title']);
    if (titulo == null) return null;
    final String? subtitulo = FuenteLibros.texto(info['subtitle']);
    final Object? autores = info['authors'];
    final Object? imagenes = info['imageLinks'];
    final Object? paginas = info['pageCount'];
    return Libro(
      isbn: isbn,
      titulo: subtitulo == null ? titulo : '$titulo: $subtitulo',
      autores: autores is List ? autores.map(FuenteLibros.texto).whereType<String>().toList() : const <String>[],
      editorial: FuenteLibros.texto(info['publisher']),
      anio: FuenteLibros.anio(info['publishedDate']),
      paginas: paginas is int && paginas > 0 ? paginas : null,
      portadaUrl: imagenes is Map<String, dynamic> ? FuenteLibros.portadaSegura(imagenes['thumbnail']) : null,
      fuente: nombre,
    );
  }
}

/// Open Library (respaldo):
/// `GET https://openlibrary.org/api/books?bibkeys=ISBN:<isbn>&format=json&jscmd=data`.
class OpenLibraryFuente extends FuenteLibros {
  OpenLibraryFuente(super.cliente, {super.tiempoLimite});

  @override
  String get nombre => 'Open Library';

  @override
  Uri direccion(String isbn) => Uri.https('openlibrary.org', '/api/books', <String, String>{
        'bibkeys': 'ISBN:$isbn',
        'format': 'json',
        'jscmd': 'data',
      });

  @override
  Libro? adaptar(Object? json, String isbn) {
    if (json is! Map<String, dynamic>) return null;
    final Object? datos = json['ISBN:$isbn'];
    if (datos is! Map<String, dynamic>) return null;
    final String? titulo = FuenteLibros.texto(datos['title']);
    if (titulo == null) return null;
    final String? subtitulo = FuenteLibros.texto(datos['subtitle']);
    final Object? autores = datos['authors'];
    final Object? editoriales = datos['publishers'];
    final Object? portada = datos['cover'];
    final Object? paginas = datos['number_of_pages'];
    String? nombreDe(Object? x) => x is Map<String, dynamic> ? FuenteLibros.texto(x['name']) : null;
    return Libro(
      isbn: isbn,
      titulo: subtitulo == null ? titulo : '$titulo: $subtitulo',
      autores: autores is List ? autores.map(nombreDe).whereType<String>().toList() : const <String>[],
      editorial: editoriales is List && editoriales.isNotEmpty ? nombreDe(editoriales.first) : null,
      anio: FuenteLibros.anio(datos['publish_date']),
      paginas: paginas is int && paginas > 0 ? paginas : null,
      portadaUrl: portada is Map<String, dynamic> ? FuenteLibros.portadaSegura(portada['medium']) : null,
      fuente: nombre,
    );
  }
}
