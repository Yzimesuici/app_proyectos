import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:bcrypt/bcrypt.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _usuarioController = TextEditingController();
  final TextEditingController _contrasenaController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorText;

  static const Color bgCream = Color(0xFFFAF3EA);
  static const Color cardSoft = Color(0xFFF3ECE2);
  static const Color accentOrange = Color(0xFFF27D31);
  static const Color textDark = Color(0xFF4A2511);
  static const Color textMuted = Color(0xFF8C7A6B);

  @override
  void dispose() {
    _usuarioController.dispose();
    _contrasenaController.dispose();
    super.dispose();
  }

  Future<void> _registrarUsuario() async {
    final String usuario = _usuarioController.text.trim();
    // Sin trim: el login tampoco recorta la contraseña, así ambas coinciden.
    final String contrasena = _contrasenaController.text;

    if (usuario.isEmpty || contrasena.isEmpty) {
      setState(() {
        _errorText = 'Por favor completa todos los campos.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    try {
      // Encriptar la contraseña con Bcrypt
      final String hashedPassword = BCrypt.hashpw(contrasena, BCrypt.gensalt());

      // Usar SharedPreferences (compatible con Web y Android)
      final prefs = await SharedPreferences.getInstance();
      final String? usuariosString = prefs.getString('usuarios_registrados');

      List<dynamic> listaUsuarios = [];
      if (usuariosString != null) {
        listaUsuarios = jsonDecode(usuariosString);
      }

      // Verificar si el usuario ya existe
      final bool existe = listaUsuarios.any((u) => u['username'] == usuario);
      if (existe) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorText = 'El nombre de usuario ya está en uso.';
        });
        return;
      }

      // Agregar el nuevo usuario y guardar la lista como JSON en String
      listaUsuarios.add({
        'username': usuario,
        'pass': hashedPassword,
      });
      await prefs.setString('usuarios_registrados', jsonEncode(listaUsuarios));

      final Map<String, dynamic> userData = {
        'nombre': usuario,
        'correo': usuario.contains('@') ? usuario : '$usuario@withtime.app',
        'contrasena': hashedPassword,
      };

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });

      // Redirigir a la pantalla principal y limpiar el historial de navegación
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => HomeScreen(userData: userData),
        ),
            (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorText = 'Error al guardar localmente: $e';
      });
    }
  }

  Widget _label(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: textDark,
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String hint,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: textMuted),
      filled: true,
      fillColor: cardSoft,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      suffixIcon: suffixIcon,
    );
  }

  Widget _buildLogo() {
    return SizedBox(
      height: 150,
      width: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 200,
            height: 130,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(90),
              border: Border.all(
                color: accentOrange.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
          ),
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              color: accentOrange.withValues(alpha: 0.22),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: bgCream,
                  shape: BoxShape.circle,
                  border: Border.all(color: textDark, width: 2),
                ),
                child: const Icon(
                  Icons.person_add_alt_1,
                  size: 44,
                  color: textDark,
                ),
              ),
            ),
          ),
          Positioned(
            top: 10,
            right: 28,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: accentOrange,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.calendar_month,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
          Positioned(
            bottom: 22,
            right: 36,
            child: Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: Color(0xFFD94E28),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgCream,
      appBar: AppBar(
        backgroundColor: bgCream,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: textDark),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Column(
            children: [
              _buildLogo(),
              const SizedBox(height: 12),
              const Text(
                'Crear cuenta',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Regístrate y organiza tu tiempo en un solo lugar.',
                style: TextStyle(
                  fontSize: 14,
                  color: textMuted,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              _label('Usuario'),
              const SizedBox(height: 8),
              TextField(
                controller: _usuarioController,
                style: const TextStyle(color: textDark),
                decoration: _fieldDecoration(hint: 'Elige un nombre de usuario'),
              ),
              const SizedBox(height: 18),
              _label('Contraseña'),
              const SizedBox(height: 8),
              TextField(
                controller: _contrasenaController,
                obscureText: _obscurePassword,
                style: const TextStyle(color: textDark),
                decoration: _fieldDecoration(
                  hint: 'Crea una contraseña',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_off : Icons.visibility,
                      color: textMuted,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (_errorText != null) ...[
                Text(
                  _errorText!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _registrarUsuario,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentOrange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  icon: _isLoading
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(
                    _isLoading ? 'Creando cuenta...' : 'Registrarse',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                '¿Ya tienes cuenta?',
                style: TextStyle(color: textMuted, fontSize: 13),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: _isLoading ? null : () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textDark,
                    side: BorderSide(color: textDark.withValues(alpha: 0.35)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Iniciar sesión',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}