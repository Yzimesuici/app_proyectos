import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/date_symbol_data_local.dart'; // <-- 1. Importar esto

class CalendarScreen extends StatefulWidget {
  final Map<String, dynamic> userData;

  const CalendarScreen({super.key, required this.userData});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  Map<DateTime, List<dynamic>> _festivosMap = {};
  bool _isLoading = true;

  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime(2026, 9, 30);
  DateTime _selectedDay = DateTime(2026, 9, 30);

  List<dynamic> _festivosDelDiaSeleccionado = [];

  @override
  void initState() {
    super.initState();
    // 2. Inicializar los datos de fecha en español antes de cargar nada
    initializeDateFormatting('es_ES', null).then((_) {
      _cargarDiasFestivos();
    });
  }

  Future<void> _cargarDiasFestivos() async {
    try {
      final url = Uri.parse('https://date.nager.at/api/v3/PublicHolidays/2026/MX');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        Map<DateTime, List<dynamic>> tempMap = {};

        for (var item in data) {
          DateTime fechaParsed = DateTime.parse(item['date']);
          DateTime fechaNormalizada = DateTime(fechaParsed.year, fechaParsed.month, fechaParsed.day);

          if (tempMap[fechaNormalizada] == null) {
            tempMap[fechaNormalizada] = [];
          }
          tempMap[fechaNormalizada]!.add(item);
        }

        setState(() {
          _festivosMap = tempMap;
          _isLoading = false;
          _actualizarFestivosDelDia(_selectedDay);
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar festivos: $e')),
      );
    }
  }

  List<dynamic> _getFestivosParaDia(DateTime day) {
    DateTime fechaNormalizada = DateTime(day.year, day.month, day.day);
    return _festivosMap[fechaNormalizada] ?? [];
  }

  void _actualizarFestivosDelDia(DateTime day) {
    setState(() {
      _selectedDay = day;
      _festivosDelDiaSeleccionado = _getFestivosParaDia(day);
    });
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
                  titleTextStyle: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  leftChevronIcon: Icon(Icons.chevron_left, color: vermilionLight),
                  rightChevronIcon: Icon(Icons.chevron_right, color: vermilionLight),
                ),
                daysOfWeekStyle: const DaysOfWeekStyle(
                  weekdayStyle: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                  weekendStyle: TextStyle(color: vermilionLight, fontWeight: FontWeight.bold),
                ),
                calendarStyle: CalendarStyle(
                  defaultTextStyle: const TextStyle(color: Colors.white),
                  weekendTextStyle: const TextStyle(color: vermilionLight),
                  outsideTextStyle: TextStyle(color: Colors.grey.shade700),
                  selectedDecoration: const BoxDecoration(
                    color: vermilionPrimary,
                    shape: BoxShape.circle,
                  ),
                  todayDecoration: BoxDecoration(
                    color: vermilionPrimary.withOpacity(0.4),
                    shape: BoxShape.circle,
                  ),
                ),
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                onDaySelected: (selectedDay, focusedDay) {
                  setState(() {
                    _focusedDay = focusedDay;
                  });
                  _actualizarFestivosDelDia(selectedDay);
                },
                onFormatChanged: (format) {
                  setState(() {
                    _calendarFormat = format;
                  });
                },
                onPageChanged: (focusedDay) {
                  _focusedDay = focusedDay;
                },
                eventLoader: _getFestivosParaDia,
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
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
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
                    '${_festivosDelDiaSeleccionado.length} festivos',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                  ),
                ],
              ),
            ),
            _festivosDelDiaSeleccionado.isEmpty
                ? Padding(
              padding: const EdgeInsets.all(30.0),
              child: Center(
                child: Text(
                  'No hay días festivos en esta fecha.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 15),
                ),
              ),
            )
                : ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _festivosDelDiaSeleccionado.length,
              itemBuilder: (context, index) {
                final festivo = _festivosDelDiaSeleccionado[index];
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              festivo['localName'] ?? '',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tipo: ${festivo['types']?[0] ?? 'Oficial'}',
                              style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.celebration, color: vermilionLight, size: 28),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 30),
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