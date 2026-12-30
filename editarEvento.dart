import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:proyecto_practicas/eventos.dart';

class EditarEventoScreen extends StatefulWidget {
  final String codigoGrupo;
  final int idEvento;

  const EditarEventoScreen({
    super.key,
    required this.codigoGrupo,
    required this.idEvento,
  });

  @override
  State<EditarEventoScreen> createState() => _EditarEventoScreenState();
}

class _EditarEventoScreenState extends State<EditarEventoScreen> {
  final supabase = Supabase.instance.client;

  final TextEditingController nombreController = TextEditingController();
  final TextEditingController fechaController = TextEditingController();
  final TextEditingController ubicacionController = TextEditingController();

  DateTime? fechaSeleccionada;

  bool cargando = true;
  bool cargandoArchivos = false;
  bool guardando = false;
  bool subiendoArchivo = false;

  List<Map<String, dynamic>> archivos = [];

  static const String bucketArchivos = 'Archivos';

  @override
  void initState() {
    super.initState();
    cargarEvento();
  }

  @override
  void dispose() {
    nombreController.dispose();
    fechaController.dispose();
    ubicacionController.dispose();
    super.dispose();
  }

  Future<void> cargarEvento() async {
    try {
      final evento = await supabase
          .from('Eventos')
          .select(
            'id_evento, nombre, fecha_evento, ubicacion_evento, codigo_grupo',
          )
          .eq('id_evento', widget.idEvento)
          .maybeSingle();

      if (!mounted) return;

      if (evento == null) {
        mostrarMensaje(
          'No se ha encontrado el evento.',
          error: true,
        );
        Navigator.pop(context);
        return;
      }

      nombreController.text = evento['nombre']?.toString() ?? '';
      ubicacionController.text =
          evento['ubicacion_evento']?.toString() ?? '';

      final fecha = evento['fecha_evento']?.toString();

      if (fecha != null && fecha.isNotEmpty) {
        try {
          fechaSeleccionada = DateTime.parse(fecha);

          fechaController.text =
              '${fechaSeleccionada!.day.toString().padLeft(2, '0')}/'
              '${fechaSeleccionada!.month.toString().padLeft(2, '0')}/'
              '${fechaSeleccionada!.year}';
        } catch (_) {
          fechaController.text = fecha;
        }
      }

      if (!mounted) return;

      setState(() {
        cargando = false;
      });

      cargarArchivos();
    } on PostgrestException catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
      });

      mostrarMensaje(
        'Error de Supabase: ${e.message}',
        error: true,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
      });

      mostrarMensaje(
        'Error al cargar el evento: $e',
        error: true,
      );
    }
  }

  Future<void> cargarArchivos() async {
    if (!mounted) return;

    setState(() {
      cargandoArchivos = true;
    });

    try {
      final resultado = await supabase
          .from('Archivos')
          .select(
            'id_archivo, nombre_archivo, id_evento',
          )
          .eq(
            'id_evento',
            widget.idEvento,
          )
          .order(
            'id_archivo',
            ascending: false,
          );

      final lista = List<Map<String, dynamic>>.from(resultado);

      final List<Map<String, dynamic>> listaFinal = [];

      for (final archivo in lista) {
        final String ruta =
            archivo['nombre_archivo']?.toString().trim() ?? '';

        if (ruta.isEmpty) {
          continue;
        }

        String rutaStorage = ruta;

        if (rutaStorage.startsWith('/')) {
          rutaStorage = rutaStorage.substring(1);
        }

        if (!rutaStorage.startsWith('eventos/')) {
          rutaStorage =
              'eventos/${widget.idEvento}/$rutaStorage';
        }

        String url = '';

        try {
          url = await supabase.storage
              .from(bucketArchivos)
              .createSignedUrl(
                rutaStorage,
                3600,
              );
        } catch (_) {
          url = '';
        }

        listaFinal.add({
          'id_archivo': archivo['id_archivo'],
          'nombre_archivo': archivo['nombre_archivo'],
          'id_evento': archivo['id_evento'],
          'rutaStorage': rutaStorage,
          'url': url,
        });
      }

      if (!mounted) return;

      setState(() {
        archivos = listaFinal;
        cargandoArchivos = false;
      });
    } on PostgrestException catch (e) {
      if (!mounted) return;

      setState(() {
        archivos = [];
        cargandoArchivos = false;
      });

      mostrarMensaje(
        'Error al consultar Archivos: ${e.message}',
        error: true,
      );
    } on StorageException catch (e) {
      if (!mounted) return;

      setState(() {
        archivos = [];
        cargandoArchivos = false;
      });

      mostrarMensaje(
        'Error de Storage: ${e.message}',
        error: true,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        archivos = [];
        cargandoArchivos = false;
      });

      mostrarMensaje(
        'Error al cargar los archivos: $e',
        error: true,
      );
    }
  }

  Future<void> seleccionarFecha() async {
    final DateTime fechaInicial =
        fechaSeleccionada ?? DateTime.now();

    final DateTime? fecha = await showDatePicker(
      context: context,
      initialDate: fechaInicial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (fecha == null) return;

    setState(() {
      fechaSeleccionada = fecha;

      fechaController.text =
          '${fecha.day.toString().padLeft(2, '0')}/'
          '${fecha.month.toString().padLeft(2, '0')}/'
          '${fecha.year}';
    });
  }

  bool esImagen(String nombre) {
    final extension = nombre.toLowerCase().split('.').last;

    return [
      'jpg',
      'jpeg',
      'png',
      'gif',
      'webp',
      'bmp',
    ].contains(extension);
  }

  bool esVideo(String nombre) {
    final extension = nombre.toLowerCase().split('.').last;

    return [
      'mp4',
      'mov',
      'avi',
      'mkv',
      'webm',
      'm4v',
    ].contains(extension);
  }

  Future<void> seleccionarImagen() async {
    if (subiendoArchivo || guardando) return;

    try {
      final resultado = await FilePicker.pickFiles(
        type: FileType.image,
        withData: true,
      );

      if (resultado == null || resultado.files.isEmpty) {
        return;
      }

      final archivo = resultado.files.first;

      if (archivo.bytes == null) {
        mostrarMensaje(
          'No se ha podido leer la imagen.',
          error: true,
        );
        return;
      }

      await subirArchivo(
        archivo,
        true,
      );
    } catch (e) {
      if (!mounted) return;

      mostrarMensaje(
        'Error al seleccionar la imagen: $e',
        error: true,
      );
    }
  }

  Future<void> seleccionarVideo() async {
    if (subiendoArchivo || guardando) return;

    try {
      final resultado = await FilePicker.pickFiles(
        type: FileType.video,
        withData: true,
      );

      if (resultado == null || resultado.files.isEmpty) {
        return;
      }

      final archivo = resultado.files.first;

      if (archivo.bytes == null) {
        mostrarMensaje(
          'No se ha podido leer el vídeo.',
          error: true,
        );
        return;
      }

      await subirArchivo(
        archivo,
        false,
      );
    } catch (e) {
      if (!mounted) return;

      mostrarMensaje(
        'Error al seleccionar el vídeo: $e',
        error: true,
      );
    }
  }

  Future<void> subirArchivo(
    PlatformFile archivo,
    bool imagen,
  ) async {
    if (archivo.bytes == null) return;

    if (!mounted) return;

    setState(() {
      subiendoArchivo = true;
    });

    try {
      final String nombreOriginal = archivo.name.trim();

      if (nombreOriginal.isEmpty) {
        throw Exception(
          'El archivo no tiene un nombre válido.',
        );
      }

      final String extension =
          nombreOriginal.contains('.')
              ? nombreOriginal.split('.').last.toLowerCase()
              : '';

      final String ruta =
          'eventos/${widget.idEvento}/$nombreOriginal';

      await supabase.storage
          .from(bucketArchivos)
          .uploadBinary(
            ruta,
            archivo.bytes!,
            fileOptions: FileOptions(
              contentType: obtenerContentType(extension),
              upsert: true,
            ),
          );

      await supabase.from('Archivos').insert({
        'nombre_archivo': ruta,
        'id_evento': widget.idEvento,
      });

      await cargarArchivos();

      if (!mounted) return;

      setState(() {
        subiendoArchivo = false;
      });

      mostrarMensaje(
        imagen
            ? 'Imagen añadida correctamente.'
            : 'Vídeo añadido correctamente.',
      );
    } on StorageException catch (e) {
      if (!mounted) return;

      setState(() {
        subiendoArchivo = false;
      });

      mostrarMensaje(
        'Error de Storage: ${e.message}',
        error: true,
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;

      setState(() {
        subiendoArchivo = false;
      });

      mostrarMensaje(
        'Error de la tabla Archivos: ${e.message}',
        error: true,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        subiendoArchivo = false;
      });

      mostrarMensaje(
        'Error al subir el archivo: $e',
        error: true,
      );
    }
  }

  String obtenerContentType(String extension) {
    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'bmp':
        return 'image/bmp';
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'avi':
        return 'video/x-msvideo';
      case 'mkv':
        return 'video/x-matroska';
      case 'webm':
        return 'video/webm';
      case 'm4v':
        return 'video/x-m4v';
      default:
        return 'application/octet-stream';
    }
  }

  Future<void> eliminarArchivo(
  Map<String, dynamic> archivo,
) async {
  final String ruta =
      archivo['rutaStorage']?.toString().trim() ?? '';

  final dynamic idArchivo = archivo['id_archivo'];

  if (ruta.isEmpty || idArchivo == null) {
    mostrarMensaje(
      'No se ha podido identificar el archivo.',
      error: true,
    );
    return;
  }

  final confirmar = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Eliminar archivo'),
        content: const Text(
          '¿Quieres eliminar este archivo? También se eliminará de Storage.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context, false);
            },
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text(
              'Eliminar',
              style: TextStyle(
                color: Colors.white,
              ),
            ),
          ),
        ],
      );
    },
  );

  if (confirmar != true) {
    return;
  }

  if (!mounted) return;

  setState(() {
    subiendoArchivo = true;
  });

  try {
    await supabase.storage
        .from(bucketArchivos)
        .remove([
      ruta,
    ]);

    await supabase
        .from('Archivos')
        .delete()
        .eq(
          'id_archivo',
          idArchivo,
        );

    if (!mounted) return;

    setState(() {
      archivos.removeWhere(
        (elemento) =>
            elemento['id_archivo'] == idArchivo,
      );

      subiendoArchivo = false;
    });

    mostrarMensaje(
      'Archivo eliminado correctamente.',
    );
  } on StorageException catch (e) {
    if (!mounted) return;

    setState(() {
      subiendoArchivo = false;
    });

    mostrarMensaje(
      'Error al eliminar de Storage: ${e.message}',
      error: true,
    );
  } on PostgrestException catch (e) {
    if (!mounted) return;

    setState(() {
      subiendoArchivo = false;
    });

    mostrarMensaje(
      'El archivo se eliminó de Storage, pero no se pudo eliminar de la tabla Archivos: ${e.message}',
      error: true,
    );
  } catch (e) {
    if (!mounted) return;

    setState(() {
      subiendoArchivo = false;
    });

    mostrarMensaje(
      'Error al eliminar el archivo: $e',
      error: true,
    );
  }
}

  void mostrarMensaje(
    String mensaje, {
    bool error = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor:
            error ? Colors.red : Colors.green,
      ),
    );
  }

  Future<void> guardarCambios() async {
    final String nombre =
        nombreController.text.trim();

    final String ubicacion =
        ubicacionController.text.trim();

    if (nombre.isEmpty) {
      mostrarMensaje(
        'Introduce el nombre del evento.',
        error: true,
      );
      return;
    }

    if (fechaSeleccionada == null) {
      mostrarMensaje(
        'Selecciona una fecha.',
        error: true,
      );
      return;
    }

    setState(() {
      guardando = true;
    });

    try {
      final String fecha =
          '${fechaSeleccionada!.year}-'
          '${fechaSeleccionada!.month.toString().padLeft(2, '0')}-'
          '${fechaSeleccionada!.day.toString().padLeft(2, '0')}';

      await supabase
          .from('Eventos')
          .update({
        'nombre': nombre,
        'fecha_evento': fecha,
        'ubicacion_evento':
            ubicacion.isEmpty ? null : ubicacion,
      })
          .eq(
            'id_evento',
            widget.idEvento,
          )
          .eq(
            'codigo_grupo',
            widget.codigoGrupo,
          );

      if (!mounted) return;

      mostrarMensaje(
        'Evento actualizado correctamente.',
      );

      await Future.delayed(
        const Duration(milliseconds: 500),
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => EventosScreen(
            codigoGrupo: widget.codigoGrupo,
            nombreGrupo: '',
            idUsuario: 0,
          ),
        ),
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;

      mostrarMensaje(
        'Error ${e.code}: ${e.message}',
        error: true,
      );
    } catch (e) {
      if (!mounted) return;

      mostrarMensaje(
        'Error al actualizar el evento: $e',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          guardando = false;
        });
      }
    }
  }

  Widget campoTexto({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool readOnly = false,
    VoidCallback? onTap,
    IconData? suffixIcon,
  }) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon:
            suffixIcon != null
                ? Icon(suffixIcon)
                : null,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget botonArchivo({
    required IconData icono,
    required String texto,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap:
            subiendoArchivo || guardando
                ? null
                : onPressed,
        child: Container(
          height: 125,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.grey.shade200,
            ),
          ),
          child: Column(
            mainAxisAlignment:
                MainAxisAlignment.center,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius:
                      BorderRadius.circular(12),
                ),
                child: Icon(
                  icono,
                  color: Colors.blue,
                  size: 28,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                texto,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget vistaArchivo(
    Map<String, dynamic> archivo,
  ) {
    final String ruta =
        archivo['rutaStorage']?.toString() ?? '';

    final String url =
        archivo['url']?.toString() ?? '';

    if (esImagen(ruta)) {
      if (url.isEmpty) {
        return Container(
          width: 90,
          height: 90,
          color: Colors.grey.shade200,
          child: const Icon(
            Icons.broken_image,
            color: Colors.grey,
            size: 32,
          ),
        );
      }

      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          url,
          width: 90,
          height: 90,
          fit: BoxFit.cover,
          errorBuilder:
              (context, error, stackTrace) {
            return Container(
              width: 90,
              height: 90,
              color: Colors.grey.shade200,
              child: const Icon(
                Icons.broken_image,
                color: Colors.grey,
                size: 32,
              ),
            );
          },
          loadingBuilder:
              (context, child, loadingProgress) {
            if (loadingProgress == null) {
              return child;
            }

            return Container(
              width: 90,
              height: 90,
              color: Colors.grey.shade200,
              child: const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                ),
              ),
            );
          },
        ),
      );
    }

    if (esVideo(ruta)) {
      if (url.isEmpty) {
        return Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.video_library_outlined,
            color: Colors.blue,
            size: 36,
          ),
        );
      }

      return VideoMiniatura(
        url: url,
      );
    }

    return Container(
      width: 90,
      height: 90,
      color: Colors.grey.shade100,
      child: const Icon(
        Icons.insert_drive_file_outlined,
        color: Colors.grey,
        size: 36,
      ),
    );
  }

  Widget apartadoArchivos() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius:
                      BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.perm_media_outlined,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Archivos del evento',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Imágenes y vídeos',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              botonArchivo(
                icono: Icons.photo_outlined,
                texto: 'Añadir imagen',
                onPressed: seleccionarImagen,
              ),
              const SizedBox(width: 14),
              botonArchivo(
                icono:
                    Icons.video_library_outlined,
                texto: 'Añadir vídeo',
                onPressed: seleccionarVideo,
              ),
            ],
          ),
          if (subiendoArchivo) ...[
            const SizedBox(height: 15),
            const Center(
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 8),
                  Text(
                    'Procesando archivo...',
                    style: TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (cargandoArchivos) ...[
            const SizedBox(height: 20),
            const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(),
              ),
            ),
          ],
          if (!cargandoArchivos &&
              archivos.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              'Archivos añadidos',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            ListView.separated(
              shrinkWrap: true,
              physics:
                  const NeverScrollableScrollPhysics(),
              itemCount: archivos.length,
              separatorBuilder:
                  (_, __) =>
                      const SizedBox(height: 10),
              itemBuilder:
                  (context, index) {
                final archivo = archivos[index];

                final String ruta =
                    archivo['rutaStorage']
                            ?.toString() ??
                        '';

                return Container(
                  height: 105,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius:
                        BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      vistaArchivo(archivo),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          ruta.split('/').last,
                          overflow:
                              TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight:
                                FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed:
                            subiendoArchivo ||
                                    guardando
                                ? null
                                : () =>
                                    eliminarArchivo(
                                      archivo,
                                    ),
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          if (!cargandoArchivos &&
              archivos.isEmpty) ...[
            const SizedBox(height: 18),
            const Center(
              child: Text(
                'No hay archivos añadidos.',
                style: TextStyle(
                  color: Colors.grey,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F7FA),
      body: SafeArea(
        child: cargando
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : Column(
                children: [
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 18,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          icon: const Icon(
                            Icons.arrow_back,
                          ),
                        ),
                        const Expanded(
                          child: Center(
                            child: Text(
                              'Editar Evento',
                              style: TextStyle(
                                color: Colors.blue,
                                fontSize: 20,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding:
                          const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          campoTexto(
                            controller:
                                nombreController,
                            label:
                                'Nombre del evento',
                            icon: Icons.event,
                          ),
                          const SizedBox(height: 20),
                          campoTexto(
                            controller:
                                fechaController,
                            label: 'Fecha',
                            icon:
                                Icons.calendar_today,
                            suffixIcon:
                                Icons.date_range,
                            readOnly: true,
                            onTap:
                                seleccionarFecha,
                          ),
                          const SizedBox(height: 20),
                          campoTexto(
                            controller:
                                ubicacionController,
                            label:
                                'Ubicación',
                            icon:
                                Icons.location_on,
                          ),
                          const SizedBox(height: 30),
                          apartadoArchivos(),
                          const SizedBox(height: 35),
                          SizedBox(
                            width: double.infinity,
                            height: 58,
                            child:
                                ElevatedButton.icon(
                              style:
                                  ElevatedButton
                                      .styleFrom(
                                backgroundColor:
                                    Colors.blue,
                                disabledBackgroundColor:
                                    Colors.blue
                                        .shade200,
                                shape:
                                    RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    30,
                                  ),
                                ),
                              ),
                              onPressed:
                                  guardando ||
                                          subiendoArchivo
                                      ? null
                                      : guardarCambios,
                              icon: guardando
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child:
                                          CircularProgressIndicator(
                                        color:
                                            Colors.white,
                                        strokeWidth:
                                            2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.save,
                                      color:
                                          Colors.white,
                                    ),
                              label: Text(
                                guardando
                                    ? 'Guardando...'
                                    : 'Guardar cambios',
                                style:
                                    const TextStyle(
                                  color:
                                      Colors.white,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 25),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: OutlinedButton(
                              onPressed:
                                  guardando ||
                                          subiendoArchivo
                                      ? null
                                      : () {
                                          Navigator.pop(
                                            context,
                                          );
                                        },
                              style:
                                  OutlinedButton
                                      .styleFrom(
                                shape:
                                    RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    30,
                                  ),
                                ),
                              ),
                              child: const Text(
                                'Cancelar',
                                style: TextStyle(
                                  fontSize: 17,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class VideoMiniatura extends StatefulWidget {
  final String url;

  const VideoMiniatura({
    super.key,
    required this.url,
  });

  @override
  State<VideoMiniatura> createState() =>
      _VideoMiniaturaState();
}

class _VideoMiniaturaState
    extends State<VideoMiniatura> {
  late VideoPlayerController controller;
  Future<void>? inicializando;

  @override
  void initState() {
    super.initState();

    controller =
        VideoPlayerController.networkUrl(
      Uri.parse(widget.url),
    );

    inicializando = controller.initialize();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void reproducir() {
    if (!controller.value.isInitialized) {
      return;
    }

    if (controller.value.isPlaying) {
      controller.pause();
    } else {
      controller.play();
    }

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: inicializando,
      builder: (context, snapshot) {
        if (snapshot.connectionState !=
            ConnectionState.done) {
          return Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius:
                  BorderRadius.circular(12),
            ),
            child: const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child:
                    CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              ),
            ),
          );
        }

        if (snapshot.hasError ||
            !controller.value.isInitialized) {
          return Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius:
                  BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.broken_image,
              color: Colors.grey,
              size: 32,
            ),
          );
        }

        return GestureDetector(
          onTap: reproducir,
          child: ClipRRect(
            borderRadius:
                BorderRadius.circular(12),
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 90,
                  height: 90,
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width:
                          controller
                              .value
                              .size
                              .width,
                      height:
                          controller
                              .value
                              .size
                              .height,
                      child:
                          VideoPlayer(
                        controller,
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color:
                        Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    controller
                            .value
                            .isPlaying
                        ? Icons.pause
                        : Icons.play_arrow,
                    color: Colors.white,
                    size: 25,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}