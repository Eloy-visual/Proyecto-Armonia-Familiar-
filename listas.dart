import 'package:flutter/material.dart';
import 'package:proyecto_practicas/galeria.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:proyecto_practicas/editarListas.dart';
import 'package:proyecto_practicas/grupo.dart';
import 'package:proyecto_practicas/eventos.dart';

class ListasScreen extends StatefulWidget {
  final String codigoGrupo;
  final String nombreGrupo;
  final int idUsuario;

  const ListasScreen({
    super.key,
    required this.codigoGrupo,
    required this.nombreGrupo,
    required this.idUsuario,
  });

  @override
  State<ListasScreen> createState() => _ListasScreenState();
}

class _ListasScreenState extends State<ListasScreen> {
  final SupabaseClient supabase = Supabase.instance.client;

  List<Map<String, dynamic>> listas = [];
  bool cargando = true;
  bool creandoLista = false;
  String? error;

  @override
  void initState() {
    super.initState();
    cargarListas();
  }

  Future<void> cargarListas() async {
    try {
      setState(() {
        cargando = true;
        error = null;
      });

      if (widget.codigoGrupo.isEmpty) {
        setState(() {
          listas = [];
          cargando = false;
        });
        return;
      }

      final respuesta = await supabase
          .from('Listas')
          .select('id_lista, nombre_lista, codigo')
          .eq('codigo', widget.codigoGrupo)
          .order('id_lista', ascending: true);

      if (!mounted) return;

      setState(() {
        listas = List<Map<String, dynamic>>.from(respuesta);
        cargando = false;
      });
    } on PostgrestException catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.message;
        cargando = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString();
        cargando = false;
      });
    }
  }

  Future<void> abrirCrearLista() async {
    if (creandoLista) return;

    final nombreController = TextEditingController();

    final nombre = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Crear lista',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          content: TextField(
            controller: nombreController,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Nombre de la lista',
              hintText: 'Ej. Lista de la compra',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onSubmitted: (valor) {
              if (valor.trim().isNotEmpty) {
                Navigator.pop(context, valor.trim());
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                final valor = nombreController.text.trim();

                if (valor.isNotEmpty) {
                  Navigator.pop(context, valor);
                }
              },
              child: const Text('Crear'),
            ),
          ],
        );
      },
    );

    nombreController.dispose();

    if (nombre == null || nombre.trim().isEmpty) {
      return;
    }

    await crearLista(nombre.trim());
  }

  Future<void> crearLista(String nombre) async {
    if (creandoLista) return;

    setState(() {
      creandoLista = true;
    });

    try {
      final nombreNormalizado = nombre.trim().toLowerCase();

      final existe = listas.any(
        (lista) =>
            (lista['nombre_lista']?.toString().trim().toLowerCase() ?? '') ==
                nombreNormalizado &&
            (lista['codigo']?.toString().trim() ?? '') ==
                widget.codigoGrupo.trim(),
      );

      if (existe) {
        if (!mounted) return;

        setState(() {
          creandoLista = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Ya existe una lista con ese nombre. Prueba con otro nombre.',
            ),
          ),
        );

        return;
      }

      final respuesta = await supabase
          .from('Listas')
          .insert({
            'nombre_lista': nombre,
            'codigo': widget.codigoGrupo.trim(),
          })
          .select('id_lista, nombre_lista, codigo')
          .single();

      if (!mounted) return;

      setState(() {
        listas.add(Map<String, dynamic>.from(respuesta));
        creandoLista = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lista creada correctamente'),
        ),
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;

      setState(() {
        creandoLista = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo crear la lista: ${e.message}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        creandoLista = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo crear la lista: $e'),
        ),
      );
    }
  }

  IconData obtenerIcono(String nombre) {
    final texto = nombre.toLowerCase();

    if (texto.contains('compra') ||
        texto.contains('compras') ||
        texto.contains('supermercado')) {
      return Icons.shopping_cart;
    }

    if (texto.contains('casa') ||
        texto.contains('hogar') ||
        texto.contains('tarea')) {
      return Icons.home_work;
    }

    if (texto.contains('escuela') ||
        texto.contains('estudio') ||
        texto.contains('colegio')) {
      return Icons.school;
    }

    if (texto.contains('salud') ||
        texto.contains('farmacia') ||
        texto.contains('medicina')) {
      return Icons.medical_services;
    }

    return Icons.list_alt;
  }

  Color obtenerColor(String nombre) {
    final texto = nombre.toLowerCase();

    if (texto.contains('compra') ||
        texto.contains('compras') ||
        texto.contains('supermercado')) {
      return Colors.green;
    }

    if (texto.contains('casa') ||
        texto.contains('hogar') ||
        texto.contains('tarea')) {
      return Colors.blue;
    }

    if (texto.contains('escuela') ||
        texto.contains('estudio') ||
        texto.contains('colegio')) {
      return Colors.orange;
    }

    if (texto.contains('salud') ||
        texto.contains('farmacia') ||
        texto.contains('medicina')) {
      return Colors.red;
    }

    return Colors.purple;
  }

  void abrirLista(Map<String, dynamic> lista) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditarlistasScreen(
          idLista: lista['id_lista'],
          nombreLista:
              lista['nombre_lista']?.toString() ?? 'Lista sin nombre',
          idUsuario: widget.idUsuario,
          nombreGrupo: widget.nombreGrupo,
          codigoGrupo: widget.codigoGrupo,
        ),
      ),
    );
  }

  Widget construirLista(Map<String, dynamic> lista) {
    final String nombre =
        lista['nombre_lista']?.toString() ?? 'Lista sin nombre';

    final Color color = obtenerColor(nombre);
    final IconData icono = obtenerIcono(nombre);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () {
          abrirLista(lista);
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 3,
          padding: const EdgeInsets.all(18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icono,
                color: color,
                size: 30,
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget construirContenido() {
    if (cargando) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 50,
              ),
              const SizedBox(height: 15),
              const Text(
                'No se han podido cargar las listas',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: cargarListas,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (listas.isEmpty) {
      return RefreshIndicator(
        onRefresh: cargarListas,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 150),
            Icon(
              Icons.list_alt,
              size: 70,
              color: Colors.grey,
            ),
            SizedBox(height: 15),
            Center(
              child: Text(
                'Este grupo todavía no tiene listas',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: cargarListas,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: listas.length,
        itemBuilder: (context, index) {
          return construirLista(listas[index]);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F7FA),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue,
        onPressed: creandoLista ? null : abrirCrearLista,
        child: creandoLista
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: 2,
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

          if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => EventosScreen(
                  codigoGrupo: widget.codigoGrupo,
                  nombreGrupo: widget.nombreGrupo,
                  idUsuario: widget.idUsuario,
                ),
              ),
            );
          }

          if (index == 2) {
            return;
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
            label: "Inicio",
          ),
          NavigationDestination(
            icon: Icon(Icons.event),
            selectedIcon: Icon(Icons.event),
            label: "Eventos",
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt),
            label: "Listas",
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder_outlined),
            label: "Archivos",
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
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
                    },
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        widget.nombreGrupo.isEmpty
                            ? 'Grupo'
                            : widget.nombreGrupo,
                        style: const TextStyle(
                          color: Colors.blue,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              "Listas Familiares",
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: construirContenido(),
            ),
          ],
        ),
      ),
    );
  }
}