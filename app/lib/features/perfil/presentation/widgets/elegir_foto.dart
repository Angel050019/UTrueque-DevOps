import 'package:image_picker/image_picker.dart';

import '../../../../core/widgets/origen_foto.dart';
import '../../domain/entities/foto_perfil.dart';

/// Abre la galería (o la cámara, Sprint 10) y devuelve la foto elegida en
/// bytes (funciona en Android, iOS y Chrome). Devuelve `null` si el usuario
/// cancela. La validación (JPG/PNG, 5 MB) la hace el Cubit, no esta función.
///
/// Lanza [PermisoCamaraDenegado] si el estudiante no da permiso de cámara.
Future<FotoPerfil?> elegirFotoDeGaleria({OrigenFoto origen = OrigenFoto.galeria}) async {
  final XFile? archivo = await conPermisoDeCamara(
    () => ImagePicker().pickImage(source: fuenteDe(origen), maxWidth: 1080, imageQuality: 85),
  );
  if (archivo == null) return null;
  return FotoPerfil(bytes: await archivo.readAsBytes(), nombreArchivo: archivo.name);
}
