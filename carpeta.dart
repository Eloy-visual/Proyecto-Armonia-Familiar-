import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:file_picker/file_picker.dart';

class CarpetaScreen extends StatefulWidget {
  final int idEvento;
  final String nombreEvento;

  const CarpetaScreen({
    super.key,
    required this.idEvento,
    required this.nombreEvento,
    required String fechaEvento,
  });

  @override
  State<CarpetaScreen> createState() => _CarpetaScreenState();
}

class _CarpetaScreenState extends State<CarpetaScreen> {
  final supabase = Supabase.instance.client;

  static const String bucketArchivos = 'Archivos';

  List<Map<String, dynamic>> archivos = [];
  bool cargando = true;
  bool subiendoArchivos = false;
  String? error;

  @override
  void initState() {
    super.initState();
    cargarArchivos();
  }

  Future<void> cargarArchivos() async {
    if (!mounted) return;

    setState(() {
      cargando = true;
      error = null;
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

        final String nombre =
            rutaStorage.split('/').last;

        final String tipo = obtenerTipo(nombre);

        if (tipo == 'imagen' || tipo == 'video') {
          listaFinal.add({
            'id_archivo': archivo['id_archivo'],
            'nombre_archivo': nombre,
            'id_evento': archivo['id_evento'],
            'rutaStorage': rutaStorage,
            'url': url,
            'tipo': tipo,
          });
        }
      }

      if (!mounted) return;

      setState(() {
        archivos = listaFinal;
        cargando = false;
      });
    } on PostgrestException catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
        error = 'Error al consultar Archivos: ${e.message}';
      });
    } on StorageException catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
        error = 'Error de Storage: ${e.message}';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
        error = 'Error al cargar los archivos: $e';
      });
    }
  }

  String obtenerTipo(String nombre) {
    final extension =
        nombre.toLowerCase().split('.').last;

    if ([
      'jpg',
      'jpeg',
      'png',
      'gif',
      'webp',
      'bmp',
    ].contains(extension)) {
      return 'imagen';
    }

    if ([
      'mp4',
      'mov',
      'avi',
      'mkv',
      'webm',
      'm4v',
    ].contains(extension)) {
      return 'video';
    }

    return 'otro';
  }

  bool esImagen(Map<String, dynamic> archivo) {
    return archivo['tipo'] == 'imagen';
  }

  bool esVideo(Map<String, dynamic> archivo) {
    return archivo['tipo'] == 'video';
  }

  Future<void> anadirArchivos() async {
    if (subiendoArchivos) return;

    try {
      final resultado = await FilePicker.pickFiles(
        allowMultiple: true,
        withData: true,
        type: FileType.custom,
        allowedExtensions: [
          'jpg',
          'jpeg',
          'png',
          'gif',
          'webp',
          'bmp',
          'mp4',
          'mov',
          'avi',
          'mkv',
          'webm',
          'm4v',
        ],
      );

      if (resultado == null ||
          resultado.files.isEmpty) {
        return;
      }

      if (!mounted) return;

      setState(() {
        subiendoArchivos = true;
        error = null;
      });

      int archivosSubidos = 0;
      int archivosConError = 0;

      for (final archivo in resultado.files) {
        final String nombreOriginal =
            archivo.name.trim();

        if (nombreOriginal.isEmpty) {
          archivosConError++;
          continue;
        }

        final String extension =
            nombreOriginal.contains('.')
                ? nombreOriginal
                    .split('.')
                    .last
                    .toLowerCase()
                : '';

        final String tipo =
            obtenerTipo(nombreOriginal);

        if (tipo != 'imagen' && tipo != 'video') {
          archivosConError++;
          continue;
        }

        final bytes = archivo.bytes;

        if (bytes == null || bytes.isEmpty) {
          archivosConError++;
          continue;
        }

        final String rutaStorage =
            'eventos/${widget.idEvento}/$nombreOriginal';

        try {
          await supabase.storage
              .from(bucketArchivos)
              .uploadBinary(
                rutaStorage,
                bytes,
                fileOptions: FileOptions(
                  contentType: obtenerContentType(
                    extension,
                  ),
                  upsert: false,
                ),
              );

          await supabase
              .from('Archivos')
              .insert({
            'nombre_archivo': rutaStorage,
            'id_evento': widget.idEvento,
          });

          archivosSubidos++;
        } catch (e) {
          archivosConError++;
        }
      }

      if (!mounted) return;

      setState(() {
        subiendoArchivos = false;
      });

      await cargarArchivos();

      if (!mounted) return;

      if (archivosSubidos > 0 &&
          archivosConError == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              archivosSubidos == 1
                  ? 'Archivo añadido correctamente.'
                  : '$archivosSubidos archivos añadidos correctamente.',
            ),
            backgroundColor: Colors.green,
          ),
        );
      } else if (archivosSubidos > 0 &&
          archivosConError > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '$archivosSubidos archivos añadidos. '
              '$archivosConError no se pudieron añadir.',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No se ha podido añadir ningún archivo.',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        subiendoArchivos = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error al añadir los archivos: $e',
          ),
          backgroundColor: Colors.red,
        ),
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

  void abrirArchivo(
    Map<String, dynamic> archivo,
  ) {
    final String url =
        archivo['url']?.toString() ?? '';

    final String nombre =
        archivo['nombre_archivo']?.toString() ?? '';

    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se ha podido obtener el archivo.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VisorArchivoScreen(
          url: url,
          nombre: nombre,
          tipo: archivo['tipo']?.toString() ?? '',
        ),
      ),
    );
  }

  Future<void> eliminarArchivo(
    Map<String, dynamic> archivo,
  ) async {
    final String nombre =
        archivo['nombre_archivo']?.toString() ?? '';

    final bool confirmar =
        await showDialog<bool>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Text(
                'Eliminar archivo',
              ),
              content: Text(
                '¿Quieres eliminar "$nombre"?\n\n'
                'El archivo se eliminará de la base de datos y de Storage.',
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context, false);
                  },
                  child: const Text(
                    'Cancelar',
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    Navigator.pop(context, true);
                  },
                  child: const Text(
                    'Eliminar',
                  ),
                ),
              ],
            );
          },
        ) ??
        false;

    if (!confirmar) {
      return;
    }

    if (!mounted) return;

    final int idArchivo =
        int.parse(
          archivo['id_archivo'].toString(),
        );

    final String rutaStorage =
        archivo['rutaStorage']?.toString() ?? '';

    try {
      setState(() {
        cargando = true;
      });

      if (rutaStorage.isNotEmpty) {
        try {
          await supabase.storage
              .from(bucketArchivos)
              .remove([
                rutaStorage,
              ]);
        } catch (_) {}
      }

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
              elemento['id_archivo'].toString() ==
              idArchivo.toString(),
        );
        cargando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Archivo eliminado correctamente.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error al eliminar el archivo: ${e.message}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } on StorageException catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error de Storage: ${e.message}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error al eliminar el archivo: $e',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget construirMiniatura(
    Map<String, dynamic> archivo,
  ) {
    final String url =
        archivo['url']?.toString() ?? '';

    if (url.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Center(
          child: Icon(
            Icons.broken_image_outlined,
            color: Colors.grey,
            size: 35,
          ),
        ),
      );
    }

    if (esImagen(archivo)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.network(
          url,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          loadingBuilder:
              (context, child, loadingProgress) {
            if (loadingProgress == null) {
              return child;
            }

            return Container(
              color: Colors.grey.shade100,
              child: const Center(
                child: SizedBox(
                  width: 25,
                  height: 25,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                ),
              ),
            );
          },
          errorBuilder:
              (context, error, stackTrace) {
            return Container(
              color: Colors.grey.shade200,
              child: const Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  color: Colors.grey,
                  size: 35,
                ),
              ),
            );
          },
        ),
      );
    }

    if (esVideo(archivo)) {
      return VideoMiniaturaGaleria(
        url: url,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Center(
        child: Icon(
          Icons.insert_drive_file_outlined,
          color: Colors.grey,
          size: 35,
        ),
      ),
    );
  }

  Widget construirGaleria() {
    if (archivos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.photo_library_outlined,
              size: 70,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 15),
            const Text(
              'No hay archivos en este evento.',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(18),
      gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1,
      ),
      itemCount: archivos.length,
      itemBuilder: (context, index) {
        final archivo = archivos[index];

        return GestureDetector(
          onTap: () {
            abrirArchivo(archivo);
          },
          child: Stack(
            children: [
              Positioned.fill(
                child: construirMiniatura(archivo),
              ),
              if (esVideo(archivo))
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(
                      vertical: 5,
                      horizontal: 6,
                    ),
                    decoration:
                        const BoxDecoration(
                      color: Colors.black54,
                      borderRadius:
                          BorderRadius.only(
                        bottomLeft:
                            Radius.circular(14),
                        bottomRight:
                            Radius.circular(14),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: const [
                        Icon(
                          Icons.play_arrow,
                          color: Colors.white,
                          size: 18,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Vídeo',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                top: 8,
                right: 8,
                child: Material(
                  color: Colors.red,
                  shape: const CircleBorder(),
                  elevation: 3,
                  child: InkWell(
                    customBorder:
                        const CircleBorder(),
                    onTap: () {
                      eliminarArchivo(archivo);
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(
                        Icons.delete_outline,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Colors.black,
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: Text(
          widget.nombreEvento,
          style: const TextStyle(
            color: Colors.blue,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: cargando
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(25),
                    child: Column(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 60,
                        ),
                        const SizedBox(height: 15),
                        Text(
                          error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : construirGaleria(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed:
            subiendoArchivos ? null : anadirArchivos,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        icon: subiendoArchivos
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.add),
        label: Text(
          subiendoArchivos
              ? 'Subiendo...'
              : 'Añadir archivos',
        ),
      ),
    );
  }
}

class VideoMiniaturaGaleria extends StatefulWidget {
  final String url;

  const VideoMiniaturaGaleria({
    super.key,
    required this.url,
  });

  @override
  State<VideoMiniaturaGaleria> createState() =>
      _VideoMiniaturaGaleriaState();
}

class _VideoMiniaturaGaleriaState
    extends State<VideoMiniaturaGaleria> {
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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: inicializando,
      builder: (context, snapshot) {
        if (snapshot.connectionState !=
            ConnectionState.done) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius:
                  BorderRadius.circular(14),
            ),
            child: const Center(
              child: SizedBox(
                width: 25,
                height: 25,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              ),
            ),
          );
        }

        if (snapshot.hasError ||
            !controller.value.isInitialized) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius:
                  BorderRadius.circular(14),
            ),
            child: const Center(
              child: Icon(
                Icons.video_library_outlined,
                color: Colors.grey,
                size: 38,
              ),
            ),
          );
        }

        return ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width:
                        controller.value.size.width,
                    height:
                        controller.value.size.height,
                    child: VideoPlayer(controller),
                  ),
                ),
              ),
              Container(
                width: 45,
                height: 45,
                decoration:
                    const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class VisorArchivoScreen extends StatefulWidget {
  final String url;
  final String nombre;
  final String tipo;

  const VisorArchivoScreen({
    super.key,
    required this.url,
    required this.nombre,
    required this.tipo,
  });

  @override
  State<VisorArchivoScreen> createState() =>
      _VisorArchivoScreenState();
}

class _VisorArchivoScreenState
    extends State<VisorArchivoScreen> {
  VideoPlayerController? controller;
  Future<void>? inicializando;

  @override
  void initState() {
    super.initState();

    if (widget.tipo == 'video') {
      controller =
          VideoPlayerController.networkUrl(
        Uri.parse(widget.url),
      );

      inicializando = controller!.initialize();
    }
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  void cambiarReproduccion() {
    if (controller == null ||
        !controller!.value.isInitialized) {
      return;
    }

    if (controller!.value.isPlaying) {
      controller!.pause();
    } else {
      controller!.play();
    }

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.nombre,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Center(
        child: widget.tipo == 'imagen'
            ? InteractiveViewer(
                minScale: 0.5,
                maxScale: 4,
                child: Image.network(
                  widget.url,
                  fit: BoxFit.contain,
                  loadingBuilder:
                      (context, child, progress) {
                    if (progress == null) {
                      return child;
                    }

                    return const CircularProgressIndicator(
                      color: Colors.white,
                    );
                  },
                  errorBuilder:
                      (context, error, stackTrace) {
                    return const Column(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.broken_image,
                          color: Colors.white,
                          size: 70,
                        ),
                        SizedBox(height: 15),
                        Text(
                          'No se ha podido cargar la imagen.',
                          style: TextStyle(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              )
            : FutureBuilder(
                future: inicializando,
                builder: (context, snapshot) {
                  if (snapshot.connectionState !=
                      ConnectionState.done) {
                    return const CircularProgressIndicator(
                      color: Colors.white,
                    );
                  }

                  if (snapshot.hasError ||
                      controller == null ||
                      !controller!
                          .value
                          .isInitialized) {
                    return const Column(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.video_library_outlined,
                          color: Colors.white,
                          size: 70,
                        ),
                        SizedBox(height: 15),
                        Text(
                          'No se ha podido reproducir el vídeo.',
                          style: TextStyle(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    );
                  }

                  return GestureDetector(
                    onTap: cambiarReproduccion,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AspectRatio(
                          aspectRatio:
                              controller!
                                  .value
                                  .aspectRatio,
                          child: VideoPlayer(
                            controller!,
                          ),
                        ),
                        Container(
                          width: 65,
                          height: 65,
                          decoration:
                              const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            controller!
                                    .value
                                    .isPlaying
                                ? Icons.pause
                                : Icons.play_arrow,
                            color: Colors.white,
                            size: 40,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}