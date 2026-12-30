import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:proyecto_practicas/carpeta.dart';
import 'package:proyecto_practicas/eventos.dart';
import 'package:proyecto_practicas/grupo.dart';
import 'package:proyecto_practicas/listas.dart';

class GaleriaScreen extends StatefulWidget {
  final String codigoGrupo;
  final String nombreGrupo;
  final String idUsuario;

  const GaleriaScreen({
    super.key,
    this.codigoGrupo = '',
    this.nombreGrupo = '',
    this.idUsuario = '',
  });

  @override
  State<GaleriaScreen> createState() => _GaleriaScreenState();
}

class _GaleriaScreenState extends State<GaleriaScreen> {
  int indiceSeleccionado = 3;

  List<Map<String, dynamic>> carpetas = [];
  bool cargando = true;
  bool creandoCarpeta = false;
  String? error;

  @override
  void initState() {
    super.initState();
    cargarEventosConArchivos();
  }

  Future<void> cargarEventosConArchivos() async {
    if (!mounted) return;

    setState(() {
      cargando = true;
      error = null;
    });

    try {
      final supabase = Supabase.instance.client;
      final codigoGrupo = widget.codigoGrupo.trim();

      if (codigoGrupo.isEmpty) {
        if (!mounted) return;

        setState(() {
          carpetas = [];
          cargando = false;
          error = 'No se ha recibido el código del grupo.';
        });

        return;
      }

      final respuestaEventos = await supabase
          .from('Eventos')
          .select(
            'id_evento, nombre, fecha_evento, ubicacion_evento, codigo_grupo, es_carpeta',
          )
          .eq('codigo_grupo', codigoGrupo);

      final eventos =
          List<Map<String, dynamic>>.from(respuestaEventos);

      if (eventos.isEmpty) {
        if (!mounted) return;

        setState(() {
          carpetas = [];
          cargando = false;
        });

        return;
      }

      final List<int> idsEventos = [];

      for (final evento in eventos) {
        final id = evento['id_evento'];

        if (id != null) {
          final idEntero = id is int
              ? id
              : int.tryParse(id.toString());

          if (idEntero != null) {
            idsEventos.add(idEntero);
          }
        }
      }

      final Map<int, int> cantidadArchivos = {};

      if (idsEventos.isNotEmpty) {
        const int tamanoPagina = 1000;
        int desde = 0;

        while (true) {
          final respuestaArchivos = await supabase
              .from('Archivos')
              .select('id_archivo, id_evento')
              .inFilter('id_evento', idsEventos)
              .range(
                desde,
                desde + tamanoPagina - 1,
              );

          final archivos =
              List<Map<String, dynamic>>.from(
            respuestaArchivos,
          );

          for (final archivo in archivos) {
            final id = archivo['id_evento'];

            if (id != null) {
              final idEntero = id is int
                  ? id
                  : int.tryParse(id.toString());

              if (idEntero != null) {
                cantidadArchivos[idEntero] =
                    (cantidadArchivos[idEntero] ?? 0) + 1;
              }
            }
          }

          if (archivos.length < tamanoPagina) {
            break;
          }

          desde += tamanoPagina;
        }
      }

      final List<Map<String, dynamic>> eventosMostrar = [];

      for (final evento in eventos) {
        final id = evento['id_evento'];

        if (id == null) {
          continue;
        }

        final idEvento = id is int
            ? id
            : int.tryParse(id.toString());

        if (idEvento == null) {
          continue;
        }

        final esCarpeta = evento['es_carpeta'] == true;

        final cantidad = cantidadArchivos[idEvento] ?? 0;

        if (esCarpeta || cantidad > 0) {
          eventosMostrar.add({
            ...evento,
            'id_evento': idEvento,
            'cantidad_archivos': cantidad,
          });
        }
      }

      eventosMostrar.sort((a, b) {
        final fechaA =
            a['fecha_evento']?.toString() ?? '';
        final fechaB =
            b['fecha_evento']?.toString() ?? '';

        return fechaA.compareTo(fechaB);
      });

      if (!mounted) return;

      setState(() {
        carpetas = eventosMostrar;
        cargando = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
        carpetas = [];
        error = 'Error al cargar los archivos:\n$e';
      });
    }
  }

