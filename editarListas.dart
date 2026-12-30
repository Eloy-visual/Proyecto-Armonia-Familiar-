import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:proyecto_practicas/listas.dart';
import 'package:intl/intl.dart';

class EditarlistasScreen extends StatefulWidget {
  final int idUsuario;
  final int idLista;
  final String nombreLista;
  final String nombreGrupo;
  final String codigoGrupo;

  const EditarlistasScreen({
    super.key,
    required this.idUsuario,
    required this.idLista,
    required this.nombreLista,
    required this.nombreGrupo,
    required this.codigoGrupo,
  });

  @override
  State<EditarlistasScreen> createState() => _EditarlistasScreenState();
}

class _EditarlistasScreenState extends State<EditarlistasScreen> {
  final SupabaseClient supabase = Supabase.instance.client;

  List<Map<String, dynamic>> elementos = [];
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarElementos();
  }

  Future<void> cargarElementos() async {
    try {
      final respuesta = await supabase
          .from('Elemento')
          .select(
            'idElemento, nombreElemento, completadoElemento, idLista, fecha_elemento',
          )
          .eq('idLista', widget.idLista)
          .order('idElemento', ascending: true);

      if (!mounted) return;

      setState(() {
        elementos = List<Map<String, dynamic>>.from(respuesta);
        cargando = false;
      });
    } on PostgrestException catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al cargar elementos: ${e.message}'),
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
          content: Text('Error de conexión: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> anadirElemento() async {
    final TextEditingController controlador = TextEditingController();

    final String? nombre = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Añadir elemento'),
          content: TextField(
            controller: controlador,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nombre del elemento',
              hintText: 'Ejemplo: Leche',
              border: OutlineInputBorder(),
            ),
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
                final texto = controlador.text.trim();

                if (texto.isNotEmpty) {
                  Navigator.pop(context, texto);
                }
              },
              child: const Text('Añadir'),
            ),
          ],
        );
      },
    );

    controlador.dispose();

    if (nombre == null || nombre.isEmpty) {
      return;
    }

    try {
      await supabase.from('Elemento').insert({
        'nombreElemento': nombre,
        'completadoElemento': false,
        'idLista': widget.idLista,
        'fecha_elemento': DateTime.now().toIso8601String(),
      });

      await cargarElementos();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Elemento añadido correctamente'),
        ),
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo guardar el elemento: ${e.message}'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error de conexión: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> cambiarCompletado(
    int idElemento,
    bool completado,
  ) async {
    try {
      await supabase
          .from('Elemento')
          .update({
            'completadoElemento': completado,
          })
          .eq('idElemento', idElemento);

      if (!mounted) return;

      setState(() {
        final indice = elementos.indexWhere(
          (elemento) => elemento['idElemento'] == idElemento,
        );

        if (indice != -1) {
          elementos[indice]['completadoElemento'] = completado;
        }
      });
    } on PostgrestException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo actualizar: ${e.message}'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error de conexión: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> editarElemento(
    int idElemento,
    String nombreActual,
  ) async {
    final TextEditingController controlador =
        TextEditingController(text: nombreActual);

    final String? nuevoNombre = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Editar elemento'),
          content: TextField(
            controller: controlador,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nombre del elemento',
              border: OutlineInputBorder(),
            ),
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
                final texto = controlador.text.trim();

                if (texto.isNotEmpty) {
                  Navigator.pop(context, texto);
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );

    controlador.dispose();

    if (nuevoNombre == null || nuevoNombre.isEmpty) {
      return;
    }

    try {
      await supabase
          .from('Elemento')
          .update({
            'nombreElemento': nuevoNombre,
          })
          .eq('idElemento', idElemento);

      await cargarElementos();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Elemento actualizado correctamente'),
        ),
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo editar: ${e.message}'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error de conexión: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> eliminarElemento(int idElemento) async {
    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Eliminar elemento'),
          content: const Text(
            '¿Quieres eliminar este elemento?',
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
                foregroundColor: Colors.white,
              ),
              child: const Text('Eliminar'),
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
          .from('Elemento')
          .delete()
          .eq('idElemento', idElemento);

      await cargarElementos();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Elemento eliminado correctamente'),
        ),
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo eliminar: ${e.message}'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error de conexión: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void volverAListas() {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  IconButton(
                    onPressed: volverAListas,
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        widget.nombreGrupo,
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
            Expanded(
              child: cargando
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Center(
                            child: Text(
                              'Listas Familiares',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 25),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  widget.nombreLista,
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          if (elementos.isEmpty)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(30),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.playlist_add,
                                      size: 70,
                                      color: Colors.grey,
                                    ),
                                    SizedBox(height: 15),
                                    Text(
                                      'No hay elementos',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      'Añade el primer elemento a esta lista',
                                      style: TextStyle(
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            ...elementos.map(
                              (elemento) {
                                final int idElemento =
                                    (elemento['idElemento'] as num).toInt();

                                final String nombre =
                                    elemento['nombreElemento']
                                            ?.toString() ??
                                        '';

                                final bool completado =
                                    elemento['completadoElemento'] == true;

                                final String fecha =
                                    elemento['fecha_elemento'] != null
                                        ? DateFormat('dd/MM/yyyy').format(
                                            DateTime.parse(
                                              elemento['fecha_elemento']
                                                  .toString(),
                                            ),
                                          )
                                        : 'Sin fecha';

                                return Card(
                                  margin: const EdgeInsets.only(
                                    bottom: 10,
                                  ),
                                  child: ListTile(
                                    leading: Checkbox(
                                      value: completado,
                                      onChanged: (valor) {
                                        if (valor != null) {
                                          cambiarCompletado(
                                            idElemento,
                                            valor,
                                          );
                                        }
                                      },
                                    ),
                                    title: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          nombre,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            decoration: completado
                                                ? TextDecoration.lineThrough
                                                : TextDecoration.none,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Fecha: $fecha',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          onPressed: () {
                                            editarElemento(
                                              idElemento,
                                              nombre,
                                            );
                                          },
                                          icon: const Icon(
                                            Icons.edit,
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () {
                                            eliminarElemento(
                                              idElemento,
                                            );
                                          },
                                          icon: const Icon(
                                            Icons.delete,
                                            color: Colors.red,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 55,
                            child: OutlinedButton.icon(
                              onPressed: anadirElemento,
                              icon: const Icon(
                                Icons.add_circle_outline,
                              ),
                              label: const Text(
                                'Añadir Elemento',
                                style: TextStyle(fontSize: 18),
                              ),
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 30),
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