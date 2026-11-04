import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:bcrypt/bcrypt.dart';
import 'package:path_provider/path_provider.dart';
import 'home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _usuarioController = TextEditingController();
  final _contrasenaController = TextEditingController();
  bool _isLoading = false;

  // Obtener la ruta del archivo JSON local para los usuarios
  Future<File> _getArchivoUsuarios() async {
    final directorio = await getApplicationDocumentsDirectory();
    return File('${directorio.path}/usuarios_registrados.json');
  }

  Future<void> _registrarUsuario() async {
    final usuario = _usuarioController.text.trim();
    final contrasena = _contrasenaController.text.trim();

    if (usuario.isEmpty || contrasena.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor completa todos los campos')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    // 1. Encriptar la contraseña con Bcrypt
    final hashedPassword = BCrypt.hashpw(contrasena, BCrypt.gensalt());

    try {
      // 2. Leer o crear el archivo JSON local de usuarios
      final archivo = await _getArchivoUsuarios();
      List<dynamic> listaUsuarios = [];

      if (await archivo.exists()) {
        final contenido = await archivo.readAsString();
        listaUsuarios = jsonDecode(contenido);
      }

      // Verificar si el usuario ya existe
      bool existe = listaUsuarios.any((u) => u['username'] == usuario);
      if (existe) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('El nombre de usuario ya está en uso')),
        );
        return;
      }

      // Agregar el nuevo usuario a la lista
      listaUsuarios.add({
        "username": usuario,
        "pass": hashedPassword,
      });

      // Guardar la lista actualizada en el archivo JSON local
      await archivo.writeAsString(jsonEncode(listaUsuarios));

    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar en el JSON local: $e')),
      );
      return;
    }

    setState(() {
      _isLoading = false;
    });

    // Datos para la pantalla principal
    final userData = {
      'nombre': usuario,
      'correo': usuario,
      'contrasena': hashedPassword,
    };

    // 3. Mandar al usuario directamente a la pantalla de inicio y limpiar la pantalla de registro
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => HomeScreen(userData: userData),
      ),
          (route) => false, // Elimina el historial para que no pueda regresar al login con el botón de "atrás"
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color vermilionPrimary = Color(0xFFFF640A);
    const Color vermilionLight = Color(0xFFFFB26D);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Crear Cuenta', style: TextStyle(color: vermilionLight)),
        iconTheme: const IconThemeData(color: vermilionLight),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.person_add, size: 80, color: vermilionPrimary),
              const SizedBox(height: 20),
              const Text(
                'Registro de Usuario',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 40),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade700, width: 1.5),
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.black54,
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                      child: Row(
                        children: [
                          const Icon(Icons.person, color: Colors.blueAccent, size: 28),
                          const SizedBox(width: 16),
                          const SizedBox(
                            width: 110,
                            child: Text(
                              'User Name',
                              style: TextStyle(color: Colors.grey, fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _usuarioController,
                              style: const TextStyle(color: Colors.white, fontSize: 18),
                              decoration: const InputDecoration(border: InputBorder.none, isDense: true),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Colors.grey),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                      child: Row(
                        children: [
                          const Icon(Icons.vpn_key, color: Colors.blueAccent, size: 28),
                          const SizedBox(width: 16),
                          const SizedBox(
                            width: 110,
                            child: Text(
                              'Password',
                              style: TextStyle(color: Colors.grey, fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _contrasenaController,
                              style: const TextStyle(color: Colors.white, fontSize: 18),
                              obscureText: true,
                              decoration: const InputDecoration(border: InputBorder.none, isDense: true),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00B0FF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _isLoading ? null : _registrarUsuario,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                    'Registrarse',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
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