  Future<void> crearCarpeta() async {
    if (creandoCarpeta) return;

    final nombreController = TextEditingController();
    DateTime fechaSeleccionada = DateTime.now();

    final resultado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text(
                'Crear carpeta',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nombreController,
                    autofocus: true,
                    textCapitalization:
                        TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: 'Nombre de la carpeta',
                      hintText: 'Ej. Vacaciones',
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.calendar_today,
                      color: Color(0xff1686D9),
                    ),
                    title: const Text('Fecha'),
                    subtitle: Text(
                      obtenerFecha(
                        fechaSeleccionada.toIso8601String(),
                      ),
                    ),
                    onTap: () async {
                      final fecha = await showDatePicker(
                        context: context,
                        initialDate: fechaSeleccionada,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );

                      if (fecha != null) {
                        setStateDialog(() {
                          fechaSeleccionada = fecha;
                        });
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final nombre =
                        nombreController.text.trim();

                    if (nombre.isEmpty) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Introduce un nombre para la carpeta.',
                          ),
                        ),
                      );
                      return;
                    }

                    try {
                      final supabase =
                          Supabase.instance.client;

                      final existente = await supabase
                          .from('Eventos')
                          .select('id_evento')
                          .eq(
                            'codigo_grupo',
                            widget.codigoGrupo.trim(),
                          )
                          .eq('nombre', nombre)
                          .eq('es_carpeta', true)
                          .maybeSingle();

                      if (existente != null) {
                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context)
                            .showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Ya existe una carpeta con ese nombre.',
                            ),
                          ),
                        );

                        return;
                      }

                      await supabase
                          .from('Eventos')
                          .insert({
                        'nombre': nombre,
                        'fecha_evento': fechaSeleccionada
                            .toIso8601String()
                            .split('T')[0],
                        'codigo_grupo':
                            widget.codigoGrupo.trim(),
                        'es_carpeta': true,
                      });

                      if (!context.mounted) return;

                      Navigator.pop(dialogContext, true);
                    } catch (e) {
                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context)
                          .showSnackBar(
                        SnackBar(
                          content: Text(
                            'No se pudo crear la carpeta: $e',
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text('Crear'),
                ),
              ],
            );
          },
        );
      },
    );

    nombreController.dispose();

    if (resultado == true) {
      await cargarEventosConArchivos();
    }
  }

  void abrirCarpeta(Map<String, dynamic> evento) {
    final dynamic id = evento['id_evento'];

    final int? idEvento = id is int
        ? id
        : int.tryParse(id?.toString() ?? '');

    if (idEvento == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se ha podido obtener el ID del evento.',
          ),
        ),
      );
      return;
    }

    final nombreEvento =
        evento['nombre']?.toString().trim();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CarpetaScreen(
          idEvento: idEvento,
          nombreEvento:
              nombreEvento?.isNotEmpty == true
                  ? nombreEvento!
                  : 'Evento',
          fechaEvento: obtenerFecha(
            evento['fecha_evento'],
          ),
        ),
      ),
    );
  }

  String obtenerFecha(dynamic fecha) {
    if (fecha == null || fecha.toString().isEmpty) {
      return '';
    }

    try {
      final fechaConvertida =
          DateTime.parse(fecha.toString());

      return '${fechaConvertida.day.toString().padLeft(2, '0')}/'
          '${fechaConvertida.month.toString().padLeft(2, '0')}/'
          '${fechaConvertida.year}';
    } catch (_) {
      return fecha.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F7FA),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xff1686D9),
        onPressed:
            creandoCarpeta ? null : crearCarpeta,
        child: creandoCarpeta
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(
                Icons.add,
                color: Colors.white,
              ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Color(0xff1686D9),
                    ),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Archivos',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xff1686D9),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(25, 12, 25, 15),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Carpetas de Archivos de imagen y video',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        color: Color(0xff333333),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _contenido(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        height: 70,
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Color(0x15000000),
              blurRadius: 8,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: indiceSeleccionado,
          onDestinationSelected: (index) {
            setState(() {
              indiceSeleccionado = index;
            });

            switch (index) {
              case 0:
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => GrupoScreen(
                      codigoGrupo: widget.codigoGrupo,
                      nombreGrupo: widget.nombreGrupo,
                      idUsuario:
                          int.tryParse(widget.idUsuario) ?? 0,
                      codigo: '',
                      nombre: '',
                    ),
                  ),
                );
                break;

              case 1:
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EventosScreen(
                      codigoGrupo: widget.codigoGrupo,
                      nombreGrupo: widget.nombreGrupo,
                      idUsuario:
                          int.tryParse(widget.idUsuario) ?? 0,
                    ),
                  ),
                );
                break;

              case 2:
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ListasScreen(
                      codigoGrupo: widget.codigoGrupo,
                      nombreGrupo: widget.nombreGrupo,
                      idUsuario:
                          int.tryParse(widget.idUsuario) ?? 0,
                    ),
                  ),
                );
                break;

              case 3:
                break;
            }
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home),
              label: 'Inicio',
            ),
            NavigationDestination(
              icon: Icon(Icons.event),
              label: 'Eventos',
            ),
            NavigationDestination(
              icon: Icon(Icons.list_alt),
              label: 'Listas',
            ),
            NavigationDestination(
              icon: Icon(Icons.folder),
              label: 'Archivos',
            ),
          ],
        ),
      ),
    );
  }

  Widget _contenido() {
    if (cargando) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xff1686D9),
        ),
      );
    }

    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment:
                MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 55,
                color: Color(0xff1686D9),
              ),
              const SizedBox(height: 15),
              Text(
                error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Color(0xff333333),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: cargarEventosConArchivos,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      const Color(0xff1686D9),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (carpetas.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment:
                MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add,
                size: 70,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 15),
              const Text(
                'No hay carpetas ni eventos con archivos',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Color(0xff333333),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Pulsa el botón + para crear una carpeta.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xff777777),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: const Color(0xff1686D9),
      onRefresh: cargarEventosConArchivos,
      child: ListView.builder(
        padding:
            const EdgeInsets.fromLTRB(25, 5, 25, 20),
        itemCount: carpetas.length,
        itemBuilder: (context, index) {
          final evento = carpetas[index];

          final nombre =
              evento['nombre']?.toString().trim().isNotEmpty ==
                      true
                  ? evento['nombre'].toString()
                  : 'Evento sin nombre';

          final cantidad =
              evento['cantidad_archivos'] is int
                  ? evento['cantidad_archivos'] as int
                  : int.tryParse(
                        evento['cantidad_archivos']
                                ?.toString() ??
                            '',
                      ) ??
                      0;

          final fecha = obtenerFecha(
            evento['fecha_evento'],
          );

          final esCarpeta =
              evento['es_carpeta'] == true;

          return GestureDetector(
            onTap: () {
              abrirCarpeta(evento);
            },
            child: Container(
              margin:
                  const EdgeInsets.only(bottom: 18),
              child: Row(
                children: [
                  Container(
                    width: 105,
                    height: 105,
                    decoration: BoxDecoration(
                      color:
                          const Color(0xffE9ECF5),
                      borderRadius:
                          BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Icon(
                        esCarpeta
                            ? Icons.folder
                            : Icons.photo_library,
                        size: 55,
                        color:
                            const Color(0xff1686D9),
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              esCarpeta
                                  ? Icons.folder
                                  : Icons.photo_library,
                              size: 18,
                              color:
                                  const Color(0xff1686D9),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              esCarpeta
                                  ? 'Carpeta'
                                  : 'Evento',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight:
                                    FontWeight.w500,
                                color:
                                    Color(0xff1686D9),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Text(
                          nombre,
                          maxLines: 2,
                          overflow:
                              TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight:
                                FontWeight.w600,
                            color:
                                Color(0xff333333),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$cantidad ${cantidad == 1 ? 'archivo' : 'archivos'}'
                          '${fecha.isNotEmpty ? ' · $fecha' : ''}',
                          style: const TextStyle(
                            fontSize: 13,
                            color:
                                Color(0xff777777),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: Color(0xffAAAAAA),
                    size: 25,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}