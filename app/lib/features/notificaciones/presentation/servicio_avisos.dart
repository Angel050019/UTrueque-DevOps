import 'dart:async';

import '../../chat/data/datasources/mensajes_tiempo_real.dart';
import '../data/notificaciones_sistema.dart';
import '../domain/aviso.dart';

/// HU-10 · Notificaciones con la app abierta o en segundo plano.
///
/// Patrón Observer (el mismo de HU-07): mientras hay sesión, escucha por
/// tiempo real los mensajes nuevos de MIS conversaciones (Realtime respeta
/// RLS) y muestra una notificación del sistema, salvo los que yo envié o
/// los del chat que tengo abierto.
class ServicioAvisos {
  ServicioAvisos(this._tiempoReal, this._notificaciones, {DecidirAviso decidir = const DecidirAviso()})
      : _decidir = decidir;

  final MensajesEnTiempoReal _tiempoReal;
  final NotificacionesSistema _notificaciones;
  final DecidirAviso _decidir;

  StreamSubscription<EventoTiempoReal>? _suscripcion;
  String? _miId;
  bool _permisoPedido = false;

  /// La conversación que el estudiante está viendo (la pone ChatPage).
  static String? chatAbierto;

  String? get usuarioActivo => _miId;

  /// Una vez, al abrir la app.
  Future<void> preparar() => _notificaciones.inicializar();

  /// Empieza a escuchar para el estudiante [miId]. Si ya escuchaba para él,
  /// no hace nada.
  Future<void> iniciar(String miId) async {
    if (_miId == miId && _suscripcion != null) return;
    await detener();
    _miId = miId;
    if (!_permisoPedido) {
      _permisoPedido = true;
      await _notificaciones.pedirPermiso();
    }
    _suscripcion = _tiempoReal.eventos().listen(_alLlegar, onError: (Object _) {});
  }

  /// Al cerrar sesión.
  Future<void> detener() async {
    final StreamSubscription<EventoTiempoReal>? s = _suscripcion;
    _suscripcion = null;
    _miId = null;
    await s?.cancel();
  }

  Future<void> _alLlegar(EventoTiempoReal evento) async {
    final Map<String, dynamic>? registro = evento.registro;
    if (registro == null) return;
    final Aviso? aviso = _decidir.desde(registro, miId: _miId, chatAbierto: chatAbierto);
    if (aviso == null) return;
    await _notificaciones.mostrar(aviso.id, aviso.titulo, aviso.cuerpo);
  }
}
