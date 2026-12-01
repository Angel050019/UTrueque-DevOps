import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/constants/app_constants.dart';
import 'core/network/network_info.dart';
import 'core/routes/app_routes.dart';
import 'core/storage/almacen_sesion_seguro.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/datasources/auth_remote_datasource.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/domain/usecases/cerrar_sesion.dart';
import 'features/auth/domain/usecases/iniciar_sesion.dart';
import 'features/auth/domain/usecases/registrar_usuario.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/pages/confirmacion_registro_page.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/pages/registro_page.dart';
import 'features/auth/presentation/pages/splash_page.dart';
import 'features/chat/data/datasources/chat_remote_datasource.dart';
import 'features/chat/data/datasources/mensajes_tiempo_real.dart';
import 'features/chat/data/repositories/chat_repository_impl.dart';
import 'features/chat/domain/repositories/chat_repository.dart';
import 'features/chat/domain/usecases/enviar_mensaje.dart';
import 'features/chat/domain/usecases/escuchar_chat.dart';
import 'features/chat/domain/usecases/marcar_conversacion_leida.dart';
import 'features/chat/domain/usecases/obtener_conversaciones.dart';
import 'features/chat/domain/usecases/obtener_mensajes.dart';
import 'features/chat/domain/usecases/obtener_total_no_leidos.dart';
import 'features/chat/presentation/cubit/bandeja_cubit.dart';
import 'features/chat/presentation/cubit/chat_cubit.dart';
import 'features/chat/presentation/cubit/no_leidos_cubit.dart';
import 'features/chat/presentation/pages/bandeja_page.dart';
import 'features/chat/presentation/pages/chat_page.dart';
import 'features/encuentros/data/datasources/encuentros_remote_datasource.dart';
import 'features/encuentros/data/repositories/encuentros_repository_impl.dart';
import 'features/encuentros/domain/repositories/encuentros_repository.dart';
import 'features/encuentros/domain/usecases/enviar_solicitud_encuentro.dart';
import 'features/encuentros/domain/usecases/obtener_encuentros.dart';
import 'features/encuentros/presentation/cubit/encuentros_cubit.dart';
import 'features/feed/presentation/cubit/feed_cubit.dart';
import 'features/feed/presentation/pages/feed_page.dart';
import 'features/notificaciones/data/notificaciones_sistema.dart';
import 'features/notificaciones/presentation/servicio_avisos.dart';
import 'features/perfil/data/datasources/perfil_remote_datasource.dart';
import 'features/perfil/data/repositories/perfil_repository_impl.dart';
import 'features/perfil/domain/repositories/perfil_repository.dart';
import 'features/perfil/domain/usecases/actualizar_perfil.dart';
import 'features/perfil/domain/usecases/obtener_catalogo_academico.dart';
import 'features/perfil/domain/usecases/obtener_perfil.dart';
import 'features/perfil/presentation/cubit/perfil_cubit.dart';
import 'features/perfil/presentation/pages/completar_perfil_page.dart';
import 'features/perfil/presentation/pages/editar_perfil_page.dart';
import 'features/perfil/presentation/pages/mi_perfil_page.dart';
import 'features/publicaciones/data/datasources/publicacion_remote_datasource.dart';
import 'features/publicaciones/data/repositories/publicacion_repository_impl.dart';
import 'features/publicaciones/domain/entities/publicacion.dart';
import 'features/publicaciones/domain/repositories/publicacion_repository.dart';
import 'features/publicaciones/domain/usecases/buscar_publicaciones.dart';
import 'features/publicaciones/domain/usecases/crear_publicacion.dart';
import 'features/publicaciones/domain/usecases/editar_publicacion.dart';
import 'features/publicaciones/domain/usecases/obtener_categorias.dart';
import 'features/publicaciones/domain/usecases/obtener_detalle_publicacion.dart';
import 'features/publicaciones/domain/usecases/obtener_mis_publicaciones.dart';
import 'features/publicaciones/presentation/avisos_publicaciones.dart';
import 'features/publicaciones/presentation/cubit/detalle_publicacion_cubit.dart';
import 'features/publicaciones/presentation/cubit/mis_publicaciones_cubit.dart';
import 'features/publicaciones/presentation/cubit/publicacion_cubit.dart';
import 'features/publicaciones/presentation/pages/detalle_publicacion_page.dart';
import 'features/publicaciones/presentation/pages/mis_publicaciones_page.dart';
import 'features/libros/data/fuentes/fuentes_libros.dart';
import 'features/libros/data/repositories/libros_repository_impl.dart';
import 'features/libros/domain/repositories/libros_repository.dart';
import 'features/publicaciones/presentation/pages/publicar_articulo_page.dart';
import 'features/reputacion/data/datasources/reputacion_remote_datasource.dart';
import 'features/reputacion/data/repositories/reputacion_repository_impl.dart';
import 'features/reputacion/domain/repositories/reputacion_repository.dart';
import 'features/reputacion/domain/usecases/casos_de_uso_reputacion.dart';
import 'features/reputacion/presentation/cubit/tratos_por_calificar_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // La URL y la anon key de Supabase se inyectan en tiempo de compilación
  // vía --dart-define (nunca se hardcodean ni se suben al repo):
  //   flutter run \
  //     --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  //     --dart-define=SUPABASE_ANON_KEY=xxxxx
  // En CI, estos valores viven en GitHub Secrets.
  await Supabase.initialize(
    url: const String.fromEnvironment(AppConstants.supabaseUrlEnvKey),
    publishableKey: const String.fromEnvironment(AppConstants.supabaseAnonKeyEnvKey),
    // Sprint 10 · SEGURIDAD: la sesión se guarda cifrada (Keystore de Android).
    authOptions: FlutterAuthClientOptions(localStorage: AlmacenSesionSeguro()),
  );

  // HU-10: notificaciones de mensajes nuevos mientras la app está abierta
  // o en segundo plano. Escucha solo mientras hay sesión.
  await _iniciarAvisos();

  // HU-06: una sola instancia para toda la app. Avisa al Feed y a "Mis
  // publicaciones" cuando una publicación cambia o se borra.
  runApp(UTruequeApp(avisosPublicaciones: AvisosPublicaciones()));
}

