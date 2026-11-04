import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class AlarmScreen extends StatefulWidget {
  final Map<String, dynamic> userData;

  const AlarmScreen({super.key, required this.userData});

  @override
  State<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<AlarmScreen> {
  List<dynamic> _alarmas = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _cargarAlarmasLocales();
  }

  // Obtener la ruta del archivo JSON local en el dispositivo
  Future<File> _getArchivoAlarmas() async {
    final directorio = await getApplicationDocumentsDirectory();
    // Usamos un nombre de archivo único basado en el usuario actual
    final userId = widget.userData['id'] ?? widget.userData['nombre'] ?? 'usuario';
    return File('${directorio.path}/alarmas_$userId.json');
  }

  // Cargar alarmas desde el archivo JSON
  Future<void> _cargarAlarmasLocales() async {
    try {
      final archivo = await _getArchivoAlarmas();
      if (await archivo.exists()) {
        final contenido = await archivo.readAsString();
        setState(() {
          _alarmas = jsonDecode(contenido);
          _isLoading = false;
        });
      } else {
        setState(() {
          _alarmas = [];
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar el JSON local: $e')),
      );
    }
  }

  // Guardar / Modificar la lista completa de alarmas en el archivo JSON
  Future<void> _guardarAlarmasEnJson() async {
    try {
      final archivo = await _getArchivoAlarmas();
      await archivo.writeAsString(jsonEncode(_alarmas));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al modificar el archivo JSON: $e')),
      );
    }
  }

  void _mostrarModalCrearAlarma() {
    final tituloController = TextEditingController();
    TimeOfDay horaSeleccionada = TimeOfDay.now();
    DateTime fechaSeleccionada = DateTime.now();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Nueva Alarma'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: tituloController,
                decoration: const InputDecoration(labelText: 'Título de la alarma'),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  final TimeOfDay? picked = await showTimePicker(
                    context: context,
                    initialTime: horaSeleccionada,
                  );
                  if (picked != null) {
                    setState(() {
                      horaSeleccionada = picked;
                    });
                  }
                },
                child: const Text('Seleccionar Hora'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final titulo = tituloController.text.trim();
                final horaFormateada = '${horaSeleccionada.hour.toString().padLeft(2, '0')}:${horaSeleccionada.minute.toString().padLeft(2, '0')}:00';
                final fechaFormateada = '${fechaSeleccionada.year}-${fechaSeleccionada.month.toString().padLeft(2, '0')}-${fechaSeleccionada.day.toString().padLeft(2, '0')}';

                if (titulo.isEmpty) return;

                // Crear nueva estructura de alarma para el JSON
                final nuevaAlarma = {
                  'id': DateTime.now().millisecondsSinceEpoch.toString(),
                  'titulo': titulo,
                  'hora_alarma': horaFormateada,
                  'fecha_alarma': fechaFormateada,
                  'estado': true,
                };

                setState(() {
                  _alarmas.add(nuevaAlarma);
                });

                // Guardar los cambios directamente en el archivo JSON
                await _guardarAlarmasEnJson();

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Alarma guardada en JSON local exitosamente')),
                );
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
  }

  // Método para modificar el estado de una alarma existente y actualizar el JSON
  Future<void> _cambiarEstadoAlarma(int index, bool valor) async {
    setState(() {
      _alarmas[index]['estado'] = valor;
    });
    await _guardarAlarmasEnJson();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Alarma modificada en el JSON')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestión de Alarmas (JSON Local)'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _alarmas.isEmpty
          ? const Center(child: Text('No tienes alarmas registradas.'))
          : ListView.builder(
        itemCount: _alarmas.length,
        itemBuilder: (context, index) {
          final alarma = _alarmas[index];
          bool estadoBool = alarma['estado'] is bool
              ? alarma['estado']
              : (alarma['estado'].toString() == '1' || alarma['estado'].toString() == 'true');

          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ListTile(
              leading: const Icon(Icons.alarm, color: Colors.blue, size: 30),
              title: Text(alarma['titulo'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('Hora: ${alarma['hora_alarma']} | Fecha: ${alarma['fecha_alarma']}'),
              trailing: Switch(
                value: estadoBool,
                onChanged: (bool value) {
                  _cambiarEstadoAlarma(index, value);
                },
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _mostrarModalCrearAlarma,
        child: const Icon(Icons.add),
      ),
    );
  }
}