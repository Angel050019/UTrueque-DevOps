import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_ui.dart';
import '../../../../core/widgets/filtros_texto.dart';
import '../../../../core/widgets/origen_foto.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../libros/domain/entities/libro.dart';
import '../../../libros/presentation/widgets/buscador_isbn.dart';
import '../../domain/entities/categoria.dart';
import '../../domain/entities/foto_articulo.dart';
import '../../domain/entities/modalidad.dart';
import '../../domain/entities/publicacion.dart';
import '../../domain/errors/publicacion_failures.dart';
import '../avisos_publicaciones.dart';
import '../cubit/publicacion_cubit.dart';
import '../cubit/publicacion_state.dart';
import '../publicacion_keys.dart';
import '../widgets/elegir_fotos_articulo.dart';
import '../widgets/estado_carga_publicacion.dart';
import '../widgets/selector_categoria.dart';
import '../widgets/selector_fotos.dart';
import '../widgets/selector_modalidad.dart';
import 'publicacion_confirmada_page.dart';

/// Pantalla "Publicar artículo" (HU-03, issue #4).
/// Se abre desde el botón "Publicar" del Feed. Al publicar con éxito
/// (201 Created) regresa al Feed principal.
///
/// HU-06: con [original] es la pantalla "Editar publicación": empieza con
/// los datos actuales, el botón dice "Guardar cambios" y al guardar regresa
/// a la pantalla anterior con la publicación actualizada.
///
/// Solo dibuja el estado del [PublicacionCubit] y le pasa lo que el
/// estudiante escribe; las validaciones viven en el Cubit y en los casos de
/// uso.
class PublicarArticuloPage extends StatefulWidget {
  const PublicarArticuloPage({super.key, this.original});

  /// HU-06: publicación que se está editando (`null` al publicar una nueva).
  final Publicacion? original;

  /// HU-06: abre "Editar publicación". Devuelve la publicación guardada, o
  /// `null` si el estudiante regresó sin guardar.
  ///
  /// OJO: se pide la ruta SIN tipo (`pushNamed`, no `pushNamed<Publicacion>`).
  /// Las rutas del mapa `routes` de MaterialApp se crean como
  /// `MaterialPageRoute<dynamic>`, y pedirlas con un tipo lanza un error de
  /// tipos al abrir la pantalla (la app parecía congelarse). El resultado se
  /// revisa aquí.
  static Future<Publicacion?> editar(BuildContext context, Publicacion publicacion) async {
    final Object? resultado = await Navigator.of(context).pushNamed(
      AppRoutes.editarPublicacion,
      arguments: publicacion,
    );
    return resultado is Publicacion ? resultado : null;
  }

  @override
  State<PublicarArticuloPage> createState() => _PublicarArticuloPageState();
}

class _PublicarArticuloPageState extends State<PublicarArticuloPage> {
  final TextEditingController _tituloController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();
  final TextEditingController _precioController = TextEditingController();

  bool get _editando => widget.original != null;

  @override
  void initState() {
    super.initState();
    // HU-06: al editar, los campos de texto empiezan con los datos actuales.
    final Publicacion? original = widget.original;
    if (original != null) {
      _tituloController.text = original.titulo;
      _descripcionController.text = original.descripcion;
      final double? precio = original.precio;
      if (original.modalidad == Modalidad.venta && precio != null) {
        _precioController.text = precio == precio.truncateToDouble()
            ? precio.toStringAsFixed(0)
            : precio.toStringAsFixed(2);
      }
    }
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    _precioController.dispose();
    super.dispose();
  }

  Future<void> _agregarFotos(PublicacionCubit cubit, int yaElegidas) async {
    // Sprint 10: "Tomar foto" (permiso de cámara) o "Elegir de la galería".
    final OrigenFoto? origen = await elegirOrigenFoto(context);
    if (origen == null) return;
    try {
      final List<FotoArticulo> fotos = await elegirFotosArticulo(
        maximo: AppConstants.fotosPorPublicacionMaximo - yaElegidas,
        origen: origen,
      );
      if (fotos.isNotEmpty) cubit.agregarFotos(fotos);
    } on PermisoCamaraDenegado {
      if (mounted) mostrarMensaje(context, PermisoCamaraDenegado.mensaje, esError: true);
    }
  }

