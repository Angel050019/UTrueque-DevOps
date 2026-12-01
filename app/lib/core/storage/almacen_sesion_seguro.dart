import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Lo mínimo que se necesita de un almacén cifrado (para poder probarlo
/// sin un celular).
abstract class AlmacenCifrado {
  Future<String?> leer(String clave);
  Future<void> escribir(String clave, String valor);
  Future<void> borrar(String clave);
}

/// Almacén cifrado del sistema: en Android usa el Keystore (AES) y en
/// iPhone el Keychain.
class AlmacenCifradoDelSistema implements AlmacenCifrado {
  AlmacenCifradoDelSistema([FlutterSecureStorage? almacen]) : _almacen = almacen ?? const FlutterSecureStorage();

  final FlutterSecureStorage _almacen;

  @override
  Future<String?> leer(String clave) => _almacen.read(key: clave);

  @override
  Future<void> escribir(String clave, String valor) => _almacen.write(key: clave, value: valor);

  @override
  Future<void> borrar(String clave) => _almacen.delete(key: clave);
}

/// Sprint 10 · SEGURIDAD (cierra la vulnerabilidad V3 del Sprint 3): la
/// sesión de Supabase (token de acceso y de renovación) se guarda CIFRADA,
/// no en texto plano. Además, el AndroidManifest apaga el respaldo
/// automático (`allowBackup="false"`) para que no salga del celular.
class AlmacenSesionSeguro extends LocalStorage {
  AlmacenSesionSeguro([AlmacenCifrado? almacen]) : _almacen = almacen ?? AlmacenCifradoDelSistema();

  /// Nombre con el que se guarda la sesión.
  static const String clave = 'utrueque.sesion';

  final AlmacenCifrado _almacen;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async => (await _leer()) != null;

  @override
  Future<String?> accessToken() => _leer();

  @override
  Future<void> persistSession(String persistSessionString) => _almacen.escribir(clave, persistSessionString);

  @override
  Future<void> removePersistedSession() => _almacen.borrar(clave);

  /// Si el almacén falla (por ejemplo, se cambió el bloqueo del celular y
  /// la llave ya no sirve), se borra y se pide iniciar sesión otra vez.
  Future<String?> _leer() async {
    try {
      final String? valor = await _almacen.leer(clave);
      return valor == null || valor.isEmpty ? null : valor;
    } on Exception {
      try {
        await _almacen.borrar(clave);
      } on Exception {
        // Si tampoco se puede borrar, basta con pedir iniciar sesión.
      }
      return null;
    }
  }
}