/// HU-10: navegador de la app, para abrir los mensajes al tocar una
/// notificación.
final GlobalKey<NavigatorState> navegadorApp = GlobalKey<NavigatorState>();

Future<void> _iniciarAvisos() async {
  final SupabaseClient client = Supabase.instance.client;
  final ServicioAvisos avisos = ServicioAvisos(
    MensajesRealtimeSupabase(client),
    // Al tocar la notificación se abren los mensajes.
    NotificacionesLocales(alTocar: () => navegadorApp.currentState?.pushNamed(AppRoutes.mensajes)),
  );
  try {
    await avisos.preparar();
  } catch (_) {
    // Si el celular no deja preparar las notificaciones, la app sigue igual.
    return;
  }
  Future<void> segunSesion(Session? sesion) async {
    try {
      if (sesion == null) {
        await avisos.detener();
      } else {
        await avisos.iniciar(sesion.user.id);
      }
    } catch (_) {
      // Las notificaciones son un extra: un fallo aquí no tumba la app.
    }
  }

  // Sin await: si Android pide el permiso, la app ya se ve detrás.
  unawaited(segunSesion(client.auth.currentSession));
  client.auth.onAuthStateChange.listen((cambio) => segunSesion(cambio.session));
}

class UTruequeApp extends StatelessWidget {
  const UTruequeApp({super.key, required this.avisosPublicaciones});

  final AvisosPublicaciones avisosPublicaciones;

