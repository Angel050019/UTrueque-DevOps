import 'package:flutter_test/flutter_test.dart';
import 'package:utrueque/core/storage/almacen_sesion_seguro.dart';

/// Almacén de prueba (en el celular es el Keystore de Android).
class _AlmacenFalso implements AlmacenCifrado {
  final Map<String, String> datos = <String, String>{};
  bool fallaAlLeer = false;
  bool fallaAlBorrar = false;

  @override
  Future<String?> leer(String clave) async {
    if (fallaAlLeer) throw Exception('llave inválida');
    return datos[clave];
  }

  @override
  Future<void> escribir(String clave, String valor) async => datos[clave] = valor;

  @override
  Future<void> borrar(String clave) async {
    if (fallaAlBorrar) throw Exception('no se pudo');
    datos.remove(clave);
  }
}

/// Sprint 10 · SEGURIDAD: la sesión se guarda en el almacén cifrado.
void main() {
  late _AlmacenFalso almacen;
  late AlmacenSesionSeguro sesion;

  setUp(() async {
    almacen = _AlmacenFalso();
    sesion = AlmacenSesionSeguro(almacen);
    await sesion.initialize();
  });

  test('sin sesión guardada', () async {
    expect(await sesion.hasAccessToken(), isFalse);
    expect(await sesion.accessToken(), isNull);
  });

  test('guarda la sesión en el almacén cifrado y la lee', () async {
    await sesion.persistSession('{"access_token":"abc"}');

    expect(almacen.datos[AlmacenSesionSeguro.clave], '{"access_token":"abc"}');
    expect(await sesion.hasAccessToken(), isTrue);
    expect(await sesion.accessToken(), '{"access_token":"abc"}');
  });

  test('cerrar sesión la borra', () async {
    await sesion.persistSession('s');
    await sesion.removePersistedSession();
    expect(await sesion.hasAccessToken(), isFalse);
  });

  test('un valor vacío cuenta como sin sesión', () async {
    almacen.datos[AlmacenSesionSeguro.clave] = '';
    expect(await sesion.accessToken(), isNull);
  });

  test('si el almacén falla al leer, se borra y se pide iniciar sesión', () async {
    almacen.datos[AlmacenSesionSeguro.clave] = 's';
    almacen.fallaAlLeer = true;

    expect(await sesion.accessToken(), isNull);
    expect(almacen.datos, isEmpty);

    almacen.fallaAlBorrar = true;
    expect(await sesion.hasAccessToken(), isFalse);
  });

  test('sin almacén usa el del sistema', () {
    expect(AlmacenSesionSeguro(), isA<AlmacenSesionSeguro>());
  });
}
