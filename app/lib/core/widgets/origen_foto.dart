import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_theme.dart';

/// Sprint 10 · Permisos: de dónde sale una foto.
enum OrigenFoto { camara, galeria }

/// Keys de la hoja "Agregar foto".
class OrigenFotoKeys {
  OrigenFotoKeys._();

  static const Key camara = Key('origen_foto_camara');
  static const Key galeria = Key('origen_foto_galeria');
}

/// El estudiante no dio permiso de usar la cámara.
class PermisoCamaraDenegado implements Exception {
  const PermisoCamaraDenegado();

  static const String mensaje = 'Para tomar fotos, permite el acceso a la cámara en los ajustes del celular.';
}

/// Convierte el origen al del paquete image_picker.
ImageSource fuenteDe(OrigenFoto origen) => origen == OrigenFoto.camara ? ImageSource.camera : ImageSource.gallery;

/// Abre la cámara o la galería con image_picker. Si la cámara no tiene
/// permiso, Android lo pide (el permiso está declarado en el
/// AndroidManifest); si el estudiante lo niega se lanza
/// [PermisoCamaraDenegado].
Future<T> conPermisoDeCamara<T>(Future<T> Function() abrir) async {
  try {
    return await abrir();
  } on PlatformException catch (e) {
    if (e.code == 'camera_access_denied' || e.code == 'camera_access_restricted') {
      throw const PermisoCamaraDenegado();
    }
    rethrow;
  }
}

/// Hoja "Agregar foto": "Tomar foto" o "Elegir de la galería". Devuelve
/// `null` si el estudiante la cierra.
// TODO(diseño): hoja "Agregar foto" según Figma.
Future<OrigenFoto?> elegirOrigenFoto(BuildContext context) {
  return showModalBottomSheet<OrigenFoto>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColores.superficie,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: OrigenFotoKeys.camara,
            leading: const Icon(Icons.photo_camera_rounded, color: AppColores.primario),
            title: const Text('Tomar foto'),
            onTap: () => Navigator.of(ctx).pop(OrigenFoto.camara),
          ),
          ListTile(
            key: OrigenFotoKeys.galeria,
            leading: const Icon(Icons.photo_library_rounded, color: AppColores.primario),
            title: const Text('Elegir de la galería'),
            onTap: () => Navigator.of(ctx).pop(OrigenFoto.galeria),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
