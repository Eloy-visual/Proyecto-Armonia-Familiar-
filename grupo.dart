import 'package:flutter/material.dart';
import 'package:proyecto_practicas/galeria.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:proyecto_practicas/eventos.dart';
import 'package:proyecto_practicas/homeScreen.dart';
import 'package:proyecto_practicas/listas.dart';

class GrupoScreen extends StatefulWidget {
  final String codigoGrupo;
  final String nombreGrupo;
  final String codigo;
  final String nombre;
  final int idUsuario;

  const GrupoScreen({
    super.key,
    required this.codigoGrupo,
    required this.nombreGrupo,
    required this.codigo,
    required this.nombre,
    required this.idUsuario,
  });

  @override
  State<GrupoScreen> createState() => _GrupoScreenState();
}

class _GrupoScreenState extends State<GrupoScreen> {
  int selectedIndex = 0;

  String nombreGrupo = '';
  List<Map<String, dynamic>> eventosPendientes = [];

  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarDatosGrupo();
  }

  Future<void> cargarDatosGrupo() async {
    try {
      final supabase = Supabase.instance.client;

      final String codigoGrupo = widget.codigoGrupo.isNotEmpty
          ? widget.codigoGrupo
          : widget.codigo;

      final grupo = await supabase
          .from('Grupo')
          .select('codigo, nombre')
          .eq('codigo', codigoGrupo)
          .maybeSingle();

      if (grupo != null) {
        nombreGrupo = grupo['nombre']?.toString() ?? '';
      } else {
        nombreGrupo = widget.nombreGrupo.isNotEmpty
            ? widget.nombreGrupo
            : widget.nombre;
      }

      final DateTime ahora = DateTime.now();

      final String fechaHoy =
          '${ahora.year}-'
          '${ahora.month.toString().padLeft(2, '0')}-'
          '${ahora.day.toString().padLeft(2, '0')}';

      final eventos = await supabase
          .from('Eventos')
          .select(
            'id_evento, nombre, fecha_evento, '
            'ubicacion_evento, codigo_grupo',
          )
          .eq('codigo_grupo', codigoGrupo)
          .gte('fecha_evento', fechaHoy)
          .order('fecha_evento', ascending: true);

      if (!mounted) return;

      setState(() {
        eventosPendientes =
            List<Map<String, dynamic>>.from(eventos);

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

      print('ERROR SUPABASE');
      print('Código: ${e.code}');
      print('Mensaje: ${e.message}');
      print('Detalles: ${e.details}');
      print('Hint: ${e.hint}');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error al cargar el grupo: $e',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String obtenerFecha(String? fecha) {
    if (fecha == null || fecha.isEmpty) {
      return '';
    }

    try {
      final date = DateTime.parse(fecha);

      final dia =
          date.day.toString().padLeft(2, '0');

      final mes =
          date.month.toString().padLeft(2, '0');

      return '$dia/$mes/${date.year}';
    } catch (e) {
      return fecha;
    }
  }

  void volverHome() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => HomeScreen(
          idUsuario: widget.idUsuario,
        ),
      ),
    );
  }

  String obtenerMes(int mes) {
    const meses = [
      '',
      'ENE',
      'FEB',
      'MAR',
      'ABR',
      'MAY',
      'JUN',
      'JUL',
      'AGO',
      'SEP',
      'OCT',
      'NOV',
      'DIC',
    ];

    return meses[mes];
  }

  @override
  Widget build(BuildContext context) {
    final cantidadEventos =
        eventosPendientes.length;

    return Scaffold(
      backgroundColor: const Color(0xffF5F7FA),

      body: SafeArea(
        child: Column(
          children: [

            Expanded(
              child: cargando
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(24),

                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [

                          SizedBox(
                            height: 70,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [

                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: IconButton(
                                    onPressed: volverHome,
                                    icon: const Icon(
                                      Icons.arrow_back,
                                    ),
                                  ),
                                ),

                                Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      nombreGrupo,
                                      textAlign:
                                          TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.blue,
                                        fontSize: 19,
                                        fontWeight:
                                            FontWeight.bold,
                                      ),
                                    ),

                                    const SizedBox(height: 5),

                                    if (widget.codigoGrupo.isNotEmpty)
                                      Text(
                                        'Grupo: ${widget.codigoGrupo}',
                                        textAlign:
                                            TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.grey,
                                          fontSize: 15,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 20),

                          const Center(
                            child: Text(
                              "¡Hola de nuevo!",
                              style: TextStyle(
                                fontSize: 34,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                              textAlign:
                                  TextAlign.center,
                            ),
                          ),

                          const SizedBox(height: 10),

                          Center(
                            child: Text(
                              cantidadEventos == 0
                                  ? "No tienes eventos pendientes."
                                  : cantidadEventos == 1
                                      ? "Tienes 1 evento pendiente."
                                      : "Tienes $cantidadEventos eventos pendientes.",
                              textAlign:
                                  TextAlign.center,
                              style:
                                  const TextStyle(
                                color: Colors.black54,
                                fontSize: 16,
                              ),
                            ),
                          ),

                          const SizedBox(height: 40),

                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics:
                                const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 20,
                            crossAxisSpacing: 20,
                            childAspectRatio: 1.2,

                            children: [

                              menu(
                                Icons.event,
                                Colors.green,
                                "Eventos",
                                () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          EventosScreen(
                                        codigoGrupo:
                                            widget.codigoGrupo,
                                        nombreGrupo:
                                            nombreGrupo,
                                        idUsuario:
                                            widget.idUsuario,
                                      ),
                                    ),
                                  ).then((_) {
                                    cargarDatosGrupo();
                                  });
                                },
                              ),

                              menu(
                                Icons.list_alt,
                                Colors.orange,
                                "Listas",
                                () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          ListasScreen(
                                        codigoGrupo:
                                            widget.codigoGrupo,
                                        nombreGrupo:
                                            nombreGrupo,
                                        idUsuario:
                                            widget.idUsuario,
                                      ),
                                    ),
                                  );
                                },
                              ),

                              menu(
                                Icons.folder,
                                Colors.deepPurple,
                                "Archivos",
                                () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          GaleriaScreen(
                                        codigoGrupo:
                                            widget.codigoGrupo,
                                        nombreGrupo:
                                            widget.nombreGrupo,
                                        idUsuario: widget
                                            .idUsuario
                                            .toString(),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),

                          const SizedBox(height: 35),

                          const Center(
                            child: Text(
                              "Próximos Eventos",
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                          ),

                          const SizedBox(height: 25),

                          if (eventosPendientes.isEmpty)
                            Container(
                              width: double.infinity,
                              padding:
                                  const EdgeInsets.all(25),

                              decoration:
                                  BoxDecoration(
                                color: Colors.white,
                                borderRadius:
                                    BorderRadius.circular(
                                  18,
                                ),
                              ),

                              child: const Column(
                                children: [

                                  Icon(
                                    Icons.event,
                                    color: Colors.green,
                                    size: 50,
                                  ),

                                  SizedBox(height: 12),

                                  Text(
                                    "No hay eventos pendientes",
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight:
                                          FontWeight.bold,
                                    ),
                                  ),

                                  SizedBox(height: 5),

                                  Text(
                                    "Todo está organizado por ahora.",
                                    style: TextStyle(
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ...eventosPendientes.map(
                              (eventoData) {

                                final String fecha =
                                    eventoData[
                                              'fecha_evento']
                                          ?.toString() ??
                                      '';

                                final String nombre =
                                    eventoData['nombre']
                                            ?.toString() ??
                                        'Evento';

                                final String ubicacion =
                                    eventoData[
                                              'ubicacion_evento']
                                          ?.toString() ??
                                      'Sin ubicación';

                                DateTime? fechaEvento;

                                try {
                                  fechaEvento =
                                      DateTime.parse(
                                    fecha,
                                  );
                                } catch (e) {
                                  fechaEvento = null;
                                }

                                return evento(
                                  fechaEvento?.day
                                          .toString() ??
                                      '',

                                  fechaEvento != null
                                      ? obtenerMes(
                                          fechaEvento.month,
                                        )
                                      : '',

                                  Colors.green,

                                  nombre,

                                  fechaEvento != null
                                      ? '${obtenerFecha(fecha)} · $ubicacion'
                                      : ubicacion,
                                );
                              },
                            ),

                          const SizedBox(height: 30),

                          Container(
                            width: double.infinity,
                            padding:
                                const EdgeInsets.all(24),

                            decoration:
                                BoxDecoration(
                              color: Colors.blue,
                              borderRadius:
                                  BorderRadius.circular(20),
                            ),

                            child: Column(
                              children: [

                                const Icon(
                                  Icons.shopping_cart,
                                  color: Colors.white,
                                  size: 45,
                                ),

                                const SizedBox(height: 12),

                                const Text(
                                  "Lista de Compra",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight:
                                        FontWeight.bold,
                                    fontSize: 24,
                                  ),
                                ),

                                const SizedBox(height: 8),

                                const Text(
                                  "Gestiona las compras de tu hogar.",
                                  textAlign:
                                      TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white70,
                                  ),
                                ),

                                const SizedBox(height: 18),

                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            ListasScreen(
                                          codigoGrupo:
                                              widget.codigoGrupo,
                                          nombreGrupo:
                                              nombreGrupo,
                                          idUsuario:
                                              widget.idUsuario,
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text(
                                    "IR A LA LISTA",
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 25),
                        ],
                      ),
                    ),
            ),

            NavigationBar(
              selectedIndex: selectedIndex,

              onDestinationSelected: (index) {

                setState(() {
                  selectedIndex = index;
                });

                switch (index) {

                  case 0:
                    break;

                  case 1:
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            EventosScreen(
                          codigoGrupo:
                              widget.codigoGrupo,
                          nombreGrupo:
                              widget.nombreGrupo,
                          idUsuario:
                              widget.idUsuario,
                        ),
                      ),
                    ).then((_) {
                      cargarDatosGrupo();
                    });
                    break;

                  case 2:
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ListasScreen(
                          codigoGrupo:
                              widget.codigoGrupo,
                          nombreGrupo:
                              nombreGrupo,
                          idUsuario:
                              widget.idUsuario,
                        ),
                      ),
                    );
                    break;

                  case 3:
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            GaleriaScreen(
                      codigoGrupo:
                          widget.codigoGrupo,
                      nombreGrupo:
                          widget.nombreGrupo,
                      idUsuario: widget.idUsuario
                          .toString(),
                    ),
                      ),
                    );
                    break;
                }
              },

              destinations: const [

                NavigationDestination(
                  icon: Icon(Icons.home),
                  label: "Inicio",
                ),

                NavigationDestination(
                  icon: Icon(Icons.event),
                  label: "Eventos",
                ),

                NavigationDestination(
                  icon: Icon(Icons.list_alt),
                  label: "Listas",
                ),

                NavigationDestination(
                  icon: Icon(Icons.folder_outlined),
                  label: "Archivos",
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget menu(
    IconData icon,
    Color color,
    String titulo,
    VoidCallback onPressed,
  ) {
    return Material(
      color: Colors.white,
      borderRadius:
          BorderRadius.circular(18),

      child: InkWell(
        onTap: onPressed,
        borderRadius:
            BorderRadius.circular(18),

        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.circular(18),
          ),

          child: Column(
            mainAxisAlignment:
                MainAxisAlignment.center,

            children: [

              CircleAvatar(
                backgroundColor:
                    color.withOpacity(.15),

                child: Icon(
                  icon,
                  color: color,
                ),
              ),

              const SizedBox(height: 15),

              Text(
                titulo,
                style: const TextStyle(
                  fontWeight:
                      FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget evento(
    String dia,
    String mes,
    Color color,
    String titulo,
    String lugar,
  ) {
    return Container(
      margin:
          const EdgeInsets.only(bottom: 15),

      padding:
          const EdgeInsets.all(15),

      decoration:
          BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(18),
      ),

      child: Row(
        children: [

          Container(
            width: 60,
            height: 60,

            decoration:
                BoxDecoration(
              color:
                  color.withOpacity(.15),
              borderRadius:
                  BorderRadius.circular(15),
            ),

            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment.center,

              children: [

                Text(
                  dia,
                  style: TextStyle(
                    color: color,
                    fontWeight:
                        FontWeight.bold,
                    fontSize: 18,
                  ),
                ),

                Text(
                  mes,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 18),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                Text(
                  titulo,
                  style: const TextStyle(
                    fontWeight:
                        FontWeight.bold,
                    fontSize: 18,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  lugar,
                  style: const TextStyle(
                    color: Colors.grey,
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