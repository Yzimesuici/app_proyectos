import 'package:flutter/material.dart';
import 'alarm_screen.dart';
import 'calendar_screen.dart';
import 'ubicacion_screen.dart';

class HomeScreen extends StatefulWidget {
  final Map<String, dynamic> userData;

  const HomeScreen({super.key, required this.userData});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    // Lista de pantallas asociadas a la barra de navegación inferior
    final List<Widget> _screens = [
      _HomeTabContent(userData: widget.userData),
      CalendarScreen(userData: widget.userData),
      AlarmScreen(userData: widget.userData),

    ];

    const Color vermilionPrimary = Color(0xFFFF640A);
    const Color vermilionLight = Color(0xFFFFB26D);

    return Scaffold(
      backgroundColor: Colors.black,
      body: _screens[_currentIndex], // Muestra la pantalla activa según el índice
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.grey.shade900,
        selectedItemColor: vermilionPrimary,
        unselectedItemColor: Colors.grey,
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          setState(() {
            _currentIndex = index; // Actualiza la pestaña seleccionada
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Inicio',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month),
            label: 'Calendario',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.alarm),
            label: 'Alarmas',
          ),
        ],
      ),
    );
  }
}

// Widget interno que dibuja el diseño visual de la pestaña "Inicio"
class _HomeTabContent extends StatelessWidget {
  final Map<String, dynamic> userData;

  const _HomeTabContent({required this.userData});

  @override
  Widget build(BuildContext context) {
    final String userName = userData['nombre'] ?? 'Usuario';
    final String userEmail = userData['correo'] ?? '';
    final String userPassword = userData['contrasena'] ?? '';

    // Máscara limpia para proteger la visualización de la contraseña cifrada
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
                'Correo electrónico: $userEmail',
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
            ],
          ),
        ),
      ),
    );
  }
}

