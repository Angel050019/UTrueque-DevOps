import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../animaciones/animaciones.dart';

/// Paleta de UTrueque, tomada del logo (azul marino + menta).
/// ÚNICO lugar donde se definen colores: si el diseño cambia, se cambia
/// aquí y toda la app se actualiza. Los nombres coinciden con las
/// variables de Figma (colección "UTrueque · Colores").
class AppColores {
  AppColores._();

  static const Color primario = Color(0xFF033B56);
  static const Color primarioOscuro = Color(0xFF022A3E);
  static const Color primarioSuave = Color(0xFFE2EDF2);
  static const Color acento = Color(0xFF96FCCA);
  static const Color acentoSuave = Color(0xFFE7FEF3);
  static const Color fondo = Color(0xFFF5F8FA);
  static const Color superficie = Color(0xFFFFFFFF);
  static const Color texto = Color(0xFF0B2533);
  static const Color textoSecundario = Color(0xFF5A6B76);
  static const Color sobrePrimario = Color(0xFFFFFFFF);
  static const Color borde = Color(0xFFD6E0E6);
  static const Color error = Color(0xFFC62828);
  static const Color errorSuave = Color(0xFFFDECEC);

  /// HU-09: estrellas de la reputación.
  static const Color estrella = Color(0xFFF2B01E);
  static const Color estrellaSuave = Color(0xFFFFF4D6);

  /// Auditoría de accesibilidad: borde de los campos con contraste 3.3:1
  /// sobre blanco (el mínimo para el contorno de un control es 3:1; el
  /// borde anterior, D6E0E6, tenía 1.3:1 y el campo casi no se veía).
  static const Color bordeCampo = Color(0xFF7F909C);

  /// Versión final: rojo oscuro de los avisos de error (blanco encima: 9.0:1).
  static const Color errorOscuro = Color(0xFF8E1C1C);

  /// Auditoría: verde de "confirmado" con 5.4:1 sobre blanco (antes 4.4:1).
  static const Color exito = Color(0xFF18794A);

  /// Rediseño: azul un poco más claro para los degradados de la marca.
  static const Color primarioClaro = Color(0xFF0B5378);

  /// Rediseño: degradado de la marca (botón principal, encabezados).
  static const LinearGradient degradado = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[primarioClaro, primario],
  );
}

/// Rediseño: sombras suaves con el azul de la marca, en lugar de bordes
/// duros. Dan profundidad a tarjetas y botones.
class AppSombras {
  AppSombras._();

  static const List<BoxShadow> tarjeta = <BoxShadow>[
    BoxShadow(color: Color(0x0F033B56), blurRadius: 16, offset: Offset(0, 6)),
    BoxShadow(color: Color(0x08033B56), blurRadius: 3, offset: Offset(0, 1)),
  ];

  static const List<BoxShadow> boton = <BoxShadow>[
    BoxShadow(color: Color(0x33033B56), blurRadius: 14, offset: Offset(0, 6)),
  ];

  /// Barra de acciones fija abajo (sombra hacia arriba).
  static const List<BoxShadow> barraInferior = <BoxShadow>[
    BoxShadow(color: Color(0x14033B56), blurRadius: 18, offset: Offset(0, -4)),
  ];
}

/// Estilos de texto: Poppins para títulos y botones, Inter para el resto.
class AppTexto {
  AppTexto._();

  static TextStyle titulo({double size = 28, Color color = AppColores.texto}) =>
      GoogleFonts.poppins(fontSize: size, fontWeight: FontWeight.w700, color: color);

  static TextStyle subtitulo({double size = 16, Color color = AppColores.texto}) =>
      GoogleFonts.poppins(fontSize: size, fontWeight: FontWeight.w600, color: color);

  static TextStyle cuerpo({
    double size = 15,
    Color color = AppColores.textoSecundario,
    FontWeight peso = FontWeight.w400,
  }) =>
      GoogleFonts.inter(fontSize: size, fontWeight: peso, color: color, height: 1.4);

  static TextStyle etiqueta({Color color = AppColores.textoSecundario}) =>
      GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: color);
}

/// Medidas compartidas para que todas las pantallas se vean iguales.
class AppMedidas {
  AppMedidas._();

  static const double margen = 24;
  static const double radioCampo = 12;
  static const double radioBoton = 14;
  static const double radioTarjeta = 16;
  static const double altoBoton = 52;
}

/// Tema base de la aplicación (Material 3).
class AppTheme {
  AppTheme._();

  static ThemeData get claro {
    final ColorScheme esquema = ColorScheme.fromSeed(
      seedColor: AppColores.primario,
      primary: AppColores.primario,
      onPrimary: AppColores.sobrePrimario,
      secondary: AppColores.acento,
      onSecondary: AppColores.primario,
      error: AppColores.error,
      surface: AppColores.superficie,
      onSurface: AppColores.texto,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      scaffoldBackgroundColor: AppColores.fondo,
      textTheme: GoogleFonts.interTextTheme().apply(
        bodyColor: AppColores.texto,
        displayColor: AppColores.texto,
      ),
      // Rediseño: todas las pantallas entran deslizándose y apareciendo.
      // En iPhone se conserva la del sistema (permite regresar deslizando).
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: TransicionUTrueque(),
          TargetPlatform.fuchsia: TransicionUTrueque(),
          TargetPlatform.linux: TransicionUTrueque(),
          TargetPlatform.windows: TransicionUTrueque(),
          TargetPlatform.macOS: TransicionUTrueque(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