  @override
  Widget build(BuildContext context) {
    // Composición manual de dependencias para HU-01 (sin service locator
    // externo todavía; se evaluará get_it si el árbol crece en próximos
    // sprints).
    final AuthRemoteDataSource dataSource =
        AuthRemoteDataSourceImpl(Supabase.instance.client);
    final AuthRepository authRepository = AuthRepositoryImpl(dataSource);
    final NetworkInfo networkInfo = NetworkInfoImpl(Connectivity());
    final PerfilRepository perfilRepository =
        PerfilRepositoryImpl(PerfilRemoteDataSourceImpl(Supabase.instance.client));
    final PublicacionRepository publicacionRepository = PublicacionRepositoryImpl(
      PublicacionRemoteDataSourceImpl(Supabase.instance.client),
    );
    // HU-07: chat con Supabase Realtime (patrón Observer).
    final ChatRepository chatRepository = ChatRepositoryImpl(
      ChatRemoteDataSourceImpl(Supabase.instance.client),
    );
    // HU-08: puntos de encuentro (patrón Factory Method).
    final EncuentrosRepository encuentrosRepository = EncuentrosRepositoryImpl(
      EncuentrosRemoteDataSourceImpl(Supabase.instance.client),
    );
    // HU-09: reputación (patrón Strategy).
    final ReputacionRepository reputacionRepository = ReputacionRepositoryImpl(
      ReputacionRemoteDataSourceImpl(Supabase.instance.client),
    );
    // Sprint 10 · API de terceros: libros por ISBN (patrón Adapter).
    // Google Books primero y Open Library de respaldo.
    final http.Client clienteLibros = http.Client();
    final LibrosRepository librosRepository = LibrosRepositoryImpl(<FuenteLibros>[
      GoogleBooksFuente(clienteLibros),
      OpenLibraryFuente(clienteLibros),
    ]);

    // Factory Method: cada pantalla de perfil recibe su propio PerfilCubit.
    PerfilCubit crearPerfilCubit() => PerfilCubit(
          obtenerPerfil: ObtenerPerfil(perfilRepository, networkInfo),
          obtenerCatalogo: ObtenerCatalogoAcademico(perfilRepository, networkInfo),
          actualizarPerfil: ActualizarPerfil(perfilRepository, networkInfo),
        );

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: authRepository),
        RepositoryProvider<PerfilRepository>.value(value: perfilRepository),
        RepositoryProvider<PublicacionRepository>.value(value: publicacionRepository),
        RepositoryProvider<ChatRepository>.value(value: chatRepository),
        // HU-08: la hoja "Proponer punto de encuentro" arma sus casos de uso.
        RepositoryProvider<EncuentrosRepository>.value(value: encuentrosRepository),
        // HU-09: la reputación en Mi perfil, el Detalle y el chat, y las
        // hojas "¿A quién se lo vendiste?" y "Calificar".
        RepositoryProvider<ReputacionRepository>.value(value: reputacionRepository),
        // Sprint 10: buscador de libros por ISBN en "Publicar artículo".
        RepositoryProvider<LibrosRepository>.value(value: librosRepository),
        // HU-06: la hoja "Gestionar publicación" arma sus casos de uso con
        // el repositorio y la red, y avisa de los cambios.
        RepositoryProvider<NetworkInfo>.value(value: networkInfo),
        RepositoryProvider<AvisosPublicaciones>.value(value: avisosPublicaciones),
      ],
      child: BlocProvider(
        create: (_) => AuthCubit(
          registrarUsuario: RegistrarUsuario(authRepository),
          iniciarSesion: IniciarSesion(authRepository, networkInfo),
          cerrarSesion: CerrarSesion(authRepository),
        ),
        child: MaterialApp(
          navigatorKey: navegadorApp,
          title: 'UTrueque',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.claro,
          initialRoute: AppRoutes.splash,
          routes: {
            AppRoutes.splash: (_) => const SplashPage(),
            AppRoutes.login: (_) => const LoginPage(),
            AppRoutes.registro: (_) => const RegistroPage(),
            AppRoutes.confirmacionRegistro: (_) => const ConfirmacionRegistroPage(),
            // HU-04: Feed de publicaciones
            AppRoutes.feedPrincipal: (_) => MultiBlocProvider(
                  providers: [
                    BlocProvider(
                      create: (_) => FeedCubit(
                        buscarPublicaciones: BuscarPublicaciones(publicacionRepository, networkInfo),
                        // HU-05: opciones de los filtros y "Mi carrera" por defecto.
                        obtenerCategorias: ObtenerCategorias(publicacionRepository, networkInfo),
                        obtenerCatalogo: ObtenerCatalogoAcademico(perfilRepository, networkInfo),
                        obtenerPerfil: ObtenerPerfil(perfilRepository, networkInfo),
                      )..cargar(),
                    ),
                    // HU-07: globo de mensajes sin leer.
                    BlocProvider(
                      create: (_) => NoLeidosCubit(
                        obtenerTotal: ObtenerTotalNoLeidos(chatRepository, networkInfo),
                        escuchar: EscucharChat(chatRepository),
                        miId: authRepository.usuarioActual?.id,
                      )..iniciar(),
                    ),
                  ],
                  child: const FeedPage(),
                ),
            // HU-02: Perfil Académico
            AppRoutes.completarPerfil: (_) => BlocProvider(
                  create: (_) => crearPerfilCubit()..cargarMiPerfil(),
                  child: const CompletarPerfilPage(),
                ),
            AppRoutes.miPerfil: (_) => BlocProvider(
                  create: (_) => crearPerfilCubit()..cargarMiPerfil(conCatalogo: false),
                  child: const MiPerfilPage(),
                ),
            AppRoutes.editarPerfil: (_) => BlocProvider(
                  create: (_) => crearPerfilCubit()..cargarMiPerfil(),
                  child: const EditarPerfilPage(),
                ),
            // HU-03: Publicación de artículo
            AppRoutes.publicarArticulo: (_) => BlocProvider(
                  create: (_) => PublicacionCubit(
                    obtenerCategorias: ObtenerCategorias(publicacionRepository, networkInfo),
                    crearPublicacion: CrearPublicacion(publicacionRepository, networkInfo),
                  )..cargarCategorias(),
                  child: const PublicarArticuloPage(),
                ),
            // HU-04: Detalle de la publicación
            AppRoutes.detallePublicacion: (context) {
              final DetallePublicacionArgs args =
                  ModalRoute.of(context)?.settings.arguments as DetallePublicacionArgs;
              return BlocProvider(
                create: (_) => DetallePublicacionCubit(
                  ObtenerDetallePublicacion(publicacionRepository, networkInfo),
                  idPublicacion: args.id,
                  idUsuarioActual: authRepository.usuarioActual?.id,
                )..cargar(),
                child: DetallePublicacionPage(alCambiar: args.alCambiar, portadaUrl: args.portadaUrl),
              );
            },
            // HU-06: Gestión de "Mis publicaciones"
            AppRoutes.misPublicaciones: (_) => BlocProvider(
                  create: (_) => MisPublicacionesCubit(
                    ObtenerMisPublicaciones(publicacionRepository, networkInfo),
                  )..cargar(),
                  child: const MisPublicacionesPage(),
                ),
            // HU-07: Chat directo
            AppRoutes.mensajes: (_) => BlocProvider(
                  create: (_) => BandejaCubit(
                    obtenerConversaciones: ObtenerConversaciones(chatRepository, networkInfo),
                    escuchar: EscucharChat(chatRepository),
                    miId: authRepository.usuarioActual?.id,
                  )..cargar(),
                  child: const BandejaPage(),
                ),
            AppRoutes.chat: (context) {
              final ChatArgs args = ModalRoute.of(context)?.settings.arguments as ChatArgs;
              return MultiBlocProvider(
                providers: [
                  BlocProvider(
                    create: (_) => ChatCubit(
                      conversacion: args.conversacion,
                      miId: authRepository.usuarioActual?.id,
                      obtenerMensajes: ObtenerMensajes(chatRepository, networkInfo),
                      enviarMensaje: EnviarMensaje(chatRepository, networkInfo),
                      marcarLeida: MarcarConversacionLeida(chatRepository, networkInfo),
                      escuchar: EscucharChat(chatRepository),
                    )..abrir(),
                  ),
                  // HU-08: tarjetas y aviso fijo del punto de encuentro.
                  BlocProvider(
                    create: (_) => EncuentrosCubit(
                      conversacion: args.conversacion,
                      miId: authRepository.usuarioActual?.id,
                      obtenerEncuentros: ObtenerEncuentros(encuentrosRepository, networkInfo),
                      enviarSolicitud: EnviarSolicitudEncuentro(encuentrosRepository, networkInfo),
                      escuchar: EscucharChat(chatRepository),
                    )..cargar(),
                  ),
                  // HU-09: aviso "Califica tu trato" cuando ya se vendió.
                  BlocProvider(
                    create: (_) => TratosPorCalificarCubit(
                      ObtenerTratosPorCalificar(reputacionRepository, networkInfo),
                    )..cargar(),
                  ),
                ],
                child: const ChatPage(),
              );
            },
            AppRoutes.editarPublicacion: (context) {
              final Publicacion original =
                  ModalRoute.of(context)?.settings.arguments as Publicacion;
              return BlocProvider(
                create: (_) => PublicacionCubit(
                  obtenerCategorias: ObtenerCategorias(publicacionRepository, networkInfo),
                  crearPublicacion: CrearPublicacion(publicacionRepository, networkInfo),
                  editarPublicacion: EditarPublicacion(publicacionRepository, networkInfo),
                  original: original,
                )..cargarCategorias(),
                child: PublicarArticuloPage(original: original),
              );
            },
          },
        ),
      ),
    );
  }
}
