import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/animaciones/animaciones.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_ui.dart';
import '../../../../core/widgets/filtros_texto.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/usecases/resolver_destino_inicial.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import '../navegacion_inicial.dart';

/// Pantalla 4 - Inicio de sesión (Login).
/// Componentes: campo de correo, campo de contraseña, botón "Iniciar
/// sesión", enlace "¿Olvidaste tu contraseña?", enlace "Crear cuenta",
/// alerta de sin conexión (Escenario 3 de HU-01).
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _correoController = TextEditingController();
  final TextEditingController _contrasenaController = TextEditingController();

  @override
  void dispose() {
    _correoController.dispose();
    _contrasenaController.dispose();
    super.dispose();
  }

  void _iniciarSesion() {
    context.read<AuthCubit>().iniciarSesion(
          correo: _correoController.text,
          contrasena: _contrasenaController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthLoginExitoso) {
            // HU-02: perfil incompleto → "Completar perfil"; completo → Feed.
            Navigator.of(context).pushReplacementNamed(
              rutaParaDestino(DestinoInicial.desde(state.usuario)),
            );
          }
          if (state is AuthError) {
            mostrarMensaje(context, state.failure.mensaje, esError: true);
          }
        },
        builder: (context, state) {
          final bool cargando = state is AuthCargando;
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _EncabezadoLogin(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppMedidas.margen,
                          32,
                          AppMedidas.margen,
                          AppMedidas.margen,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppTextField(
                              controller: _correoController,
                              label: 'Correo institucional',
                              hint: 'tu.nombre@utsjr.edu.mx',
                              tipoTeclado: TextInputType.emailAddress,
                              filtros: FiltrosTexto.correo,
                              icono: Icons.alternate_email_rounded,
                            ),
                            const SizedBox(height: 18),
                            AppTextField(
                              controller: _contrasenaController,
                              label: 'Contraseña',
                              esContrasena: true,
                              icono: Icons.lock_outline_rounded,
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: EnlaceTexto(
                                texto: '¿Olvidaste tu contraseña?',
                                // Recuperación de contraseña: fuera de alcance
                                // de HU-01, se implementará en un sprint posterior.
                                onPressed: () {},
                              ),
                            ),
                            const SizedBox(height: 12),
                            PrimaryButton(
                              texto: 'Iniciar sesión',
                              cargando: cargando,
                              onPressed: _iniciarSesion,
                            ),
                            const SizedBox(height: 28),
                            const _SelloComunidad(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('¿No tienes cuenta?', style: AppTexto.cuerpo()),
                      EnlaceTexto(
                        texto: 'Crear cuenta',
                        onPressed: cargando
                            ? null
                            : () => Navigator.of(context).pushNamed(AppRoutes.registro),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EncabezadoLogin extends StatelessWidget {
  const _EncabezadoLogin();

  @override
  Widget build(BuildContext context) {
    // Rediseño: degradado de la marca, círculos decorativos como en el
    // splash y el logo sobre una "pastilla" translúcida.
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(36),
        bottomRight: Radius.circular(36),
      ),
      child: Container(
        decoration: const BoxDecoration(gradient: AppColores.degradado),
        child: Stack(
          children: [
            Positioned(
              top: -70,
              right: -90,
              child: _Circulo(diametro: 240, color: AppColores.sobrePrimario.withValues(alpha: 0.06)),
            ),
            Positioned(
              bottom: -50,
              right: 40,
              child: _Circulo(diametro: 120, color: AppColores.acento.withValues(alpha: 0.16)),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                28,
                MediaQuery.paddingOf(context).top + 28,
                28,
                40,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppLogo(ancho: 150),
                  const SizedBox(height: 24),
                  Aparecer(
                    child: Text('¡Hola de nuevo!', style: AppTexto.titulo(color: AppColores.sobrePrimario)),
                  ),
                  const SizedBox(height: 6),
                  Aparecer(
                    orden: 2,
                    child: Text(
                      'Inicia sesión con tu correo institucional',
                      style: AppTexto.cuerpo(color: AppColores.sobrePrimario.withValues(alpha: 0.85)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Circulo extends StatelessWidget {
  const _Circulo({required this.diametro, required this.color});

  final double diametro;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diametro,
      height: diametro,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

/// Rediseño: recuerda por qué UTrueque es seguro (solo la comunidad UTSJR).
class _SelloComunidad extends StatelessWidget {
  const _SelloComunidad();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColores.acentoSuave,
        borderRadius: BorderRadius.circular(AppMedidas.radioTarjeta),
        border: Border.all(color: AppColores.acento.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: AppColores.superficie, shape: BoxShape.circle),
            child: const Icon(Icons.verified_user_rounded, color: AppColores.primario, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Solo estudiantes con correo @utsjr.edu.mx. Compra, vende e intercambia con tu comunidad.',
              style: AppTexto.cuerpo(size: 13, color: AppColores.texto),
            ),
          ),
        ],
      ),
    );
  }
}