  /// Sprint 10 · API de terceros: llena el título y la descripción con los
  /// datos del libro (ya limpios) y elige la categoría de libros.
  void _usarLibro(PublicacionCubit cubit, PublicacionDatos datos, Libro libro) {
    _tituloController.text = libro.tituloParaPublicacion;
    _descripcionController.text = libro.descripcionParaPublicacion;
    cubit.campoEditado(CampoPublicacion.titulo);
    cubit.campoEditado(CampoPublicacion.descripcion);
    for (final Categoria categoria in datos.categorias) {
      if (categoria.nombre.toLowerCase().startsWith('libros')) {
        cubit.seleccionarCategoria(categoria);
        break;
      }
    }
    mostrarMensaje(context, 'Listo. Revisa los datos y escribe el estado de tu ejemplar.');
  }

  void _publicar(PublicacionCubit cubit) {
    FocusScope.of(context).unfocus();
    cubit.publicar(
      titulo: _tituloController.text,
      descripcion: _descripcionController.text,
      precioTexto: _precioController.text,
    );
  }

  void _escuchar(BuildContext context, PublicacionState state) {
    if (state is PublicacionPublicada && _editando) {
      // HU-06: el Feed y "Mis publicaciones" se enteran del cambio.
      context.read<AvisosPublicaciones>().avisar(state.publicacion.id, state.publicacion);
      mostrarMensaje(context, 'Cambios guardados.');
      Navigator.of(context).pop(state.publicacion);
      return;
    }
    if (state is PublicacionPublicada) {
      // Feed recargado + pantalla "Tu publicación está activa" encima.
      PublicacionConfirmadaPage.mostrar(
        context,
        publicacion: state.publicacion,
        portada: state.datos.fotos.isEmpty ? null : state.datos.fotos.first,
        categoriaNombre: state.datos.categoria?.nombre,
      );
    }
    if (state is PublicacionError && state.datos != null) {
      mostrarMensaje(context, state.mensaje, esError: true);
    }
  }

  Widget _construir(BuildContext context, PublicacionState state) {
    final PublicacionDatos? datos = state.datos;
    if (datos == null) {
      if (state is PublicacionError) {
        return ErrorCargaPublicacion(
          mensaje: state.mensaje,
          onReintentar: context.read<PublicacionCubit>().cargarCategorias,
        );
      }
      return const CargandoPublicacion();
    }
    return _formulario(context, state, datos);
  }

