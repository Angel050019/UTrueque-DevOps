import 'package:equatable/equatable.dart';

/// HU-10: una notificación que se le muestra al estudiante.
class Aviso extends Equatable {
  const Aviso({required this.conversacionId, required this.titulo, required this.cuerpo});

  final String conversacionId;
  final String titulo;
  final String cuerpo;

  /// Mismo número para la misma conversación: una notificación nueva
  /// reemplaza a la anterior de ese chat en vez de amontonarse.
  int get id => conversacionId.hashCode & 0x7fffffff;

  @override
  List<Object?> get props => [conversacionId, titulo, cuerpo];
}

/// HU-10: decide si un mensaje nuevo (llegado por tiempo real) merece una
/// notificación y con qué texto.
///
/// No se avisa:
/// - de los mensajes que yo mismo envié,
/// - del chat que tengo abierto (ya lo estoy viendo),
/// - si no hay sesión.
class DecidirAviso {
  const DecidirAviso();

  /// Largo máximo del texto del mensaje en la notificación.
  static const int largoMaximo = 120;

  Aviso? desde(Map<String, dynamic> registro, {required String? miId, required String? chatAbierto}) {
    final Object? conversacion = registro['conversacion_id'];
    final Object? autor = registro['autor_id'];
    if (miId == null || conversacion is! String || autor is! String) return null;
    if (autor == miId || conversacion == chatAbierto) return null;
    final Object? tipo = registro['tipo'];
    switch (tipo) {
      case 'propuesta':
        return Aviso(
          conversacionId: conversacion,
          titulo: 'Propuesta de punto de encuentro',
          cuerpo: 'Te propusieron un lugar y una hora para verse. Ábrelo para responder.',
        );
      case 'aceptado':
        return Aviso(
          conversacionId: conversacion,
          titulo: 'Punto de encuentro confirmado',
          cuerpo: 'Aceptaron tu propuesta. Revisa el lugar y la hora en el chat.',
        );
      case 'rechazado':
        return Aviso(
          conversacionId: conversacion,
          titulo: 'Propuesta rechazada',
          cuerpo: 'Rechazaron el punto de encuentro. Pueden proponer otro.',
        );
      case 'cancelado':
        return Aviso(
          conversacionId: conversacion,
          titulo: 'Encuentro cancelado',
          cuerpo: 'Se canceló el punto de encuentro. Pueden proponer otro.',
        );
    }
    final Object? texto = registro['texto'];
    if (texto is! String || texto.trim().isEmpty) return null;
    final String limpio = texto.trim().replaceAll(RegExp(r'\s+'), ' ');
    return Aviso(
      conversacionId: conversacion,
      titulo: 'Nuevo mensaje en UTrueque',
      cuerpo: limpio.length <= largoMaximo ? limpio : '${limpio.substring(0, largoMaximo - 3)}...',
    );
  }
}
