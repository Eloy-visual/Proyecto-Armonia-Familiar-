import 'package:flutter/material.dart';
import 'package:calendar_date_picker2/calendar_date_picker2.dart';
import 'package:proyecto_practicas/galeria.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:proyecto_practicas/editarEvento.dart';
import 'package:proyecto_practicas/grupo.dart';
import 'package:proyecto_practicas/listas.dart';

class EventosScreen extends StatefulWidget {
  final String codigoGrupo;
  final String nombreGrupo;
  final int idUsuario;

  const EventosScreen({
    super.key,
    required this.codigoGrupo,
    required this.nombreGrupo,
    required this.idUsuario,
  });

  @override
  State<EventosScreen> createState() => _EventosScreenState();
}

class _EventosScreenState extends State<EventosScreen> {
  final supabase = Supabase.instance.client;

  List<DateTime?> _dates = [DateTime.now()];

  List<Map<String, dynamic>> eventos = [];

  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarEventos();
  }

  Future<void> cargarEventos() async {
    if (!mounted) return;

    setState(() {
      cargando = true;
    });

    try {
      final String codigo = widget.codigoGrupo.trim();

      if (codigo.isEmpty) {
        throw Exception(
          'No se ha recibido el código del grupo.',
        );
      }

      final respuesta = await supabase
          .from('Eventos')
          .select(
            'id_evento, nombre, fecha_evento, ubicacion_evento, codigo_grupo',
          )
          .eq(
            'codigo_grupo',
            codigo,
          )
          .not(
            'ubicacion_evento',
            'is',
            null,
          )
          .order(
            'fecha_evento',
            ascending: true,
          );

      if (!mounted) return;

      setState(() {
        eventos = List<Map<String, dynamic>>.from(respuesta)
            .where((evento) {
          final ubicacion =
              evento['ubicacion_evento']?.toString().trim() ?? '';
          return ubicacion.isNotEmpty;
        }).toList();

        cargando = false;
      });
    } on PostgrestException catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error de Supabase: ${e.message}',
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
            'Error al cargar eventos: $e',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> abrirCrearEvento() async {
    final TextEditingController nombreController =
        TextEditingController();

    final TextEditingController ubicacionController =
        TextEditingController();

    DateTime? fechaSeleccionada =
        _dates.first ?? DateTime.now();

    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, actualizarDialogo) {
            return AlertDialog(
              title: const Text('Crear evento'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nombreController,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del evento',
                        hintText: 'Ejemplo: Cumpleaños',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: ubicacionController,
                      decoration: const InputDecoration(
                        labelText: 'Ubicación',
                        hintText: 'Ejemplo: Casa familiar',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final DateTime? fecha =
                            await showDatePicker(
                          context: dialogContext,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );

                        if (fecha != null) {
                          actualizarDialogo(() {
                            fechaSeleccionada = fecha;
                          });
                        }
                      },
                      icon: const Icon(Icons.calendar_month),
                      label: Text(
                        'Fecha: ${fechaSeleccionada!.day.toString().padLeft(2, '0')}/'
                        '${fechaSeleccionada!.month.toString().padLeft(2, '0')}/'
                        '${fechaSeleccionada!.year}',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final nombre =
                        nombreController.text.trim();

                    if (nombre.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Introduce el nombre del evento.',
                          ),
                        ),
                      );
                      return;
                    }

                    final fecha = fechaSeleccionada!;

                    Navigator.pop(
                      dialogContext,
                      {
                        'nombre': nombre,
                        'ubicacion':
                            ubicacionController.text.trim(),
                        'fecha':
                            '${fecha.year}-'
                            '${fecha.month.toString().padLeft(2, '0')}-'
                            '${fecha.day.toString().padLeft(2, '0')}',
                        'fechaSeleccionada': fecha,
                      },
                    );
                  },
                  child: const Text('Crear evento'),
                ),
              ],
            );
          },
        );
      },
    );

    nombreController.dispose();
    ubicacionController.dispose();

    if (resultado == null) {
      return;
    }

    try {
      await supabase.from('Eventos').insert({
        'nombre': resultado['nombre'],
        'fecha_evento': resultado['fecha'],
        'ubicacion_evento':
            (resultado['ubicacion'] as String).isEmpty
                ? null
                : resultado['ubicacion'],
        'codigo_grupo': widget.codigoGrupo.trim(),
      });

      if (!mounted) return;

      setState(() {
        _dates = [
          resultado['fechaSeleccionada'] as DateTime
        ];
      });

      await cargarEventos();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Evento creado correctamente'),
          backgroundColor: Colors.green,
        ),
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error al crear el evento: ${e.message}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error de conexión: $e',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> eliminarEvento(int idEvento) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Eliminar evento',
          ),
          content: const Text(
            '¿Seguro que quieres eliminar este evento?',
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

    try {
      await supabase
          .from('Eventos')
          .delete()
          .eq(
            'id_evento',
            idEvento,
          );

      if (!mounted) return;

      await cargarEventos();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Evento eliminado correctamente',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error al eliminar: ${e.message}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String formatearFecha(String? fecha) {
    if (fecha == null || fecha.isEmpty) {
      return 'Sin fecha';
    }

    try {
      final date = DateTime.parse(fecha);

      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    } catch (_) {
      return fecha;
    }
  }

  String fechaParaCalendario(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Set<String> obtenerFechasEventos() {
    final Set<String> fechas = {};

    for (final evento in eventos) {
      final fecha = evento['fecha_evento'];

      if (fecha == null) {
        continue;
      }

      try {
        final date = DateTime.parse(
          fecha.toString(),
        );

        fechas.add(
          fechaParaCalendario(date),
        );
      } catch (_) {}
    }

    return fechas;
  }

  @override
  Widget build(BuildContext context) {
    final fechasEventos = obtenerFechasEventos();

    return Scaffold(
      backgroundColor: const Color(0xffF5F7FA),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue,
        elevation: 8,
        onPressed: abrirCrearEvento,
        child: const Icon(
          Icons.add,
          color: Colors.white,
          size: 32,
        ),
      ),
      floatingActionButtonLocation:
          FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: NavigationBar(
        selectedIndex: 1,
        onDestinationSelected: (index) {
          if (index == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => GrupoScreen(
                  codigoGrupo: widget.codigoGrupo,
                  nombreGrupo: widget.nombreGrupo,
                  codigo: widget.codigoGrupo,
                  nombre: widget.nombreGrupo,
                  idUsuario: widget.idUsuario,
                ),
              ),
            );
          }

          if (index == 2) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => ListasScreen(
                  codigoGrupo: widget.codigoGrupo,
                  nombreGrupo: widget.nombreGrupo,
                  idUsuario: widget.idUsuario,
                ),
              ),
            );
          }

          if (index == 3) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => GaleriaScreen(
                  codigoGrupo: widget.codigoGrupo,
                  nombreGrupo: widget.nombreGrupo,
                  idUsuario: widget.idUsuario.toString(),
                ),
              ),
            );
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.event),
            selectedIcon: Icon(Icons.event),
            label: 'Eventos',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt),
            label: 'Listas',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Archivos',
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 22,
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(
                      Icons.arrow_back,
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        widget.nombreGrupo,
                        style: const TextStyle(
                          color: Colors.blue,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(
                    width: 48,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: cargando
                    ? const Center(
                        child: CircularProgressIndicator(),
                      )
                    : RefreshIndicator(
                        onRefresh: cargarEventos,
                        child: ListView(
                          padding: const EdgeInsets.only(
                            bottom: 100,
                          ),
                          children: [
                            const Text(
                              'Calendario',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(20),
                              ),
                              child: Padding(
                                padding:
                                    const EdgeInsets.all(10),
                                child: CalendarDatePicker2(
                                  config:
                                      CalendarDatePicker2Config(
                                    calendarType:
                                        CalendarDatePicker2Type
                                            .single,
                                    selectedDayHighlightColor:
                                        Colors.blue,
                                    selectedDayTextStyle:
                                        const TextStyle(
                                      color: Colors.white,
                                      fontWeight:
                                          FontWeight.bold,
                                    ),
                                    weekdayLabelTextStyle:
                                        const TextStyle(
                                      fontWeight:
                                          FontWeight.bold,
                                    ),
                                    controlsTextStyle:
                                        const TextStyle(
                                      fontSize: 17,
                                      fontWeight:
                                          FontWeight.bold,
                                    ),
                                    dayBuilder: ({
                                      required date,
                                      decoration,
                                      isDisabled,
                                      isSelected,
                                      isToday,
                                      textStyle,
                                    }) {
                                      final fecha =
                                          fechaParaCalendario(
                                        date,
                                      );

                                      final tieneEvento =
                                          fechasEventos.contains(
                                        fecha,
                                      );

                                      return Container(
                                        decoration:
                                            BoxDecoration(
                                          shape:
                                              BoxShape.circle,
                                          color:
                                              isSelected ==
                                                      true
                                                  ? Colors.blue
                                                  : tieneEvento
                                                      ? Colors
                                                          .green
                                                          .withOpacity(
                                                          0.20,
                                                        )
                                                      : null,
                                        ),
                                        child: Center(
                                          child: Text(
                                            '${date.day}',
                                            style:
                                                isSelected ==
                                                        true
                                                    ? const TextStyle(
                                                        color:
                                                            Colors.white,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      )
                                                    : tieneEvento
                                                        ? const TextStyle(
                                                            color:
                                                                Colors.green,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          )
                                                        : textStyle,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  value: _dates,
                                  onValueChanged: (dates) {
                                    setState(() {
                                      _dates = dates;
                                    });
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Eventos de ${widget.nombreGrupo}',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (eventos.isEmpty)
                              const Padding(
                                padding: EdgeInsets.only(
                                  top: 60,
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.event_available,
                                      size: 60,
                                      color: Colors.grey,
                                    ),
                                    SizedBox(height: 15),
                                    Text(
                                      'No hay eventos para este grupo.',
                                      style: TextStyle(
                                        fontSize: 17,
                                        color: Colors.grey,
                                      ),
                                      textAlign:
                                          TextAlign.center,
                                    ),
                                  ],
                                ),
                              )
                            else
                              ...eventos.map((eventoData) {
                                final dynamic id =
                                    eventoData['id_evento'];

                                final int idEvento =
                                    id is int
                                        ? id
                                        : int.parse(
                                            id.toString(),
                                          );

                                final String nombre =
                                    eventoData['nombre']
                                            ?.toString() ??
                                        'Evento';

                                final String fecha =
                                    formatearFecha(
                                  eventoData['fecha_evento']
                                      ?.toString(),
                                );

                                final String lugar =
                                    eventoData[
                                                'ubicacion_evento']
                                            ?.toString()
                                            .trim() ??
                                        '';

                                return evento(
                                  context,
                                  idEvento,
                                  nombre,
                                  widget.nombreGrupo,
                                  fecha,
                                  lugar,
                                );
                              }),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget evento(
    BuildContext context,
    int idEvento,
    String titulo,
    String grupo,
    String fecha,
    String lugar,
  ) {
    return Card(
      margin: const EdgeInsets.only(
        bottom: 15,
      ),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule,
                        size: 18,
                      ),
                      const SizedBox(width: 5),
                      Text(fecha),
                      const SizedBox(width: 18),
                      const Icon(
                        Icons.location_on_outlined,
                        size: 18,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(lugar),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        EditarEventoScreen(
                      codigoGrupo: widget.codigoGrupo,
                      idEvento: idEvento,
                    ),
                  ),
                );

                cargarEventos();
              },
              icon: const Icon(
                Icons.edit_outlined,
              ),
            ),
            IconButton(
              onPressed: () {
                eliminarEvento(idEvento);
              },
              icon: const Icon(
                Icons.delete_outline,
                color: Colors.red,
              ),
            ),
          ],
        ),
      ),
    );
  }
}