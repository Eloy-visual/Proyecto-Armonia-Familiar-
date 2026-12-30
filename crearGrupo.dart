import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:proyecto_practicas/grupo.dart';

class CrearGrupoScreen extends StatefulWidget {
  final int idUsuario;

  const CrearGrupoScreen({
    super.key,
    required this.idUsuario,
  });

  @override
  State<CrearGrupoScreen> createState() => _CrearGrupoScreenState();
}

class _CrearGrupoScreenState extends State<CrearGrupoScreen> {
  final TextEditingController nombreController = TextEditingController();
  final TextEditingController codigoController = TextEditingController();

  bool creando = false;

  @override
  void initState() {
    super.initState();
    codigoController.text = generarCodigo();
  }

  String generarCodigo() {
    const caracteres = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();

    return List.generate(
      8,
      (index) => caracteres[random.nextInt(caracteres.length)],
    ).join();
  }

  Future<void> crearGrupo() async {
    final nombre = nombreController.text.trim();
    final codigo = codigoController.text.trim();

    if (nombre.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Escribe un nombre para el grupo"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (codigo.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("No se ha generado un código"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      creando = true;
    });

    try {
      final grupoPorNombre = await Supabase.instance.client
          .from('Grupo')
          .select('codigo, nombre')
          .eq('nombre', nombre)
          .maybeSingle();

      if (grupoPorNombre != null) {
        if (!mounted) return;

        setState(() {
          creando = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Ya existe un grupo con ese nombre"),
            backgroundColor: Colors.red,
          ),
        );

        return;
      }

      final grupoPorCodigo = await Supabase.instance.client
          .from('Grupo')
          .select('codigo')
          .eq('codigo', codigo)
          .maybeSingle();

      if (grupoPorCodigo != null) {
        codigoController.text = generarCodigo();

        setState(() {
          creando = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("El código generado ya existe. Se ha generado otro."),
            backgroundColor: Colors.orange,
          ),
        );

        return;
      }

      await Supabase.instance.client
          .from('Grupo')
          .insert({
        'codigo': codigo,
        'nombre': nombre,
        'id_usuario': widget.idUsuario,
      });

      if (!mounted) return;

      Navigator.pushReplacement(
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
    } on PostgrestException catch (e) {
      if (!mounted) return;

      setState(() {
        creando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al crear el grupo: ${e.message}'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        creando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al crear el grupo: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void copiarCodigo() {
    final codigo = codigoController.text;

    Clipboard.setData(
      ClipboardData(text: codigo),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Código copiado"),
      ),
    );
  }

  @override
  void dispose() {
    nombreController.dispose();
    codigoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F7FA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        "Crear Grupo",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 45),
              const Center(
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: Color(0xffE9F2FF),
                  child: Icon(
                    Icons.groups_rounded,
                    size: 42,
                    color: Colors.blue,
                  ),
                ),
              ),
              const SizedBox(height: 25),
              const Center(
                child: Text(
                  "Nuevo Grupo",
                  style: TextStyle(
                    fontSize: 30,
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  "Define el nombre de tu grupo.\n"
                  "El código se generará automáticamente.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(height: 40),
              const Text(
                "Nombre del grupo",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nombreController,
                decoration: InputDecoration(
                  hintText: "Ej. Familia Pérez",
                  prefixIcon: const Icon(
                    Icons.family_restroom,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 35),
              const Text(
                "Código del grupo",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: codigoController,
                readOnly: true,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  color: Colors.blue,
                ),
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.key,
                    color: Colors.blue,
                  ),
                  suffixIcon: IconButton(
                    onPressed: copiarCodigo,
                    icon: const Icon(
                      Icons.copy,
                      color: Colors.blue,
                    ),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 15),
              const Center(
                child: Text(
                  "Este código se genera automáticamente y será\n"
                  "necesario para acceder al grupo.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.black54,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xffE8F5E9),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.lock,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 15),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Privacidad Total",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            "Comparte el código únicamente con las personas que quieras que accedan al grupo.",
                            style: TextStyle(
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 90),
              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  onPressed: creando ? null : crearGrupo,
                  child: creando
                      ? const SizedBox(
                          width: 25,
                          height: 25,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 3,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Crear Grupo",
                              style: TextStyle(
                                fontSize: 20,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 10),
                            Icon(
                              Icons.arrow_forward,
                              color: Colors.white,
                            ),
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
}