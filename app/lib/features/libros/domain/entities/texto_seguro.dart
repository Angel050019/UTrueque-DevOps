import '../../../../core/utils/caracteres_permitidos.dart';

/// SEGURIDAD (Sprint 10): el texto que llega de una API de terceros no se
/// confía. Antes de ponerlo en un campo se deja solo con los caracteres
/// permitidos del Sprint 6 y con el largo máximo del campo.
class TextoSeguro {
  TextoSeguro._();

  /// Signos comunes que se cambian por uno permitido en vez de borrarse.
  static const Map<String, String> _reemplazos = <String, String>{
    '&': 'y',
    ';': ',',
    '–': '-',
    '—': '-',
    '’': '',
    '‘': '',
    '“': '',
    '”': '',
    '"': '',
    "'": '',
    '[': '(',
    ']': ')',
    '…': '...',
  };

  static String _limpiar(String texto, RegExp permitido, {required bool lineas}) {
    final StringBuffer b = StringBuffer();
    for (final String c in texto.split('')) {
      final String r = _reemplazos[c] ?? c;
      for (final String d in r.split('')) {
        if (permitido.hasMatch(d)) b.write(d);
      }
    }
    final List<String> renglones = b
        .toString()
        .split('\n')
        .map((l) => l.replaceAll(RegExp(' {2,}'), ' ').trim())
        .toList();
    return (lineas ? renglones.join('\n') : renglones.join(' ')).trim();
  }

  static String _cortar(String texto, int maximo) =>
      texto.length <= maximo ? texto : texto.substring(0, maximo).trimRight();

  /// Para el título: sin saltos de línea.
  static String paraTitulo(String texto, {required int maximo}) =>
      _cortar(_limpiar(texto.replaceAll('\n', ' '), CaracteresPermitidos.caracterTitulo, lineas: false), maximo);

  /// Para la descripción: con saltos de línea.
  static String paraDescripcion(String texto, {required int maximo}) =>
      _cortar(_limpiar(texto, CaracteresPermitidos.caracterDescripcion, lineas: true), maximo);
}
