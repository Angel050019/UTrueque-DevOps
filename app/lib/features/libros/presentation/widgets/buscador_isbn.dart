import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/network_info.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/libro.dart';
import '../../domain/repositories/libros_repository.dart';
import '../../domain/usecases/buscar_libro_por_isbn.dart';
import '../cubit/buscar_libro_cubit.dart';
import '../libros_keys.dart';

/// Sprint 10 · API de terceros: "¿Es un libro? Llénalo con su ISBN".
///
/// Busca el libro en Google Books (y en Open Library si Google no lo
/// tiene), lo muestra para que el estudiante lo confirme y, con "Usar estos
/// datos", llama a [onUsar] para llenar el título y la descripción.
class BuscadorIsbn extends StatelessWidget {
  const BuscadorIsbn({super.key, required this.onUsar, this.habilitado = true});

  final ValueChanged<Libro> onUsar;
  final bool habilitado;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => BuscarLibroCubit(BuscarLibroPorIsbn(ctx.read<LibrosRepository>(), ctx.read<NetworkInfo>())),
      child: _Contenido(onUsar: onUsar, habilitado: habilitado),
    );
  }
}

// TODO(diseño): buscador de ISBN según Figma.
class _Contenido extends StatefulWidget {
  const _Contenido({required this.onUsar, required this.habilitado});

  final ValueChanged<Libro> onUsar;
  final bool habilitado;

  @override
  State<_Contenido> createState() => _ContenidoState();
}

class _ContenidoState extends State<_Contenido> {
  final TextEditingController _isbn = TextEditingController();

  @override
  void dispose() {
    _isbn.dispose();
    super.dispose();
  }

  void _buscar(BuscarLibroCubit cubit) {
    FocusScope.of(context).unfocus();
    cubit.buscar(_isbn.text);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BuscarLibroCubit, BuscarLibroState>(
      builder: (context, state) {
        final BuscarLibroCubit cubit = context.read<BuscarLibroCubit>();
        final Libro? libro = state.libro;
        final String? error = state.error;
        return Container(
          key: LibrosKeys.buscador,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColores.acentoSuave,
            borderRadius: BorderRadius.circular(AppMedidas.radioTarjeta),
            border: Border.all(color: AppColores.acento.withValues(alpha: 0.6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.menu_book_rounded, color: AppColores.primario),
                  const SizedBox(width: 8),
                  Expanded(child: Text('¿Es un libro? Llénalo con su ISBN', style: AppTexto.subtitulo(size: 15))),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: LibrosKeys.isbnField,
                      controller: _isbn,
                      enabled: widget.habilitado && !state.buscando,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.search,
                      // SEGURIDAD: solo dígitos, X y guiones.
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9Xx\- ]')),
                        LengthLimitingTextInputFormatter(17),
                      ],
                      onChanged: (_) {
                        if (state.libro != null || state.error != null) cubit.limpiar();
                      },
                      onSubmitted: (_) => _buscar(cubit),
                      style: AppTexto.cuerpo(color: AppColores.texto),
                      // Rediseño: igual que los demás campos de la app.
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Ej. 978-607-32-4583-8',
                        hintStyle: AppTexto.cuerpo(),
                        prefixIcon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                        filled: true,
                        fillColor: AppColores.superficie,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppMedidas.radioCampo),
                          borderSide: const BorderSide(color: AppColores.borde, width: 1.5),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppMedidas.radioCampo),
                          borderSide: const BorderSide(color: AppColores.borde, width: 1.5),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppMedidas.radioCampo),
                          borderSide: const BorderSide(color: AppColores.primario, width: 2),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    key: LibrosKeys.buscarBoton,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColores.primario,
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppMedidas.radioCampo)),
                      textStyle: AppTexto.subtitulo(size: 14, color: AppColores.sobrePrimario),
                    ),
                    onPressed: widget.habilitado && !state.buscando ? () => _buscar(cubit) : null,
                    child: state.buscando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColores.sobrePrimario),
                          )
                        : const Text('Buscar'),
                  ),
                ],
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(error, key: LibrosKeys.error, style: AppTexto.cuerpo(size: 13, color: AppColores.error)),
              ],
              if (libro != null) ...[
                const SizedBox(height: 10),
                _Resultado(
                  libro: libro,
                  onUsar: () {
                    widget.onUsar(libro);
                    cubit.limpiar();
                    _isbn.clear();
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Resultado extends StatelessWidget {
  const _Resultado({required this.libro, required this.onUsar});

  final Libro libro;
  final VoidCallback onUsar;

  @override
  Widget build(BuildContext context) {
    final String? portada = libro.portadaUrl;
    final String? autores = libro.autoresTexto;
    return Container(
      key: LibrosKeys.resultado,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColores.superficie,
        borderRadius: BorderRadius.circular(AppMedidas.radioCampo),
        border: Border.all(color: AppColores.borde),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              width: 56,
              height: 80,
              child: portada == null
                  ? const ColoredBox(color: AppColores.fondo, child: Icon(Icons.menu_book_rounded, color: AppColores.borde))
                  : Image.network(
                      portada,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const ColoredBox(
                        color: AppColores.fondo,
                        child: Icon(Icons.menu_book_rounded, color: AppColores.borde),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(libro.titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTexto.subtitulo(size: 14)),
                if (autores != null) Text(autores, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTexto.cuerpo(size: 13)),
                Text(
                  [libro.editorial, libro.anio].whereType<String>().join(' · '),
                  style: AppTexto.cuerpo(size: 12),
                ),
                Text('Datos de ${libro.fuente}', style: AppTexto.cuerpo(size: 11)),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: LibrosKeys.usarBoton,
                    onPressed: onUsar,
                    child: const Text('Usar estos datos'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