  Widget _formulario(BuildContext context, PublicacionState state, PublicacionDatos datos) {
    final PublicacionCubit cubit = context.read<PublicacionCubit>();
    final bool enviando = state is PublicacionEnviando || state is PublicacionPublicada;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppMedidas.margen,
              8,
              AppMedidas.margen,
              AppMedidas.margen,
            ),
            // Rediseño (versión final): el formulario va en tres pasos.
            children: [
              const _Paso(numero: 1, titulo: 'Fotos'),
              SelectorFotos(
                fotos: datos.fotos,
                error: datos.errorDe(CampoPublicacion.fotos),
                habilitado: !enviando,
                onAgregar: () => _agregarFotos(cubit, datos.fotos.length),
                onQuitar: cubit.quitarFoto,
              ),
              const SizedBox(height: 28),
              const _Paso(numero: 2, titulo: 'Qué es'),
              if (!_editando) ...[
                BuscadorIsbn(
                  habilitado: !enviando,
                  onUsar: (libro) => _usarLibro(cubit, datos, libro),
                ),
                const SizedBox(height: 16),
              ],
              AppTextField(
                key: PublicacionKeys.tituloField,
                controller: _tituloController,
                label: 'Título',
                obligatorio: true,
                hint: 'Ej. Calculadora Casio fx-991',
                icono: Icons.short_text_rounded,
                habilitado: !enviando,
                // SEGURIDAD: solo los caracteres permitidos.
                filtros: FiltrosTexto.titulo,
                textoError: datos.errorDe(CampoPublicacion.titulo),
                onChanged: (_) => cubit.campoEditado(CampoPublicacion.titulo),
              ),
              const SizedBox(height: 16),
              AppTextField(
                key: PublicacionKeys.descripcionField,
                controller: _descripcionController,
                label: 'Descripción',
                obligatorio: true,
                hint: 'Estado, edición, detalles que deba saber quien lo reciba…',
                lineas: 4,
                habilitado: !enviando,
                filtros: FiltrosTexto.descripcion,
                textoError: datos.errorDe(CampoPublicacion.descripcion),
                onChanged: (_) => cubit.campoEditado(CampoPublicacion.descripcion),
              ),
              const SizedBox(height: 16),
              SelectorCategoria(
                categorias: datos.categorias,
                seleccionada: datos.categoria,
                error: datos.errorDe(CampoPublicacion.categoria),
                habilitado: !enviando,
                onChanged: cubit.seleccionarCategoria,
              ),
              const SizedBox(height: 28),
              const _Paso(numero: 3, titulo: 'Cómo lo ofreces'),
              SelectorModalidad(
                seleccionada: datos.modalidad,
                error: datos.errorDe(CampoPublicacion.modalidad),
                habilitado: !enviando,
                onSeleccionar: cubit.seleccionarModalidad,
              ),
              if (datos.muestraPrecio) ...[
                const SizedBox(height: 16),
                AppTextField(
                  key: PublicacionKeys.precioField,
                  controller: _precioController,
                  label: 'Precio',
                  obligatorio: true,
                  hint: '0.00',
                  icono: Icons.sell_outlined,
                  prefijo: r'$ ',
                  tipoTeclado: const TextInputType.numberWithOptions(decimal: true),
                  habilitado: !enviando,
                  filtros: FiltrosTexto.precio,
                  textoError: datos.errorDe(CampoPublicacion.precio),
                  onChanged: (_) => cubit.campoEditado(CampoPublicacion.precio),
                ),
              ],
              const SizedBox(height: 20),
              _AvisoPublicacion(editando: _editando),
            ],
          ),
        ),
        // Rediseño: barra blanca con sombra hacia arriba, como en el Detalle.
        DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColores.superficie,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: AppSombras.barraInferior,
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppMedidas.margen, 14, AppMedidas.margen, 14),
              child: PrimaryButton(
                key: PublicacionKeys.publicarBoton,
                texto: _editando ? 'Guardar cambios' : 'Publicar artículo',
                cargando: enviando,
                onPressed: () => _publicar(cubit),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BarraSuperior(titulo: _editando ? 'Editar publicación' : 'Publicar artículo'),
            Expanded(
              child: BlocConsumer<PublicacionCubit, PublicacionState>(
                listener: _escuchar,
                builder: _construir,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rediseño: encabezado de cada paso del formulario (número en un círculo
/// menta y el nombre del paso). El orden sí es una secuencia: fotos, datos
/// y forma de ofrecerlo.
class _Paso extends StatelessWidget {
  const _Paso({required this.numero, required this.titulo});

  final int numero;
  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColores.acento, shape: BoxShape.circle),
            child: Text('$numero', style: AppTexto.subtitulo(size: 14, color: AppColores.primario)),
          ),
          const SizedBox(width: 10),
          Text(titulo, style: AppTexto.subtitulo(size: 17)),
          const SizedBox(width: 12),
          const Expanded(child: Divider(color: AppColores.borde, thickness: 1)),
        ],
      ),
    );
  }
}

/// Recordatorio de cómo se verá la publicación.
class _AvisoPublicacion extends StatelessWidget {
  const _AvisoPublicacion({required this.editando});

  /// HU-06: al editar, el aviso explica qué pasa con las fotos que se quitan.
  final bool editando;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColores.acentoSuave,
        borderRadius: BorderRadius.circular(AppMedidas.radioTarjeta),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.verified_user_rounded, color: AppColores.primario, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              editando
                  ? 'Los cambios se verán de inmediato en el Feed. Las fotos que '
                      'quites se borrarán.'
                  : 'Tu artículo aparecerá como Disponible y solo lo verán estudiantes '
                      'de la UTSJR con su cuenta institucional.',
              style: AppTexto.cuerpo(size: 13, color: AppColores.texto),
            ),
          ),
        ],
      ),
    );
  }
}
