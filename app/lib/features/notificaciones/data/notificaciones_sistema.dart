import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// HU-10: lo que la app necesita de las notificaciones del celular. Está
/// detrás de esta interfaz para poder probar sin un celular.
abstract class NotificacionesSistema {
  /// Prepara el canal de notificaciones (una vez al abrir la app).
  Future<void> inicializar();

  /// Pide el permiso de notificaciones (Android 13 o superior lo pide en
  /// pantalla). Regresa si quedó concedido.
  Future<bool> pedirPermiso();

  Future<void> mostrar(int id, String titulo, String cuerpo);
}

/// Notificaciones locales de Android con flutter_local_notifications.
/// En Chrome no hace nada (el paquete no funciona en web).
class NotificacionesLocales implements NotificacionesSistema {
  NotificacionesLocales({FlutterLocalNotificationsPlugin? plugin, this.alTocar})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  /// Versión final: qué hacer cuando el estudiante toca la notificación
  /// (abrir sus mensajes).
  final VoidCallback? alTocar;

  /// Ícono pequeño de la barra de estado: "UT" en blanco (Android exige un
  /// ícono de una sola tinta; con el ícono a color se veía un cuadro gris).
  static const String iconoPequeno = '@drawable/ic_notificacion';

  /// Azul de la marca para el ícono y el nombre de la app en la notificación.
  static const Color colorMarca = Color(0xFF033B56);
  bool _lista = false;

  static const String canalId = 'utrueque_mensajes';
  static const String canalNombre = 'Mensajes y encuentros';

  bool get _soportado => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> inicializar() async {
    if (!_soportado || _lista) return;
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings(iconoPequeno)),
      onDidReceiveNotificationResponse: (_) => alTocar?.call(),
    );
    _lista = true;
  }

  @override
  Future<bool> pedirPermiso() async {
    if (!_soportado) return false;
    final AndroidFlutterLocalNotificationsPlugin? android =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> mostrar(int id, String titulo, String cuerpo) async {
    if (!_soportado || !_lista) return;
    await _plugin.show(
      id: id,
      title: titulo,
      body: cuerpo,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          canalId,
          canalNombre,
          channelDescription: 'Avisos de mensajes nuevos y del punto de encuentro',
          importance: Importance.high,
          priority: Priority.high,
          icon: iconoPequeno,
          color: colorMarca,
          category: AndroidNotificationCategory.message,
          // El mensaje completo al expandir la notificación.
          styleInformation: BigTextStyleInformation(cuerpo),
        ),
      ),
    );
  }
}
