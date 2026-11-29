import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';
import '../models/festivo_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EventoLocalModel {
  final String id;
  String titulo;
  String hora;
  String ubicacion;
  String fechaStr;

  EventoLocalModel({
    required this.id,
    required this.titulo,
    required this.hora,
    required this.ubicacion,
    required this.fechaStr,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'titulo': titulo,
    'hora': hora,
    'ubicacion': ubicacion,
    'fechaStr': fechaStr,
  };

  factory EventoLocalModel.fromJson(Map<String, dynamic> json) {
    return EventoLocalModel(
      id: json['id'] ?? '',
      titulo: json['titulo'] ?? '',
      hora: json['hora'] ?? '',
      ubicacion: json['ubicacion'] ?? '',
      fechaStr: json['fechaStr'] ?? '',
    );
  }
}

class CalendarScreen extends StatefulWidget {
  final Map<String, dynamic> userData;

  const CalendarScreen({super.key, required this.userData});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  Map<DateTime, List<dynamic>> _eventosMap = {};
  bool _isLoading = true;

  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime(2026, 9, 30);
  DateTime _selectedDay = DateTime(2026, 9, 30);

  List<dynamic> _eventosDelDiaSeleccionado = [];
  List<EventoLocalModel> _misEventosLocales = [];
  List<FestivoModel> _listaFestivosGlobal = [];

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('es_ES', null).then((_) {
      _cargarDatos();
    });
  }

  Future<void> _cargarDatos() async {
    await _cargarEventosLocales();
    await _cargarApiFestivos();
  }

  // 1. CARGAR CRUD DESDE LOCAL STORAGE (maneja String y migración de StringList vieja)
  Future<void> _cargarEventosLocales() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final Object? rawData = prefs.get('eventos_calendario');

      if (rawData is String) {
        final List<dynamic> decodificado = jsonDecode(rawData);
        _misEventosLocales = decodificado
            .map((item) => EventoLocalModel.fromJson(item))
            .toList();
      } else if (rawData is List) {
        _misEventosLocales = rawData
            .map((item) => EventoLocalModel.fromJson(jsonDecode(item.toString())))
            .toList();
        await _guardarEventosLocales();
      }
    } catch (e) {
      debugPrint('Error al cargar eventos locales: $e');
    }
  }

  // 2. GUARDAR CRUD EN LOCAL STORAGE COMO JSON STRING
  Future<void> _guardarEventosLocales() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String jsonString = jsonEncode(
        _misEventosLocales.map((evento) => evento.toJson()).toList(),
      );
      await prefs.setString('eventos_calendario', jsonString);
      _construirMapaCalendario();
    } catch (e) {
      debugPrint('Error al guardar eventos: $e');
    }
  }

  // 3. CONSUMIR API PÚBLICA
  Future<void> _cargarApiFestivos() async {
    try {
      final url = Uri.parse('https://date.nager.at/api/v3/PublicHolidays/2026/MX');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _listaFestivosGlobal =
            data.map((item) => FestivoModel.fromJson(item)).toList();
      } else {
        debugPrint('Error HTTP: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Falla de red en API: $e');
    } finally {
      _construirMapaCalendario();
    }
  }

  void _construirMapaCalendario() {
    Map<DateTime, List<dynamic>> tempMap = {};

    for (var festivo in _listaFestivosGlobal) {
      DateTime parsed = DateTime.parse(festivo.fecha);
      DateTime norm = DateTime(parsed.year, parsed.month, parsed.day);
      tempMap.putIfAbsent(norm, () => []).add(festivo);
    }

    for (var evento in _misEventosLocales) {
      DateTime parsed = DateTime.parse(evento.fechaStr);
      DateTime norm = DateTime(parsed.year, parsed.month, parsed.day);
      tempMap.putIfAbsent(norm, () => []).add(evento);
    }

    if (!mounted) return;
    setState(() {
      _eventosMap = tempMap;
      _isLoading = false;
      _actualizarDiaSeleccionado(_selectedDay);
    });
  }

  List<dynamic> _obtenerEventosDia(DateTime day) {
    DateTime norm = DateTime(day.year, day.month, day.day);
    return _eventosMap[norm] ?? [];
  }

  void _actualizarDiaSeleccionado(DateTime day) {
    setState(() {
      _selectedDay = day;
      _eventosDelDiaSeleccionado = _obtenerEventosDia(day);
    });
  }

  void _abrirModalEvento({EventoLocalModel? eventoAEditar}) {
    final tituloController = TextEditingController(text: eventoAEditar?.titulo ?? '');
    final horaController = TextEditingController(text: eventoAEditar?.hora ?? '18:00-19:00');
    final ubicacionController = TextEditingController(text: eventoAEditar?.ubicacion ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        title: Text(
          eventoAEditar == null ? 'Nuevo Evento' : 'Editar Evento',
          style: const TextStyle(color: Color(0xFFFFB26D)),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: tituloController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Título',
                  labelStyle: TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: horaController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Hora',
                  labelStyle: TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ubicacionController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Ubicación / Detalles',
                  labelStyle: TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF640A)),
            onPressed: () {
              if (tituloController.text.trim().isEmpty) return;

              String fechaFmt =
                  "${_selectedDay.year}-${_selectedDay.month.toString().padLeft(2, '0')}-${_selectedDay.day.toString().padLeft(2, '0')}";

              if (eventoAEditar == null) {
                final nuevo = EventoLocalModel(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  titulo: tituloController.text.trim(),
                  hora: horaController.text.trim(),
                  ubicacion: ubicacionController.text.trim(),
                  fechaStr: fechaFmt,
                );
                _misEventosLocales.add(nuevo);
              } else {
                eventoAEditar.titulo = tituloController.text.trim();
                eventoAEditar.hora = horaController.text.trim();
                eventoAEditar.ubicacion = ubicacionController.text.trim();
              }

              _guardarEventosLocales();
              Navigator.pop(context);
            },
            child: Text(
              eventoAEditar == null ? 'Guardar' : 'Actualizar',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _eliminarEvento(EventoLocalModel evento) {
    setState(() {
      _misEventosLocales.removeWhere((e) => e.id == evento.id);
    });
    _guardarEventosLocales();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Evento eliminado')),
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
        title: const Text(
          'Tu calendario',
          style: TextStyle(color: vermilionLight, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: vermilionLight),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: vermilionPrimary))
          : SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey.shade900,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade800, width: 1.5),
              ),
              child: TableCalendar(
                firstDay: DateTime(2026, 1, 1),
                lastDay: DateTime(2026, 12, 31),
                focusedDay: _focusedDay,
                calendarFormat: _calendarFormat,
                locale: 'es_ES',
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextStyle: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold),
                  leftChevronIcon:
                  Icon(Icons.chevron_left, color: vermilionLight),
                  rightChevronIcon:
                  Icon(Icons.chevron_right, color: vermilionLight),
                ),
                daysOfWeekStyle: const DaysOfWeekStyle(
                  weekdayStyle: TextStyle(
                      color: Colors.grey, fontWeight: FontWeight.bold),
                  weekendStyle: TextStyle(
                      color: vermilionLight, fontWeight: FontWeight.bold),
                ),
                calendarStyle: CalendarStyle(
                  defaultTextStyle: const TextStyle(color: Colors.white),
                  weekendTextStyle:
                  const TextStyle(color: vermilionLight),
                  outsideTextStyle:
                  TextStyle(color: Colors.grey.shade700),
                  selectedDecoration: const BoxDecoration(
                    color: vermilionPrimary,
                    shape: BoxShape.circle,
                  ),
                  todayDecoration: BoxDecoration(
                    color: vermilionPrimary.withValues(alpha: 0.4),
                    shape: BoxShape.circle,
                  ),
                ),
                selectedDayPredicate: (day) =>
                    isSameDay(_selectedDay, day),
                onDaySelected: (selectedDay, focusedDay) {
                  setState(() {
                    _focusedDay = focusedDay;
                  });
                  _actualizarDiaSeleccionado(selectedDay);
                },
                onFormatChanged: (format) {
                  setState(() {
                    _calendarFormat = format;
                  });
                },
                onPageChanged: (focusedDay) {
                  _focusedDay = focusedDay;
                },
                eventLoader: _obtenerEventosDia,
                calendarBuilders: CalendarBuilders(
                  markerBuilder: (context, date, events) {
                    if (events.isNotEmpty) {
                      return Positioned(
                        bottom: 1,
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: vermilionPrimary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      );
                    }
                    return null;
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 20.0, vertical: 10.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_selectedDay.day} de ${_obtenerNombreMes(_selectedDay.month)} del ${_selectedDay.year}',
                    style: const TextStyle(
                      color: vermilionLight,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${_eventosDelDiaSeleccionado.length} eventos',
                    style: TextStyle(
                        color: Colors.grey.shade400, fontSize: 14),
                  ),
                ],
              ),
            ),
            _eventosDelDiaSeleccionado.isEmpty
                ? Padding(
              padding: const EdgeInsets.all(30.0),
              child: Center(
                child: Text(
                  'No hay eventos ni festivos en esta fecha.',
                  style: TextStyle(
                      color: Colors.grey.shade600, fontSize: 15),
                ),
              ),
            )
                : ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _eventosDelDiaSeleccionado.length,
              itemBuilder: (context, index) {
                final item = _eventosDelDiaSeleccionado[index];
                bool esFestivo = item is FestivoModel;

                return Container(
                  margin: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 6),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade900,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade800),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 4,
                        height: 40,
                        decoration: BoxDecoration(
                          color: vermilionPrimary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              esFestivo
                                  ? item.nombreLocal
                                  : item.titulo,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              esFestivo
                                  ? 'Festivo oficial: ${item.tipo}'
                                  : '${item.hora} · ${item.ubicacion}',
                              style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      if (!esFestivo) ...[
                        IconButton(
                          icon: const Icon(Icons.edit,
                              color: Colors.blueAccent, size: 20),
                          onPressed: () =>
                              _abrirModalEvento(eventoAEditar: item),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete,
                              color: Colors.redAccent, size: 20),
                          onPressed: () => _eliminarEvento(item),
                        ),
                      ] else ...[
                        const Icon(Icons.celebration,
                            color: vermilionLight, size: 28),
                      ],
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: vermilionPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _abrirModalEvento(),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add, size: 24),
                      SizedBox(width: 8),
                      Text(
                        'Agregar evento',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  String _obtenerNombreMes(int mes) {
    const meses = [
      'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
      'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'
    ];
    return meses[mes - 1];
  }
}