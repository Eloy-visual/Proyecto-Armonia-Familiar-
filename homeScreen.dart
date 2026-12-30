import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:proyecto_practicas/crearGrupo.dart';
import 'package:proyecto_practicas/grupo.dart';
import 'package:proyecto_practicas/loginscreen.dart';

class HomeScreen extends StatefulWidget {
  final int idUsuario;

  const HomeScreen({
    super.key,
    required this.idUsuario,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController codigoController =
      TextEditingController();

  List<Map<String, dynamic>> grupos = [];
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarGrupos();
  }

  @override
  void dispose() {
    codigoController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> obtenerGruposGuardados() async {
    final preferencias =
        await SharedPreferences.getInstance();

    final clave =
        'grupos_unidos_${widget.idUsuario}';

    final datosGuardados =
        preferencias.getString(clave);

    if (datosGuardados == null ||
        datosGuardados.isEmpty) {
      return [];
    }

    try {
      final datos = jsonDecode(datosGuardados);

      if (datos is! List) {
        return [];
      }

      return datos
          .map<Map<String, dynamic>>(
            (grupo) => Map<String, dynamic>.from(grupo),
          )
          .toList();
    } catch (_) {
      await preferencias.remove(clave);
      return [];
    }
  }

  Future<void> cargarGrupos() async {
    if (mounted) {
      setState(() {
        cargando = true;
      });
    }

    try {
      final respuesta =
          await Supabase.instance.client
              .from('Grupo')
              .select(
                'codigo, nombre, id_usuario',
              )
              .eq(
                'id_usuario',
                widget.idUsuario,
              );

      final gruposCreados =
          List<Map<String, dynamic>>.from(
        respuesta,
      );

      final gruposGuardados =
          await obtenerGruposGuardados();

      final todosLosGrupos =
          <Map<String, dynamic>>[];

      for (final grupo in gruposCreados) {
        final codigo = grupo['codigo']?.toString();

        if (codigo == null || codigo.isEmpty) {
          continue;
        }

        final existe = todosLosGrupos.any(
          (g) =>
              g['codigo']?.toString() == codigo,
        );

        if (!existe) {
          todosLosGrupos.add(grupo);
        }
      }

      for (final grupo in gruposGuardados) {
        final codigo = grupo['codigo']?.toString();

        if (codigo == null || codigo.isEmpty) {
          continue;
        }

        final existe = todosLosGrupos.any(
          (g) =>
              g['codigo']?.toString() == codigo,
        );

        if (!existe) {
          todosLosGrupos.add(grupo);
        }
      }

      if (!mounted) return;

      setState(() {
        grupos = todosLosGrupos;
        cargando = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error al cargar los grupos: $e',
          ),
        ),
      );
    }
  }

  Future<void> guardarGrupoUnido(
    Map<String, dynamic> grupo,
  ) async {
    final preferencias =
        await SharedPreferences.getInstance();

    final clave =
        'grupos_unidos_${widget.idUsuario}';

    final gruposGuardados =
        await obtenerGruposGuardados();

    final codigo =
        grupo['codigo']?.toString();

    if (codigo == null || codigo.isEmpty) {
      return;
    }

    final existe = gruposGuardados.any(
      (g) =>
          g['codigo']?.toString() == codigo,
    );

    if (!existe) {
      gruposGuardados.add({
        'codigo': codigo,
        'nombre':
            grupo['nombre']?.toString() ?? '',
        'id_usuario':
            grupo['id_usuario'],
      });
    }

    await preferencias.setString(
      clave,
      jsonEncode(gruposGuardados),
    );
  }

  Future<void> unirseAlGrupo() async {
    final codigo =
        codigoController.text.trim();

    if (codigo.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Introduce el código del grupo',
          ),
        ),
      );
      return;
    }

    try {
      final respuesta =
          await Supabase.instance.client
              .from('Grupo')
              .select(
                'codigo, nombre, id_usuario',
              )
              .eq(
                'codigo',
                codigo,
              )
              .maybeSingle();

      if (respuesta == null) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'El código del grupo no existe',
            ),
          ),
        );

        return;
      }

      final nombreGrupo =
          respuesta['nombre']?.toString() ??
              'Grupo';

      await guardarGrupoUnido(
        Map<String, dynamic>.from(respuesta),
      );

      await cargarGrupos();

      codigoController.clear();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Te has unido al grupo "$nombreGrupo"',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error al acceder al grupo: $e',
          ),
        ),
      );
    }
  }

  void abrirGrupo(
    Map<String, dynamic> grupo,
  ) {
    final codigo =
        grupo['codigo']?.toString() ?? '';

    final nombre =
        grupo['nombre']?.toString() ??
            'Grupo';

    if (codigo.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'El grupo no tiene un código válido.',
          ),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GrupoScreen(
          codigoGrupo: codigo,
          nombreGrupo: nombre,
          codigo: codigo,
          nombre: nombre,
          idUsuario: widget.idUsuario,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF5F7FA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.symmetric(
            horizontal: 24,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 10),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back,
                    ),
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const LoginScreen(),
                        ),
                      );
                    },
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        "Armonía Familiar",
                        style: TextStyle(
                          color: Colors.blue,
                          fontSize: 18,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 30),
              const Text(
                "Mis Grupos",
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "Selecciona un grupo para acceder o crea\n"
                "un nuevo grupo familiar.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 30),
              if (cargando)
                const CircularProgressIndicator()
              else if (grupos.isNotEmpty)
                Column(
                  children: [
                    const Align(
                      alignment:
                          Alignment.centerLeft,
                      child: Text(
                        "Mis grupos",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    ...grupos.map(
                      (grupo) {
                        final nombre =
                            grupo['nombre']
                                    ?.toString() ??
                                'Grupo';

                        final codigo =
                            grupo['codigo']
                                    ?.toString() ??
                                '';

                        return GestureDetector(
                          onTap: () =>
                              abrirGrupo(grupo),
                          child: Container(
                            width:
                                double.infinity,
                            margin:
                                const EdgeInsets
                                    .only(
                              bottom: 15,
                            ),
                            padding:
                                const EdgeInsets
                                    .all(20),
                            decoration:
                                BoxDecoration(
                              color:
                                  Colors.white,
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                20,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color:
                                      Colors.black12,
                                  blurRadius: 10,
                                  offset:
                                      Offset(
                                    0,
                                    5,
                                  ),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  radius: 27,
                                  backgroundColor:
                                      Color(
                                    0xFFEAF2FF,
                                  ),
                                  child: Icon(
                                    Icons.group,
                                    color:
                                        Colors.blue,
                                    size: 30,
                                  ),
                                ),
                                const SizedBox(
                                  width: 15,
                                ),
                                Expanded(
                                  child:
                                      Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment
                                            .start,
                                    children: [
                                      Text(
                                        nombre,
                                        style:
                                            const TextStyle(
                                          fontSize:
                                              20,
                                          fontWeight:
                                              FontWeight
                                                  .bold,
                                        ),
                                      ),
                                      const SizedBox(
                                        height: 5,
                                      ),
                                      Text(
                                        'Código: $codigo',
                                        style:
                                            const TextStyle(
                                          color:
                                              Colors.grey,
                                          fontSize:
                                              14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons
                                      .arrow_forward_ios,
                                  color:
                                      Colors.grey,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                )
              else
                const Text(
                  "Todavía no tienes grupos registrados.",
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 16,
                  ),
                ),
              const SizedBox(height: 25),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          CrearGrupoScreen(
                        idUsuario:
                            widget.idUsuario,
                      ),
                    ),
                  ).then((_) {
                    cargarGrupos();
                  });
                },
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(
                    vertical: 35,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius:
                        BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 10,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Column(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor:
                            Colors.white24,
                        child: Icon(
                          Icons.add,
                          size: 34,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 20),
                      Text(
                        "Crear un nuevo grupo",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(
                        "Empieza a organizar tu hogar desde cero.",
                        textAlign:
                            TextAlign.center,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 10,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const CircleAvatar(
                      radius: 28,
                      backgroundColor:
                          Color(0xFFEAF2FF),
                      child: Icon(
                        Icons.group,
                        color: Colors.blue,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      "Unirse a un grupo",
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "Introduce el código de invitación familiar.",
                      textAlign:
                          TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 25),
                    TextField(
                      controller:
                          codigoController,
                      textAlign:
                          TextAlign.center,
                      textCapitalization:
                          TextCapitalization
                              .characters,
                      decoration:
                          InputDecoration(
                        hintText: "Ej. ABC-123",
                        filled: true,
                        fillColor:
                            const Color(
                          0xFFF7F7F7,
                        ),
                        border:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
                            15,
                          ),
                          borderSide:
                              BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child:
                          ElevatedButton(
                        style:
                            ElevatedButton
                                .styleFrom(
                          backgroundColor:
                              Colors.blue,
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
                            unirseAlGrupo,
                        child: const Text(
                          "Unirse",
                          style: TextStyle(
                            color:
                                Colors.white,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}