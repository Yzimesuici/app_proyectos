import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import '../main.dart' show scheduleCalendarNotification, cancelCalendarNotification;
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
    this.recordatorio = '1 hora antes',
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
      recordatorio: json['recordatorio'] ?? '1 hora antes',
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
  // Rango dinámico: depende del año en el que estamos (ya no está fijo en 2026)
  final DateTime _primerDia = DateTime(DateTime.now().year - 2, 1, 1);
  final DateTime _ultimoDia = DateTime(DateTime.now().year + 3, 12, 31);
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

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
    // Reprograma las notificaciones de los próximos recordatorios
    unawaited(_reprogramarNotificaciones());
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

  // 3. CONSUMIR API PUBLICA (festivos de cada año visible en el calendario)
  Future<void> _cargarApiFestivos() async {
    try {
      final List<int> anios = [
        for (int a = _primerDia.year; a <= _ultimoDia.year; a++) a,
      ];
      final List<List<FestivoModel>> resultados =
      await Future.wait(anios.map(_cargarFestivosDelAnio));
      _listaFestivosGlobal = resultados.expand((lista) => lista).toList();
    } catch (e) {
      debugPrint('Falla de red en API: $e');
    } finally {
      _construirMapaCalendario();
    }
  }

  Future<List<FestivoModel>> _cargarFestivosDelAnio(int anio) async {
    try {
      final url =
      Uri.parse('https://date.nager.at/api/v3/PublicHolidays/$anio/MX');
      final response = await http.get(url).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((item) => FestivoModel.fromJson(item)).toList();
      }
      debugPrint('Error HTTP $anio: ${response.statusCode}');
    } catch (e) {
      debugPrint('Festivos $anio no disponibles: $e');
    }
    return [];
  }

  bool _esCumple(String tipo) => tipo == 'Cumpleanos' || tipo == 'Cumpleaños';

  static DateTime _soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);

  // Fechas (solo dia) en las que EMPIEZA cada ocurrencia del evento.
  // Los cumpleaños se repiten siempre cada año, mismo dia y mes.
  // Se usa DateTime(y, m, d + n) en vez de sumar Duration(days) para no
  // desfasar fechas en cambios de horario (Reynosa/Matamoros usan horario de verano).
  List<DateTime> _iniciosOcurrencias(
      EventoLocalModel evento, {
        required DateTime limite,
        DateTime? desdeFecha,
      }) {
    final DateTime? base = DateTime.tryParse(evento.fechaStr);
    if (base == null) return [];

    final DateTime inicio = _soloFecha(base);
    final bool esCumple = _esCumple(evento.tipoEvento);
    final String modo = esCumple ? 'Cada ano' : evento.repetir;
    final List<DateTime> inicios = [];

    switch (modo) {
      case 'Todos los dias':
      case 'Todos los días':
        for (DateTime c = inicio;
        !c.isAfter(limite);
        c = DateTime(c.year, c.month, c.day + 1)) {
          inicios.add(c);
        }
        break;
      case 'Cada semana':
        for (DateTime c = inicio;
        !c.isAfter(limite);
        c = DateTime(c.year, c.month, c.day + 7)) {
          inicios.add(c);
        }
        break;
      case 'Cada mes':
        for (int i = 0;; i++) {
          final int total = inicio.year * 12 + (inicio.month - 1) + i;
          final int anio = total ~/ 12;
          final int mes = (total % 12) + 1;
          final int ultimoDiaMes = DateTime(anio, mes + 1, 0).day;
          final int dia = inicio.day.clamp(1, ultimoDiaMes);
          final DateTime c = DateTime(anio, mes, dia);
          if (c.isAfter(limite)) break;
          inicios.add(c);
        }
        break;
      case 'Cada ano':
      case 'Cada año':
      // Cumpleaños: tambien aparece en años anteriores al registrado
        final int anioInicial =
        (esCumple && desdeFecha != null) ? desdeFecha.year : inicio.year;
        for (int a = anioInicial; a <= limite.year; a++) {
          final int ultimoDiaMes = DateTime(a, inicio.month + 1, 0).day;
          final int dia = inicio.day.clamp(1, ultimoDiaMes);
          final DateTime c = DateTime(a, inicio.month, dia);
          if (c.isAfter(limite)) continue;
          if (!esCumple && c.isBefore(inicio)) continue;
          inicios.add(c);
        }
        break;
      case 'Nunca':
      default:
        inicios.add(inicio);
        break;
    }
    return inicios;
  }

  // Dias del calendario que ocupa el evento (incluye rangos Desde/Hasta)
  List<DateTime> _expandirFechasRepeticion(EventoLocalModel evento) {
    final DateTime? base = DateTime.tryParse(evento.fechaStr);
    if (base == null) return [];

    final DateTime inicio = _soloFecha(base);
    final DateTime? finRaw = evento.fechaFinStr.isNotEmpty
        ? DateTime.tryParse(evento.fechaFinStr)
        : null;
    final DateTime finEvento = finRaw != null ? _soloFecha(finRaw) : inicio;
    final int duracionDias = DateTime.utc(finEvento.year, finEvento.month, finEvento.day)
        .difference(DateTime.utc(inicio.year, inicio.month, inicio.day))
        .inDays
        .clamp(0, 365);

    final List<DateTime> fechas = [];
    final List<DateTime> inicios = _iniciosOcurrencias(
      evento,
      limite: _ultimoDia,
      desdeFecha: _primerDia,
    );
    for (final DateTime s in inicios) {
      for (int d = 0; d <= duracionDias; d++) {
        final DateTime dia = DateTime(s.year, s.month, s.day + d);
        if (!dia.isAfter(_ultimoDia)) fechas.add(dia);
      }
    }
    return fechas;
  }

  // ---------------- NOTIFICACIONES REALES ----------------
  static const int _maxNotifPorEvento = 30;

  // Id estable (no depende de hashCode, que puede cambiar entre ejecuciones)
  int _idNotificacion(String eventoId, int slot) {
    int h = 0;
    for (final int c in eventoId.codeUnits) {
      h = (h * 31 + c) & 0x3FFFFFF;
    }
    return h * 32 + slot; // maximo 2147483647
  }

  DateTime _momentoRecordatorio(DateTime inicio, String recordatorio) {
    switch (recordatorio) {
      case '6 horas antes':
        return inicio.subtract(const Duration(hours: 6));
      case '1 dia antes':
        return DateTime(inicio.year, inicio.month, inicio.day - 1, inicio.hour, inicio.minute);
      case '2 dias antes':
        return DateTime(inicio.year, inicio.month, inicio.day - 2, inicio.hour, inicio.minute);
      case '3 dias antes':
        return DateTime(inicio.year, inicio.month, inicio.day - 3, inicio.hour, inicio.minute);
      case '1 semana antes':
        return DateTime(inicio.year, inicio.month, inicio.day - 7, inicio.hour, inicio.minute);
      case '1 hora antes':
      default:
        return inicio.subtract(const Duration(hours: 1));
    }
  }

  String _textoAnticipacion(String recordatorio) {
    switch (recordatorio) {
      case '6 horas antes':
        return 'Faltan 6 horas';
      case '1 dia antes':
        return 'Falta 1 día';
      case '2 dias antes':
        return 'Faltan 2 días';
      case '3 dias antes':
        return 'Faltan 3 días';
      case '1 semana antes':
        return 'Falta 1 semana';
      case '1 hora antes':
      default:
        return 'Falta 1 hora';
    }
  }

  Future<void> _cancelarNotificacionesEvento(String eventoId,
      {int desdeSlot = 0}) async {
    for (int s = desdeSlot; s < _maxNotifPorEvento; s++) {
      try {
        await cancelCalendarNotification(_idNotificacion(eventoId, s));
      } catch (_) {}
    }
  }

  // Programa las proximas ocurrencias del evento. Devuelve cuantas quedaron programadas.
  Future<int> _programarNotificacionesEvento(
      EventoLocalModel evento, {
        bool limpiarSobrantes = true,
      }) async {
    try {
      final DateTime ahora = DateTime.now();
      final TimeOfDay horaBase = evento.todoElDia
          ? const TimeOfDay(hour: 9, minute: 0)
          : _parsearHoraInicial(evento.hora, esFin: false);

      final List<DateTime> inicios = _iniciosOcurrencias(
        evento,
        limite: DateTime(ahora.year, ahora.month, ahora.day + 400),
      );

      final String titulo = _esCumple(evento.tipoEvento)
          ? 'Cumpleaños: ${evento.titulo}'
          : evento.titulo;
      final String cuando =
      evento.todoElDia ? 'Todo el día' : _formatearHora12(horaBase);

      int slot = 0;
      for (final DateTime dia in inicios) {
        if (slot >= _maxNotifPorEvento) break;
        final DateTime inicio = DateTime(
            dia.year, dia.month, dia.day, horaBase.hour, horaBase.minute);
        final DateTime aviso = _momentoRecordatorio(inicio, evento.recordatorio);
        if (!aviso.isAfter(ahora)) continue;

        await scheduleCalendarNotification(
          id: _idNotificacion(evento.id, slot),
          title: titulo,
          body:
          '${_textoAnticipacion(evento.recordatorio)} · ${_formatearFechaCorta(inicio)} · $cuando',
          scheduledDate: aviso,
        );
        slot++;
      }

      if (limpiarSobrantes) {
        await _cancelarNotificacionesEvento(evento.id, desdeSlot: slot);
      }
      return slot;
    } catch (e) {
      debugPrint('Error al programar notificaciones: $e');
      return 0;
    }
  }

  Future<void> _reprogramarNotificaciones() async {
    for (final EventoLocalModel e
    in List<EventoLocalModel>.from(_misEventosLocales)) {
      await _programarNotificacionesEvento(e, limpiarSobrantes: false);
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
      {'label': 'Cumpleaños', 'icon': Icons.cake},
      {'label': 'Cuenta reg..', 'icon': Icons.hourglass_empty},
    ];

    const List<String> frecuenciasRepetir = [
      'Todos los dias',
      'Cada semana',
      'Cada mes',
      'Cada ano',
    ];

    const List<String> opcionesRecordatorio = [
      '1 hora antes',
      '6 horas antes',
      '1 dia antes',
      '2 dias antes',
      '3 dias antes',
      '1 semana antes',
    ];

    String tipoSeleccionado = eventoAEditar?.tipoEvento ?? 'Evento';
    if (tipoSeleccionado == 'Cumpleanos') tipoSeleccionado = 'Cumpleaños';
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

    // repetir: 'Nunca' = No; cualquier frecuencia = Si
    String repetir = frecuenciasRepetir.contains(eventoAEditar?.repetir)
        ? eventoAEditar!.repetir
        : 'Nunca';
    String ultimaFrecuencia = repetir == 'Nunca' ? 'Cada semana' : repetir;
    String recordatorio =
    opcionesRecordatorio.contains(eventoAEditar?.recordatorio)
        ? eventoAEditar!.recordatorio
        : '1 hora antes';
    bool recordatorioConAlarma = eventoAEditar?.recordatorioConAlarma ?? false;

    void cerrarTeclado() {
      FocusManager.instance.primaryFocus?.unfocus();
    }

    // Si "Hasta" queda antes que "Desde" (ej. 6:30 a. m. -> 5:30 a. m. el mismo dia),
    // "Desde" pasa automaticamente un dia atras.
    void normalizarRango() {
      if (fechaHasta.isBefore(fechaDesde)) fechaHasta = fechaDesde;
      if (todoElDia) return;
      final DateTime inicio = DateTime(fechaDesde.year, fechaDesde.month,
          fechaDesde.day, horaDesde.hour, horaDesde.minute);
      final DateTime fin = DateTime(fechaHasta.year, fechaHasta.month,
          fechaHasta.day, horaHasta.hour, horaHasta.minute);
      if (fin.isBefore(inicio)) {
        fechaDesde =
            DateTime(fechaDesde.year, fechaDesde.month, fechaDesde.day - 1);
      }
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
                  } else {
                    fechaHasta = picked;
                  }
                  normalizarRango();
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
                  normalizarRango();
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
                                  normalizarRango();
                                  if (_esCumple(tipoSeleccionado)) {
                                    repetir = 'Cada ano';
                                  }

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
                                  await _guardarEventosLocales();
                                  final int programadas =
                                  await _programarNotificacionesEvento(
                                      eventoGuardado);
                                  if (!mounted) return;
                                  final messenger =
                                  ScaffoldMessenger.of(this.context);
                                  Navigator.pop(modalContext);

                                  messenger.showSnackBar(
                                    SnackBar(
                                      backgroundColor: cardGrey,
                                      content: Text(
                                        programadas > 0
                                            ? 'Recordatorio programado: $recordatorio'
                                            : 'Evento guardado (el recordatorio ya pasó para esa fecha)',
                                        style: const TextStyle(
                                            color: vermilionLight),
                                      ),
                                    ),
                                  );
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

                      // Fila superior de tipos: Evento, Cumpleaños, Cuenta reg..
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
                                setModalState(() {
                                  final bool eraCumple = _esCumple(tipoSeleccionado);
                                  tipoSeleccionado = label;
                                  if (_esCumple(label)) {
                                    todoElDia = true;
                                    repetir = 'Cada ano';
                                  } else if (eraCumple) {
                                    repetir = 'Nunca';
                                  }
                                  normalizarRango();
                                });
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
                                      setModalState(() {
                                        todoElDia = v;
                                        normalizarRango();
                                      });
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

                      // Tarjeta: Repetir (Si / No)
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
                                    'Repetir',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 15),
                                  ),
                                  Row(
                                    children: [
                                      Text(
                                        (_esCumple(tipoSeleccionado) ||
                                            repetir != 'Nunca')
                                            ? 'Sí'
                                            : 'No',
                                        style: const TextStyle(
                                          color: vermilionLight,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Switch(
                                        value: _esCumple(tipoSeleccionado) ||
                                            repetir != 'Nunca',
                                        activeThumbColor: Colors.white,
                                        activeTrackColor: vermilionPrimary,
                                        inactiveThumbColor: Colors.grey.shade400,
                                        inactiveTrackColor: surfaceBlack,
                                        onChanged: _esCumple(tipoSeleccionado)
                                            ? null
                                            : (v) {
                                          cerrarTeclado();
                                          setModalState(() => repetir =
                                          v ? ultimaFrecuencia : 'Nunca');
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (_esCumple(tipoSeleccionado))
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                child: Text(
                                  'Los cumpleaños se repiten cada año el mismo día y mes.',
                                  style: TextStyle(
                                      color: Colors.grey.shade400, fontSize: 12),
                                ),
                              )
                            else if (repetir != 'Nunca') ...[
                              const Divider(color: borderGrey, height: 1),
                              InkWell(
                                borderRadius: const BorderRadius.vertical(
                                    bottom: Radius.circular(18)),
                                onTap: () => elegirOpcionLista(
                                  titulo: 'Frecuencia',
                                  opciones: frecuenciasRepetir,
                                  actual: repetir,
                                  onSelect: (val) => setModalState(() {
                                    repetir = val;
                                    ultimaFrecuencia = val;
                                  }),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 14),
                                  child: Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Frecuencia',
                                        style: TextStyle(
                                            color: Colors.white, fontSize: 15),
                                      ),
                                      Row(
                                        children: [
                                          Text(
                                            repetir,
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
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Tarjeta: Recordatorios
                      Container(
                        decoration: BoxDecoration(
                          color: cardGrey,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: borderGrey, width: 1.5),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
    await _cancelarNotificacionesEvento(evento.id);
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
                firstDay: _primerDia,
                lastDay: _ultimoDia,
                focusedDay: _focusedDay,
                calendarFormat: _calendarFormat,
                // Sin swipe propio: asi deslizar cambia de pantalla (los meses se cambian con las flechas)
                availableGestures: AvailableGestures.none,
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
