import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:bcrypt/bcrypt.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _correoController = TextEditingController();
  final _contrasenaController = TextEditingController();
  bool _isLoading = false;

  // Lista base con usuarios por defecto + los que se carguen del JSON local
  final _usuariosPermitidos = [
    {
      "username": "admin",
      "pass": r"$2a$10$.E/hQZk/5dcNfLlVGOPlWOiRBndY11bqx7S0Y1CxESXOykMIvzlfm", // "asdf"
    },
  ];

  @override
  void initState() {
    super.initState();
    _cargarUsuariosLocales();
  }

  // Cargar los usuarios guardados en el JSON local del navegador/dispositivo
  Future<void> _cargarUsuariosLocales() async {
    final prefs = await SharedPreferences.getInstance();
    final String? usuariosString = prefs.getString('usuarios_registrados');

    if (usuariosString != null) {
      final List<dynamic> listaDecodificada = jsonDecode(usuariosString);
      setState(() {
        for (var u in listaDecodificada) {
          // Evitar duplicados
          if (!_usuariosPermitidos.any((element) => element['username'] == u['username'])) {
            _usuariosPermitidos.add({
              "username": u['username'].toString(),
              "pass": u['pass'].toString(),
            });
          }
        }
      });
    }
  }

  Future<void> _iniciarSesion() async {
    final correo = _correoController.text.trim();
    final contrasena = _contrasenaController.text.trim();

    if (correo.isEmpty || contrasena.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor llena todos los campos')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    // Asegurarnos de tener los usuarios más recientes del JSON
    await _cargarUsuariosLocales();

    bool esValido = false;
    String hashedPasswordGuardado = '';

    for (var usuarioData in _usuariosPermitidos) {
      if (usuarioData["username"] == correo) {
        try {
          if (BCrypt.checkpw(contrasena, usuarioData["pass"]!)) {
            esValido = true;
            hashedPasswordGuardado = usuarioData["pass"]!;
            break;
          }
        } catch (e) {
          if (contrasena == usuarioData["pass"]) {
            esValido = true;
            hashedPasswordGuardado = usuarioData["pass"]!;
            break;
          }
        }
      }
    }

    setState(() {
      _isLoading = false;
    });

    if (!esValido) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Credenciales incorrectas o usuario no registrado')),
      );
      return;
    }

    final userData = {
      'nombre': correo,
      'correo': correo,
      'contrasena': hashedPasswordGuardado,
    };

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => HomeScreen(userData: userData),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color vermilionLight = Color(0xFFFFB26D);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/logo.png',
                height: 90,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.hourglass_bottom,
                    size: 80,
                    color: Color(0xFFFF640A),
                  );
                },
              ),
              const SizedBox(height: 16),
              const Text(
                'With Time',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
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
                              controller: _correoController,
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
                  onPressed: _isLoading ? null : _iniciarSesion,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                    'Login',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const RegisterScreen()),
                  );
                  // Recargar usuarios al volver del registro
                  _cargarUsuariosLocales();
                },
                child: const Text(
                  '¿No tienes cuenta? Regístrate aquí',
                  style: TextStyle(color: vermilionLight, fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}