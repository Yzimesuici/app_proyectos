import 'package:flutter/material.dart';
import 'alarm_screen.dart';
import 'calendar_screen.dart';
import 'ubicacion_screen.dart';
import 'api_test_screen.dart';

class HomeScreen extends StatelessWidget {
  final Map<String, dynamic> userData;

  const HomeScreen({
    Key? key,
    required this.userData,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final String userName = userData['nombre'] ?? 'Usuario';
    final String userEmail = userData['correo'] ?? '';
    final String userPassword = userData['contrasena'] ?? '';

    // Mostramos una máscara fija y limpia en lugar de los 60 caracteres del hash de Bcrypt
    final String maskedPassword = userPassword.isNotEmpty ? '********' : '*****';

    const Color vermilionPrimary = Color(0xFFFF640A);
    const Color vermilionLight = Color(0xFFFFB26D);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text(
          'Panel Principal',
          style: TextStyle(color: vermilionLight),
        ),
        iconTheme: const IconThemeData(color: vermilionLight),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/logo.png',
                height: 100,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.hourglass_bottom,
                    size: 90,
                    color: vermilionPrimary,
                  );
                },
              ),
              const SizedBox(height: 30),
              Text(
                'Nombre: $userName',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Correo electronico: $userEmail',
                style: const TextStyle(
                  fontSize: 16,
                  color: vermilionLight,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Contraseña: $maskedPassword',
                style: const TextStyle(
                  fontSize: 16,
                  color: vermilionLight,
                ),
              ),
              const SizedBox(height: 35),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: vermilionPrimary,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AlarmScreen(userData: userData),
                      ),
                    );
                  },
                  icon: const Icon(Icons.alarm),
                  label: const Text(
                    'Gestionar Alarmas',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: vermilionPrimary,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CalendarScreen(userData: userData),
                      ),
                    );
                  },
                  icon: const Icon(Icons.calendar_month),
                  label: const Text(
                    'Ver Calendario',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: vermilionPrimary,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const UbicacionScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.map),
                  label: const Text(
                    'Seleccionar Ubicación',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // --- 2. NUEVO BOTÓN PARA LA PRUEBA DINÁMICA DE LA API ---
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent, // Color distintivo para la prueba API
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ApiTestScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.api),
                  label: const Text(
                    'Prueba Dinámica API (GET)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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