/// Reglas del ISBN (el número que viene en la contraportada de un libro).
class Isbn {
  Isbn._();

  static const String mensajeInvalido = 'Escribe un ISBN válido de 10 o 13 dígitos (viene en la contraportada).';

  /// Quita espacios y guiones: "978-607-32-4583-4" → "9786073245834".
  static String limpiar(String texto) => texto.replaceAll(RegExp(r'[\s\-]'), '').toUpperCase();

  /// ¿Es un ISBN-10 o ISBN-13 con su dígito verificador correcto?
  static bool esValido(String texto) {
    final String isbn = limpiar(texto);
    if (RegExp(r'^\d{13}$').hasMatch(isbn)) return _valido13(isbn);
    if (RegExp(r'^\d{9}[\dX]$').hasMatch(isbn)) return _valido10(isbn);
    return false;
  }

  static bool _valido13(String isbn) {
    int suma = 0;
    for (int i = 0; i < 13; i++) {
      final int d = int.parse(isbn[i]);
      suma += i.isEven ? d : d * 3;
    }
    return suma % 10 == 0;
  }

  static bool _valido10(String isbn) {
    int suma = 0;
    for (int i = 0; i < 10; i++) {
      final int d = isbn[i] == 'X' ? 10 : int.parse(isbn[i]);
      suma += d * (10 - i);
    }
    return suma % 11 == 0;
  }
}
