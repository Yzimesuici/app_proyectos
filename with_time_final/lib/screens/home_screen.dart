import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'alarm_screen.dart';
import 'calendar_screen.dart';
import 'ubicacion_screen.dart';

class HomeScreen extends StatefulWidget {
  final Map<String, dynamic> userData;

  const HomeScreen({super.key, required this.userData});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _currentIndex = 0;

  late AnimationController _clockController;
  late List<Widget> _screens;

  // Variables para el Sensor de Movimiento (Acelerómetro)
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  final ValueNotifier<double> _sensorExtraRotation = ValueNotifier<double>(0.0);

  @override
  void initState() {
    super.initState();

    // Controlador base del reloj (12 segundos por vuelta)
    _clockController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    // --- ESCUCHANDO EL SENSOR FÍSICO DEL CELULAR ---
    _accelerometerSubscription = accelerometerEvents.listen((AccelerometerEvent event) {
      // Detectamos la fuerza de movimiento en los ejes X e Y (cuando inclinas oagitas el teléfono)
      double fuerzaMovimiento = event.x.abs() + event.y.abs();

      if (fuerzaMovimiento > 2.0) {
        // Acumulamos velocidad extra en el rectángulo según qué tan rápido muevas el cel
        _sensorExtraRotation.value += fuerzaMovimiento * 0.02;
      }
    });

    // Inicializamos las pantallas pasando el controlador y el sensor
    _screens = [
      _HomeTabContent(
        userData: widget.userData,
        clockController: _clockController,
        sensorExtraRotation: _sensorExtraRotation,
      ),
      CalendarScreen(userData: widget.userData),
      AlarmScreen(userData: widget.userData),
    ];
  }

  @override
  void dispose() {
    _accelerometerSubscription?.cancel(); // Apagar el sensor al salir
    _sensorExtraRotation.dispose();
    _clockController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color vermilionPrimary = Color(0xFFFF640A);

    return Scaffold(
      backgroundColor: Colors.black,
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.grey.shade900,
        selectedItemColor: vermilionPrimary,
        unselectedItemColor: Colors.grey,
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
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

// Widget interno de la pestaña de Inicio
class _HomeTabContent extends StatelessWidget {
  final Map<String, dynamic> userData;
  final AnimationController clockController;
  final ValueNotifier<double> sensorExtraRotation;

  const _HomeTabContent({
    required this.userData,
    required this.clockController,
    required this.sensorExtraRotation,
  });

  @override
  Widget build(BuildContext context) {
    final String userName = userData['nombre'] ?? 'Usuario';
    final String userEmail = userData['correo'] ?? '';
    final String userPassword = userData['contrasena'] ?? '';
    final String maskedPassword = userPassword.isNotEmpty ? '********' : '*****';

    const Color vermilionPrimary = Color(0xFFFF640A);
    const Color vermilionLight = Color(0xFFFFB26D);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leadingWidth: 160,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12.0),
          child: AnimatedBuilder(
            // Sincronizamos la animación del reloj Y los eventos del sensor físico
            animation: Listenable.merge([clockController, sensorExtraRotation]),
            builder: (context, child) {
              final int segundos = (clockController.value * 12).toInt();

              // Ángulo base + el impulso de velocidad que le das con el sensor del celular
              double anguloTotal = (clockController.value * 2 * 3.1415926535) + sensorExtraRotation.value;

              return Row(
                children: [
                  // Rectángulo / Cilindro giratorio acelerado por sensor
                  Transform.rotate(
                    angle: anguloTotal,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: vermilionPrimary,
                        borderRadius: BorderRadius.circular(5),
                        boxShadow: [
                          BoxShadow(
                            color: vermilionPrimary.withOpacity(0.5),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Container(
                          width: 3,
                          height: 10,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Contador de segundos
                  Text(
                    '$segundos s',
                    style: const TextStyle(
                      color: vermilionLight,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        title: const Text(
          'With Time',
          style: TextStyle(color: vermilionLight, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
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