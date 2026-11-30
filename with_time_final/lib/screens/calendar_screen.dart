import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import '../models/festivo_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EventoLocalModel {
  final String id;
  String titulo;
  String hora;
  String ubicacion;
  String fechaStr;
  String tipoEvento;
  bool todoElDia;
  String fechaFinStr;
  String horaFin;
  String repetir;
  String recordatorio;
  bool recordatorioConAlarma;
  String invitados;
  String descripcion;

  EventoLocalModel({
    required this.id,
    required this.titulo,
    required this.hora,
    required this.ubicacion,
    required this.fechaStr,
    this.tipoEvento = 'Evento',
    this.todoElDia = false,
    this.fechaFinStr = '',
    this.horaFin = '',
    this.repetir = 'Nunca',
    this.recordatorio = 'Cuando el evento inicia',
    this.recordatorioConAlarma = false,
    this.invitados = '',
    this.descripcion = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'titulo': titulo,
    'hora': hora,
    'ubicacion': ubicacion,
    'fechaStr': fechaStr,
    'tipoEvento': tipoEvento,
    'todoElDia': todoElDia,
    'fechaFinStr': fechaFinStr,
    'horaFin': horaFin,
    'repetir': repetir,
    'recordatorio': recordatorio,
    'recordatorioConAlarma': recordatorioConAlarma,
    'invitados': invitados,
    'descripcion': descripcion,
  };

  factory EventoLocalModel.fromJson(Map<String, dynamic> json) {
    return EventoLocalModel(
      id: json['id'] ?? '',
      titulo: json['titulo'] ?? '',
      hora: json['hora'] ?? '',
      ubicacion: json['ubicacion'] ?? '',
      fechaStr: json['fechaStr'] ?? '',
      tipoEvento: json['tipoEvento'] ?? 'Evento',
      todoElDia: json['todoElDia'] ?? false,
      fechaFinStr: json['fechaFinStr'] ?? '',
      horaFin: json['horaFin'] ?? '',
      repetir: json['repetir'] ?? 'Nunca',
      recordatorio: json['recordatorio'] ?? 'Cuando el evento inicia',
      recordatorioConAlarma: json['recordatorioConAlarma'] ?? false,
      invitados: json['invitados'] ?? '',
      descripcion: json['descripcion'] ?? '',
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
  static const Color vermilionPrimary = Color(0xFFFF640A);
  static const Color vermilionLight = Color(0xFFFFB26D);
  static const Color surfaceBlack = Colors.black;
  static const Color sheetDark = Color(0xFF121212);
  static const Color cardGrey = Color(0xFF212121);
  static const Color borderGrey = Color(0xFF424242);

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

  // 1. CARGAR CRUD DESDE LOCAL STORAGE (maneja String y migracion de StringList vieja)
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

  // 3. CONSUMIR API PUBLICA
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

  // Calcula las fechas repetidas a partir de la opcion "repetir"
  List<DateTime> _expandirFechasRepeticion(EventoLocalModel evento) {
    final DateTime? base = DateTime.tryParse(evento.fechaStr);
    if (base == null) return [];

    final DateTime inicio = DateTime(base.year, base.month, base.day);
    final DateTime? finRaw = evento.fechaFinStr.isNotEmpty
        ? DateTime.tryParse(evento.fechaFinStr)
        : null;
    final DateTime finEvento = finRaw != null
        ? DateTime(finRaw.year, finRaw.month, finRaw.day)
        : inicio;
    final DateTime limiteCalendario = DateTime(2026, 12, 31);

    final List<DateTime> fechas = [];
    final int duracionDias = finEvento.difference(inicio).inDays.clamp(0, 365);

    void agregarRangoDesde(DateTime ocurrenciaInicio) {
      for (int d = 0; d <= duracionDias; d++) {
        final DateTime dia = ocurrenciaInicio.add(Duration(days: d));
        if (!dia.isAfter(limiteCalendario)) {
          fechas.add(DateTime(dia.year, dia.month, dia.day));
        }
      }
    }

    switch (evento.repetir) {
      case 'Todos los dias':
      case 'Todos los días':
        DateTime cursor = inicio;
        while (!cursor.isAfter(limiteCalendario)) {
          agregarRangoDesde(cursor);
          cursor = cursor.add(const Duration(days: 1));
        }
        break;
      case 'Cada semana':
        DateTime cursor = inicio;
        while (!cursor.isAfter(limiteCalendario)) {
          agregarRangoDesde(cursor);
          cursor = cursor.add(const Duration(days: 7));
        }
        break;
      case 'Cada mes':
        int mesIdx = 0;
        while (true) {
          final int totalMeses = (inicio.year * 12 + (inicio.month - 1)) + mesIdx;
          final int anio = totalMeses ~/ 12;
          final int mes = (totalMeses % 12) + 1;
          final int ultimoDiaMes = DateTime(anio, mes + 1, 0).day;
          final int diaAjustado = inicio.day.clamp(1, ultimoDiaMes);
          final DateTime cursor = DateTime(anio, mes, diaAjustado);
          if (cursor.isAfter(limiteCalendario)) break;
          agregarRangoDesde(cursor);
          mesIdx++;
        }
        break;
      case 'Cada ano':
      case 'Cada año':
        int anio = inicio.year;
        while (anio <= limiteCalendario.year) {
          final int ultimoDiaMes = DateTime(anio, inicio.month + 1, 0).day;
          final int diaAjustado = inicio.day.clamp(1, ultimoDiaMes);
          final DateTime cursor = DateTime(anio, inicio.month, diaAjustado);
          if (!cursor.isBefore(inicio) && !cursor.isAfter(limiteCalendario)) {
            agregarRangoDesde(cursor);
          }
          anio++;
        }
        break;
      case 'Nunca':
      default:
        agregarRangoDesde(inicio);
        break;
    }

    return fechas;
  }

  // Programa o actualiza las notificaciones locales segun la opcion "repetir"
  Future<void> _programarNotificacionesRepeticion(EventoLocalModel evento) async {
    try {
      final DateTime? fechaBase = DateTime.tryParse(evento.fechaStr);
      if (fechaBase == null) return;

      final TimeOfDay horaBase = evento.todoElDia
          ? const TimeOfDay(hour: 9, minute: 0)
          : _parsearHoraInicial(evento.hora, esFin: false);

      final DateTime primeraCita = DateTime(
        fechaBase.year,
        fechaBase.month,
        fechaBase.day,
        horaBase.hour,
        horaBase.minute,
      );

      final prefs = await SharedPreferences.getInstance();
      final String logKey = 'notificaciones_repeticion_${evento.id}';

      if (evento.repetir == 'Nunca') {
        await prefs.remove(logKey);
        debugPrint(
          'Notificacion unica programada para "${evento.titulo}" (${primeraCita.toIso8601String()})',
        );
        return;
      }

      final Map<String, dynamic> planNotificacion = {
        'eventoId': evento.id,
        'titulo': evento.titulo,
        'repetir': evento.repetir,
        'hora': evento.todoElDia ? 'Todo el dia' : _formatearHora12(horaBase),
        'conAlarma': evento.recordatorioConAlarma,
        'proximaFecha': primeraCita.toIso8601String(),
      };
      await prefs.setString(logKey, jsonEncode(planNotificacion));
      debugPrint(
        'Notificacion recurrente (${evento.repetir}) registrada para "${evento.titulo}"',
      );
    } catch (e) {
      debugPrint('Error al programar notificacion de repeticion: $e');
    }
  }

  // Muestra aviso visual en la app cuando un evento recurrente aplica en el dia seleccionado
  void _notificarEventosRecurrentesDelDia(DateTime day) {
    if (!mounted) return;
    final List<dynamic> eventosHoy = _obtenerEventosDia(day);
    final List<EventoLocalModel> recurrentesHoy = eventosHoy
        .whereType<EventoLocalModel>()
        .where((ev) => ev.repetir != 'Nunca')
        .toList();

    if (recurrentesHoy.isEmpty) return;

    final EventoLocalModel primero = recurrentesHoy.first;
    final String etiquetaRepeticion = primero.repetir.toLowerCase();
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: cardGrey,
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Notificacion ($etiquetaRepeticion): ${primero.titulo} - ${primero.hora}',
          style: const TextStyle(color: vermilionLight, fontWeight: FontWeight.w600),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _construirMapaCalendario() {
    Map<DateTime, List<dynamic>> tempMap = {};

    for (var festivo in _listaFestivosGlobal) {
      DateTime parsed = DateTime.parse(festivo.fecha);
      DateTime norm = DateTime(parsed.year, parsed.month, parsed.day);
      tempMap.putIfAbsent(norm, () => []).add(festivo);
    }

    for (var evento in _misEventosLocales) {
      final List<DateTime> fechasExpandidas = _expandirFechasRepeticion(evento);
      for (final DateTime norm in fechasExpandidas) {
        final List<dynamic> listaDia = tempMap.putIfAbsent(norm, () => []);
        if (!listaDia.any((e) => e is EventoLocalModel && e.id == evento.id)) {
          listaDia.add(evento);
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _eventosMap = tempMap;
      _isLoading = false;
      _actualizarDiaSeleccionado(_selectedDay, dispararNotificacion: false);
    });
  }

  List<dynamic> _obtenerEventosDia(DateTime day) {
    DateTime norm = DateTime(day.year, day.month, day.day);
    return _eventosMap[norm] ?? [];
  }

  void _actualizarDiaSeleccionado(DateTime day, {bool dispararNotificacion = true}) {
    setState(() {
      _selectedDay = day;
      _eventosDelDiaSeleccionado = _obtenerEventosDia(day);
    });
    if (dispararNotificacion) {
      _notificarEventosRecurrentesDelDia(day);
    }
  }

  String _formatearFechaCorta(DateTime fecha) {
    try {
      final String raw =
      DateFormat('EEE, d \'de\' MMM \'de\' yyyy', 'es_ES').format(fecha);
      return raw.replaceAll('.', '');
    } catch (_) {
      return '${fecha.day}/${fecha.month}/${fecha.year}';
    }
  }

  String _formatearHora12(TimeOfDay time) {
    final int hour12 = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final String hh = hour12.toString().padLeft(2, '0');
    final String mm = time.minute.toString().padLeft(2, '0');
    final String periodo = time.period == DayPeriod.am ? 'a. m.' : 'p. m.';
    return '$hh:$mm $periodo';
  }

  TimeOfDay _parsearHoraInicial(String? rawHora, {bool esFin = false}) {
    final TimeOfDay fallback = esFin
        ? const TimeOfDay(hour: 19, minute: 0)
        : const TimeOfDay(hour: 18, minute: 0);
    if (rawHora == null || rawHora.trim().isEmpty) return fallback;

    final String parte = esFin && rawHora.contains('-')
        ? rawHora.split('-').last.trim()
        : rawHora.split('-').first.trim();

    final RegExpMatch? match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(parte);
    if (match != null) {
      int h = int.tryParse(match.group(1)!) ?? fallback.hour;
      final int m = (int.tryParse(match.group(2)!) ?? 0).clamp(0, 59);
      if (parte.toLowerCase().contains('p') && h < 12) h += 12;
      if (parte.toLowerCase().contains('a') && h == 12) h = 0;
      return TimeOfDay(hour: h.clamp(0, 23), minute: m);
    }
    return fallback;
  }

  ThemeData _temaSelectorCalendario(BuildContext baseContext) {
    final ThemeData baseTheme = Theme.of(baseContext);
    return baseTheme.copyWith(
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: vermilionPrimary,
        onPrimary: Colors.white,
        secondary: vermilionLight,
        onSecondary: Colors.black,
        surface: cardGrey,
        onSurface: Colors.white,
        onSurfaceVariant: vermilionLight,
        outline: borderGrey,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardGrey,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderGrey, width: 1.5),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: vermilionLight,
        ),
      ),
    );
  }

  void _abrirModalEvento({EventoLocalModel? eventoAEditar}) {
    final tituloController =
    TextEditingController(text: eventoAEditar?.titulo ?? '');
    final invitadosController =
    TextEditingController(text: eventoAEditar?.invitados ?? '');
    final descripcionController = TextEditingController(
      text: eventoAEditar?.descripcion.isNotEmpty == true
          ? eventoAEditar!.descripcion
          : (eventoAEditar?.ubicacion ?? ''),
    );

    final tituloFocusNode = FocusNode();
    final invitadosFocusNode = FocusNode();
    final descripcionFocusNode = FocusNode();

    const List<Map<String, dynamic>> tiposEvento = [
      {'label': 'Evento', 'icon': Icons.list_alt},
      {'label': 'Cumpleanos', 'icon': Icons.cake},
      {'label': 'Aniversario', 'icon': Icons.bookmark},
      {'label': 'Cuenta reg..', 'icon': Icons.hourglass_empty},
    ];

    const List<String> opcionesRepetir = [
      'Nunca',
      'Todos los dias',
      'Cada semana',
      'Cada mes',
      'Cada ano',
    ];

    const List<String> opcionesRecordatorio = [
      'Cuando el evento inicia',
      '5 minutos antes',
      '15 minutos antes',
      '30 minutos antes',
      '1 hora antes',
    ];

    String tipoSeleccionado = eventoAEditar?.tipoEvento ?? 'Evento';
    if (!tiposEvento.any((t) => t['label'] == tipoSeleccionado)) {
      tipoSeleccionado = 'Evento';
    }

    bool todoElDia = eventoAEditar?.todoElDia ?? false;
    DateTime fechaDesde = eventoAEditar != null && eventoAEditar.fechaStr.isNotEmpty
        ? DateTime.tryParse(eventoAEditar.fechaStr) ?? _selectedDay
        : _selectedDay;
    DateTime fechaHasta =
    eventoAEditar != null && eventoAEditar.fechaFinStr.isNotEmpty
        ? DateTime.tryParse(eventoAEditar.fechaFinStr) ?? fechaDesde
        : fechaDesde;

    TimeOfDay horaDesde = _parsearHoraInicial(eventoAEditar?.hora, esFin: false);
    TimeOfDay horaHasta = eventoAEditar?.horaFin.isNotEmpty == true
        ? _parsearHoraInicial(eventoAEditar!.horaFin, esFin: true)
        : _parsearHoraInicial(eventoAEditar?.hora, esFin: true);

    String repetir = opcionesRepetir.contains(eventoAEditar?.repetir)
        ? eventoAEditar!.repetir
        : 'Nunca';
    String recordatorio =
    opcionesRecordatorio.contains(eventoAEditar?.recordatorio)
        ? eventoAEditar!.recordatorio
        : 'Cuando el evento inicia';
    bool recordatorioConAlarma = eventoAEditar?.recordatorioConAlarma ?? false;

    void cerrarTeclado() {
      FocusManager.instance.primaryFocus?.unfocus();
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: borderGrey, width: 1.5),
      ),
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> elegirFecha({required bool esInicio}) async {
              cerrarTeclado();
              final DateTime inicial = esInicio ? fechaDesde : fechaHasta;
              final DateTime? picked = await showDatePicker(
                context: context,
                initialDate: inicial,
                firstDate: DateTime(2020, 1, 1),
                lastDate: DateTime(2035, 12, 31),
                builder: (pickerContext, child) {
                  return Theme(
                    data: _temaSelectorCalendario(pickerContext),
                    child: Localizations.override(
                      context: pickerContext,
                      locale: const Locale('es', 'ES'),
                      child: child ?? const SizedBox.shrink(),
                    ),
                  );
                },
              );
              if (picked != null) {
                setModalState(() {
                  if (esInicio) {
                    fechaDesde = picked;
                    if (fechaHasta.isBefore(fechaDesde)) {
                      fechaHasta = fechaDesde;
                    }
                  } else {
                    fechaHasta = picked.isBefore(fechaDesde) ? fechaDesde : picked;
                  }
                });
              }
            }

            Future<void> elegirHora({required bool esInicio}) async {
              cerrarTeclado();
              final TimeOfDay inicial = esInicio ? horaDesde : horaHasta;
              final TimeOfDay? picked = await showTimePicker(
                context: context,
                initialTime: inicial,
                builder: (pickerContext, child) {
                  return Theme(
                    data: _temaSelectorCalendario(pickerContext),
                    child: Localizations.override(
                      context: pickerContext,
                      locale: const Locale('es', 'ES'),
                      child: child ?? const SizedBox.shrink(),
                    ),
                  );
                },
              );
              if (picked != null) {
                setModalState(() {
                  if (esInicio) {
                    horaDesde = picked;
                  } else {
                    horaHasta = picked;
                  }
                });
              }
            }

            Future<void> elegirOpcionLista({
              required String titulo,
              required List<String> opciones,
              required String actual,
              required ValueChanged<String> onSelect,
            }) async {
              cerrarTeclado();
              await showModalBottomSheet<void>(
                context: context,
                backgroundColor: cardGrey,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                  side: BorderSide(color: borderGrey, width: 1.5),
                ),
                builder: (optContext) {
                  return SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            titulo,
                            style: const TextStyle(
                              color: vermilionLight,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        ...opciones.map((op) {
                          final bool sel = op == actual;
                          return ListTile(
                            title: Text(
                              op,
                              style: TextStyle(
                                color: sel ? vermilionPrimary : Colors.white,
                                fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            trailing: sel
                                ? const Icon(Icons.check, color: vermilionPrimary)
                                : null,
                            onTap: () {
                              onSelect(op);
                              Navigator.pop(optContext);
                            },
                          );
                        }),
                      ],
                    ),
                  );
                },
              );
            }

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 14,
                  right: 14,
                  top: 14,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                ),
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Encabezado estilo "Anadir evento"
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            eventoAEditar == null ? 'Anadir evento' : 'Editar evento',
                            style: const TextStyle(
                              color: vermilionLight,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Row(
                            children: [
                              TextButton(
                                onPressed: () {
                                  cerrarTeclado();
                                  Navigator.pop(modalContext);
                                },
                                child: Text(
                                  'Cancelar',
                                  style: TextStyle(color: Colors.grey.shade400),
                                ),
                              ),
                              const SizedBox(width: 6),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: vermilionPrimary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () async {
                                  if (tituloController.text.trim().isEmpty) return;

                                  String fechaFmt =
                                      "${fechaDesde.year}-${fechaDesde.month.toString().padLeft(2, '0')}-${fechaDesde.day.toString().padLeft(2, '0')}";
                                  String fechaFinFmt =
                                      "${fechaHasta.year}-${fechaHasta.month.toString().padLeft(2, '0')}-${fechaHasta.day.toString().padLeft(2, '0')}";
                                  String horaResumen = todoElDia
                                      ? 'Todo el dia'
                                      : '${_formatearHora12(horaDesde)} - ${_formatearHora12(horaHasta)}';
                                  String ubicacionResumen =
                                  invitadosController.text.trim().isNotEmpty
                                      ? invitadosController.text.trim()
                                      : descripcionController.text.trim();

                                  late final EventoLocalModel eventoGuardado;
                                  if (eventoAEditar == null) {
                                    eventoGuardado = EventoLocalModel(
                                      id: DateTime.now()
                                          .millisecondsSinceEpoch
                                          .toString(),
                                      titulo: tituloController.text.trim(),
                                      hora: horaResumen,
                                      ubicacion: ubicacionResumen,
                                      fechaStr: fechaFmt,
                                      tipoEvento: tipoSeleccionado,
                                      todoElDia: todoElDia,
                                      fechaFinStr: fechaFinFmt,
                                      horaFin: _formatearHora12(horaHasta),
                                      repetir: repetir,
                                      recordatorio: recordatorio,
                                      recordatorioConAlarma: recordatorioConAlarma,
                                      invitados: invitadosController.text.trim(),
                                      descripcion:
                                      descripcionController.text.trim(),
                                    );
                                    _misEventosLocales.add(eventoGuardado);
                                  } else {
                                    eventoAEditar.titulo =
                                        tituloController.text.trim();
                                    eventoAEditar.hora = horaResumen;
                                    eventoAEditar.ubicacion = ubicacionResumen;
                                    eventoAEditar.fechaStr = fechaFmt;
                                    eventoAEditar.tipoEvento = tipoSeleccionado;
                                    eventoAEditar.todoElDia = todoElDia;
                                    eventoAEditar.fechaFinStr = fechaFinFmt;
                                    eventoAEditar.horaFin =
                                        _formatearHora12(horaHasta);
                                    eventoAEditar.repetir = repetir;
                                    eventoAEditar.recordatorio = recordatorio;
                                    eventoAEditar.recordatorioConAlarma =
                                        recordatorioConAlarma;
                                    eventoAEditar.invitados =
                                        invitadosController.text.trim();
                                    eventoAEditar.descripcion =
                                        descripcionController.text.trim();
                                    eventoGuardado = eventoAEditar;
                                  }

                                  cerrarTeclado();
                                  await _programarNotificacionesRepeticion(
                                      eventoGuardado);
                                  await _guardarEventosLocales();
                                  if (!mounted) return;
                                  Navigator.pop(modalContext);

                                  if (repetir != 'Nunca') {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: cardGrey,
                                        content: Text(
                                          'Notificaciones activadas: se repetira "$repetir"',
                                          style: const TextStyle(
                                              color: vermilionLight),
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: Text(
                                  eventoAEditar == null ? 'Guardar' : 'Actualizar',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Fila superior de 4 tipos: Evento, Cumpleanos, Aniversario, Cuenta reg..
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: tiposEvento.map((item) {
                          final String label = item['label'] as String;
                          final IconData icon = item['icon'] as IconData;
                          final bool selected = tipoSeleccionado == label;
                          final Color itemColor =
                          selected ? vermilionPrimary : Colors.grey.shade400;

                          return Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () {
                                cerrarTeclado();
                                setModalState(() => tipoSeleccionado = label);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(icon, color: itemColor, size: 24),
                                    const SizedBox(height: 5),
                                    Text(
                                      label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: itemColor,
                                        fontSize: 12,
                                        fontWeight: selected
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),

                      // Tarjeta: Ingresar titulo del evento (solo abre teclado al tocar este cuadro)
                      Container(
                        padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: cardGrey,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: borderGrey, width: 1.5),
                        ),
                        child: TextField(
                          controller: tituloController,
                          focusNode: tituloFocusNode,
                          autofocus: false,
                          onTapOutside: (_) => tituloFocusNode.unfocus(),
                          style: const TextStyle(color: Colors.white, fontSize: 15),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: 'Ingresar titulo del $tipoSeleccionado'
                                .replaceAll('Cuenta reg..', 'cuenta regresiva'),
                            hintStyle: TextStyle(
                                color: Colors.grey.shade400, fontSize: 15),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Tarjeta: Todo el dia, Desde, Hasta
                      Container(
                        decoration: BoxDecoration(
                          color: cardGrey,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: borderGrey, width: 1.5),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Todo el dia',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 15),
                                  ),
                                  Switch(
                                    value: todoElDia,
                                    activeThumbColor: Colors.white,
                                    activeTrackColor: vermilionPrimary,
                                    inactiveThumbColor: Colors.grey.shade400,
                                    inactiveTrackColor: surfaceBlack,
                                    onChanged: (v) {
                                      cerrarTeclado();
                                      setModalState(() => todoElDia = v);
                                    },
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Desde',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 15),
                                  ),
                                  Row(
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          InkWell(
                                            onTap: () => elegirFecha(esInicio: true),
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(
                                                  vertical: 2),
                                              child: Text(
                                                _formatearFechaCorta(fechaDesde),
                                                style: TextStyle(
                                                  color: Colors.grey.shade300,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (!todoElDia)
                                            InkWell(
                                              onTap: () => elegirHora(esInicio: true),
                                              child: Padding(
                                                padding: const EdgeInsets.symmetric(
                                                    vertical: 2),
                                                child: Text(
                                                  _formatearHora12(horaDesde),
                                                  style: const TextStyle(
                                                    color: vermilionLight,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(width: 8),
                                      InkWell(
                                        onTap: () => elegirFecha(esInicio: true),
                                        child: const Icon(Icons.chevron_right,
                                            color: vermilionLight),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Hasta',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 15),
                                  ),
                                  Row(
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          InkWell(
                                            onTap: () => elegirFecha(esInicio: false),
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(
                                                  vertical: 2),
                                              child: Text(
                                                _formatearFechaCorta(fechaHasta),
                                                style: TextStyle(
                                                  color: Colors.grey.shade300,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (!todoElDia)
                                            InkWell(
                                              onTap: () => elegirHora(esInicio: false),
                                              child: Padding(
                                                padding: const EdgeInsets.symmetric(
                                                    vertical: 2),
                                                child: Text(
                                                  _formatearHora12(horaHasta),
                                                  style: const TextStyle(
                                                    color: vermilionLight,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(width: 8),
                                      InkWell(
                                        onTap: () => elegirFecha(esInicio: false),
                                        child: const Icon(Icons.chevron_right,
                                            color: vermilionLight),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Tarjeta: Repetir
                      Container(
                        decoration: BoxDecoration(
                          color: cardGrey,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: borderGrey, width: 1.5),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => elegirOpcionLista(
                            titulo: 'Repetir',
                            opciones: opcionesRepetir,
                            actual: repetir,
                            onSelect: (val) => setModalState(() => repetir = val),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Repetir',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 15),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      repetir,
                                      style: const TextStyle(
                                        color: vermilionLight,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(Icons.chevron_right,
                                        color: vermilionLight),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Tarjeta: Recordatorios + Recordatorios con alarma
                      Container(
                        decoration: BoxDecoration(
                          color: cardGrey,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: borderGrey, width: 1.5),
                        ),
                        child: Column(
                          children: [
                            InkWell(
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(18)),
                              onTap: () => elegirOpcionLista(
                                titulo: 'Recordatorios',
                                opciones: opcionesRecordatorio,
                                actual: recordatorio,
                                onSelect: (val) =>
                                    setModalState(() => recordatorio = val),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 14),
                                child: Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Recordatorios',
                                      style: TextStyle(
                                          color: Colors.white, fontSize: 15),
                                    ),
                                    Row(
                                      children: [
                                        Text(
                                          recordatorio,
                                          style: TextStyle(
                                            color: Colors.grey.shade300,
                                            fontSize: 13,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Icon(Icons.chevron_right,
                                            color: vermilionLight),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Recordatorios con alarma',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 15),
                                  ),
                                  Switch(
                                    value: recordatorioConAlarma,
                                    activeThumbColor: Colors.white,
                                    activeTrackColor: vermilionPrimary,
                                    inactiveThumbColor: Colors.grey.shade400,
                                    inactiveTrackColor: surfaceBlack,
                                    onChanged: (v) {
                                      cerrarTeclado();
                                      setModalState(
                                              () => recordatorioConAlarma = v);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Tarjeta: Invitados y Descripcion (solo abren teclado al tocar cada cuadro)
                      Container(
                        padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: cardGrey,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: borderGrey, width: 1.5),
                        ),
                        child: Column(
                          children: [
                            TextField(
                              controller: invitadosController,
                              focusNode: invitadosFocusNode,
                              autofocus: false,
                              onTapOutside: (_) => invitadosFocusNode.unfocus(),
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 15),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                hintText: 'Invitados',
                                hintStyle: TextStyle(
                                    color: Colors.grey.shade400, fontSize: 15),
                              ),
                            ),
                            const Divider(color: borderGrey, height: 1),
                            TextField(
                              controller: descripcionController,
                              focusNode: descripcionFocusNode,
                              autofocus: false,
                              onTapOutside: (_) => descripcionFocusNode.unfocus(),
                              maxLines: 2,
                              minLines: 1,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 15),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                hintText: 'Descripcion',
                                hintStyle: TextStyle(
                                    color: Colors.grey.shade400, fontSize: 15),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _eliminarEvento(EventoLocalModel evento) async {
    setState(() {
      _misEventosLocales.removeWhere((e) => e.id == evento.id);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('notificaciones_repeticion_${evento.id}');
    await _guardarEventosLocales();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Evento eliminado')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceBlack,
      appBar: AppBar(
        backgroundColor: surfaceBlack,
        title: const Text(
          'Tu calendario',
          style: TextStyle(color: vermilionLight, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: vermilionLight),
      ),
      body: _isLoading
          ? const Center(
          child: CircularProgressIndicator(color: vermilionPrimary))
          : SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: cardGrey,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderGrey, width: 1.5),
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
                  TextStyle(color: Colors.grey.shade600),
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
                      color: Colors.grey.shade500, fontSize: 15),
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
                final String detalleEvento = esFestivo
                    ? 'Festivo oficial: ${item.tipo}'
                    : item.repetir != 'Nunca'
                    ? '${item.hora} · ${item.ubicacion} · Repite: ${item.repetir}'
                    : '${item.hora} · ${item.ubicacion}';

                return Container(
                  margin: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 6),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardGrey,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: borderGrey, width: 1.5),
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
                              detalleEvento,
                              style: TextStyle(
                                  color: Colors.grey.shade300,
                                  fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      if (!esFestivo) ...[
                        IconButton(
                          icon: const Icon(Icons.edit,
                              color: vermilionLight, size: 20),
                          onPressed: () =>
                              _abrirModalEvento(eventoAEditar: item),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete,
                              color: vermilionPrimary, size: 20),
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
      'enero',
      'febrero',
      'marzo',
      'abril',
      'mayo',
      'junio',
      'julio',
      'agosto',
      'septiembre',
      'octubre',
      'noviembre',
      'diciembre'
    ];
    return meses[mes - 1];
  }
}
