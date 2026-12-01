import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:utrueque/features/chat/data/datasources/mensajes_tiempo_real.dart';
import 'package:utrueque/features/notificaciones/data/notificaciones_sistema.dart';
import 'package:utrueque/features/notificaciones/domain/aviso.dart';
import 'package:utrueque/features/notificaciones/presentation/servicio_avisos.dart';

/// Simula el WebSocket de Supabase Realtime.
class _TiempoRealFalso implements MensajesEnTiempoReal {
  final StreamController<EventoTiempoReal> controlador = StreamController<EventoTiempoReal>.broadcast();

  @override
  Stream<EventoTiempoReal> eventos() => controlador.stream;
}

/// Simula las notificaciones del celular y guarda lo que se mostró.
class _NotificacionesFalsas implements NotificacionesSistema {
  final List<String> mostradas = <String>[];
  int permisosPedidos = 0;
  bool inicializada = false;

  @override
  Future<void> inicializar() async {
    inicializada = true;
  }

  @override
  Future<bool> pedirPermiso() async {
    permisosPedidos++;
    return true;
  }

  @override
  Future<void> mostrar(int id, String titulo, String cuerpo) async => mostradas.add('$titulo|$cuerpo');
}

Map<String, dynamic> _mensaje({
  String autor = 'otro',
  String conversacion = 'c1',
  String? tipo,
  String texto = 'Hola, ¿sigue disponible?',
}) =>
    <String, dynamic>{
      'id': 'm1',
      'conversacion_id': conversacion,
      'autor_id': autor,
      'texto': texto,
      'tipo': tipo,
    };

void main() {
  const DecidirAviso decidir = DecidirAviso();

  group('DecidirAviso (HU-10)', () {
    test('CP-95: un mensaje de otro estudiante genera "Nuevo mensaje" con su texto', () {
      final Aviso? aviso = decidir.desde(_mensaje(), miId: 'yo', chatAbierto: null);

      expect(aviso, isNotNull);
      expect(aviso!.titulo, 'Nuevo mensaje en UTrueque');
      expect(aviso.cuerpo, 'Hola, ¿sigue disponible?');
      expect(aviso.conversacionId, 'c1');
    });

    test('CP-96: no se avisa de mis propios mensajes', () {
      expect(decidir.desde(_mensaje(autor: 'yo'), miId: 'yo', chatAbierto: null), isNull);
    });

    test('CP-97: no se avisa del chat que está abierto', () {
      expect(decidir.desde(_mensaje(), miId: 'yo', chatAbierto: 'c1'), isNull);
      expect(decidir.desde(_mensaje(conversacion: 'c2'), miId: 'yo', chatAbierto: 'c1'), isNotNull);
    });

    test('sin sesión o con datos incompletos no hay aviso', () {
      expect(decidir.desde(_mensaje(), miId: null, chatAbierto: null), isNull);
      expect(decidir.desde(<String, dynamic>{'texto': 'hola'}, miId: 'yo', chatAbierto: null), isNull);
      expect(decidir.desde(_mensaje(texto: '   '), miId: 'yo', chatAbierto: null), isNull);
    });

    test('CP-98: los mensajes del punto de encuentro tienen su propio título', () {
      String? titulo(String tipo) => decidir.desde(_mensaje(tipo: tipo), miId: 'yo', chatAbierto: null)?.titulo;

      expect(titulo('propuesta'), 'Propuesta de punto de encuentro');
      expect(titulo('aceptado'), 'Punto de encuentro confirmado');
      expect(titulo('rechazado'), 'Propuesta rechazada');
      expect(titulo('cancelado'), 'Encuentro cancelado');
      expect(titulo('texto'), 'Nuevo mensaje en UTrueque');
    });

    test('un mensaje largo se recorta y se juntan los espacios', () {
      final String largo = 'a ' * 200;
      final Aviso aviso = decidir.desde(_mensaje(texto: 'Hola\n\n  mundo'), miId: 'yo', chatAbierto: null)!;
      final Aviso recortado = decidir.desde(_mensaje(texto: largo), miId: 'yo', chatAbierto: null)!;

      expect(aviso.cuerpo, 'Hola mundo');
      expect(recortado.cuerpo.length, DecidirAviso.largoMaximo);
      expect(recortado.cuerpo.endsWith('...'), isTrue);
    });

    test('la misma conversación usa el mismo número de notificación', () {
      final Aviso a = decidir.desde(_mensaje(texto: 'uno'), miId: 'yo', chatAbierto: null)!;
      final Aviso b = decidir.desde(_mensaje(texto: 'dos'), miId: 'yo', chatAbierto: null)!;

      expect(a.id, b.id);
      expect(a.id, greaterThanOrEqualTo(0));
    });
  });

  group('ServicioAvisos (HU-10, patrón Observer)', () {
    late _TiempoRealFalso tiempoReal;
    late _NotificacionesFalsas notificaciones;
    late ServicioAvisos servicio;

    setUp(() {
      tiempoReal = _TiempoRealFalso();
      notificaciones = _NotificacionesFalsas();
      servicio = ServicioAvisos(tiempoReal, notificaciones);
      ServicioAvisos.chatAbierto = null;
    });

    tearDown(() async {
      await servicio.detener();
      ServicioAvisos.chatAbierto = null;
    });

    test('CP-99: con sesión, un mensaje nuevo muestra una notificación', () async {
      await servicio.preparar();
      await servicio.iniciar('yo');

      tiempoReal.controlador.add(const EventoTiempoReal.conectado());
      tiempoReal.controlador.add(EventoTiempoReal.registro(_mensaje()));
      tiempoReal.controlador.add(EventoTiempoReal.registro(_mensaje(autor: 'yo')));
      await pumpEventQueue();

      expect(notificaciones.inicializada, isTrue);
      expect(notificaciones.permisosPedidos, 1);
      expect(notificaciones.mostradas, <String>['Nuevo mensaje en UTrueque|Hola, ¿sigue disponible?']);
      expect(servicio.usuarioActivo, 'yo');
    });

    test('respeta el chat abierto', () async {
      await servicio.iniciar('yo');
      ServicioAvisos.chatAbierto = 'c1';

      tiempoReal.controlador.add(EventoTiempoReal.registro(_mensaje()));
      await pumpEventQueue();

      expect(notificaciones.mostradas, isEmpty);
    });

    test('CP-100: al cerrar sesión deja de avisar', () async {
      await servicio.iniciar('yo');
      await servicio.detener();

      tiempoReal.controlador.add(EventoTiempoReal.registro(_mensaje()));
      await pumpEventQueue();

      expect(notificaciones.mostradas, isEmpty);
      expect(servicio.usuarioActivo, isNull);
    });

    test('iniciar dos veces con el mismo estudiante no duplica avisos ni permisos', () async {
      await servicio.iniciar('yo');
      await servicio.iniciar('yo');

      tiempoReal.controlador.add(EventoTiempoReal.registro(_mensaje()));
      await pumpEventQueue();

      expect(notificaciones.mostradas, hasLength(1));
      expect(notificaciones.permisosPedidos, 1);
    });

    test('al cambiar de cuenta escucha para el nuevo estudiante', () async {
      await servicio.iniciar('yo');
      await servicio.iniciar('otro');

      tiempoReal.controlador.add(EventoTiempoReal.registro(_mensaje()));
      await pumpEventQueue();

      // El mensaje es de "otro", que ahora es el estudiante con sesión.
      expect(notificaciones.mostradas, isEmpty);
      expect(servicio.usuarioActivo, 'otro');
    });
  });
}
