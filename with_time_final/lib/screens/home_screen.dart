import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart'
    show
        enableEdgeToEdgeSystemUI,
        withTimeAlarmCallback,
        localNotificationsPlugin,
        kUiPortName,
        kBgPortName;
import 'calendar_screen.dart';

class HomeScreen extends StatefulWidget {
  final Map<String, dynamic> userData;

  const HomeScreen({super.key, required this.userData});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final PageController _pageController = PageController();
  late final List<Widget> _screens;

  Color _colorDeTab(int index) {
    if (index == 0) return const Color(0xFFFAF3EA);
    if (index == 1) return const Color(0xFFFAF3EA);
    return const Color(0xFFFAF3EA);
  }

  @override
  void initState() {
    super.initState();
    // _KeepAlivePage evita que al deslizar se destruya la pantalla anterior
    // (la de alarmas debe seguir viva para que la alarma pueda sonar).
    _screens = [
      _KeepAlivePage(child: _AlarmHomeTab(userData: widget.userData)),
      _KeepAlivePage(child: CalendarScreen(userData: widget.userData)),
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      enableEdgeToEdgeSystemUI(backgroundColor: _colorDeTab(_currentIndex));
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color bgCream = Color(0xFFFAF3EA);
    const Color accentOrange = Color(0xFFF27D31);
    const Color textDark = Color(0xFF4A2511);
    const Color textMuted = Color(0xFF8C7A6B);

    return Scaffold(
      backgroundColor: bgCream,
      extendBody: true,
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) {
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() {
            _currentIndex = index;
          });
          enableEdgeToEdgeSystemUI(backgroundColor: _colorDeTab(index));
        },
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: bgCream.withValues(alpha: 0.92),
          border: Border(
            top: BorderSide(color: textDark.withValues(alpha: 0.08)),
          ),
        ),
        child: SafeArea(
          top: false,
          child: BottomNavigationBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            type: BottomNavigationBarType.fixed,
            currentIndex: _currentIndex,
            selectedItemColor: accentOrange,
            unselectedItemColor: textMuted,
            selectedLabelStyle:
                const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            unselectedLabelStyle: const TextStyle(fontSize: 12),
            onTap: (index) {
              _pageController.animateToPage(
                index,
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOut,
              );
            },
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.alarm),
                label: 'Alarma',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.calendar_month),
                label: 'Calendario',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mantiene viva cada pestaña dentro del PageView al deslizar.
class _KeepAlivePage extends StatefulWidget {
  final Widget child;
  const _KeepAlivePage({required this.child});

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class _AlarmSoundOption {
  final String id;
  final String nombre;
  final String descripcion;
  final String ruta;
  final bool esPersonalizado;

  const _AlarmSoundOption({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.ruta,
    this.esPersonalizado = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'descripcion': descripcion,
        'ruta': ruta,
        'esPersonalizado': esPersonalizado,
      };

  factory _AlarmSoundOption.fromJson(Map<String, dynamic> json) {
    return _AlarmSoundOption(
      id: (json['id'] ?? '').toString(),
      nombre: (json['nombre'] ?? 'Tono').toString(),
      descripcion: (json['descripcion'] ?? 'Audio personalizado').toString(),
      ruta: (json['ruta'] ?? '').toString(),
      esPersonalizado: json['esPersonalizado'] == true,
    );
  }
}

class _AlarmItem {
  String id;
  int hora12;
  int minuto;
  bool esPm;
  String etiqueta;
  List<String> dias;
  bool activa;
  bool concentracion;
  String tonoId;
  String tonoNombre;
  DateTime? ultimaActivacion;

  _AlarmItem({
    required this.id,
    required this.hora12,
    required this.minuto,
    required this.esPm,
    required this.etiqueta,
    required this.dias,
    this.activa = true,
    this.concentracion = false,
    this.tonoId = 'tono_1',
    this.tonoNombre = 'Tono 1',
    this.ultimaActivacion,
  });

  int get nativeAlarmId => id.hashCode.abs() % 2147483647;

  int get hora24 {
    if (esPm) {
      return hora12 == 12 ? 12 : hora12 + 12;
    }
    return hora12 == 12 ? 0 : hora12;
  }

  String get horaFormateada {
    final String hh = hora12.toString().padLeft(2, '0');
    final String mm = minuto.toString().padLeft(2, '0');
    return '$hh:$mm ${esPm ? 'p. m.' : 'a. m.'}';
  }

  String get resumenDias {
    if (dias.isEmpty) return 'Solo hoy';
    if (dias.length == 7) return 'Todos los días';
    if (dias.length == 2 && dias.contains('Sab') && dias.contains('Dom')) {
      return 'Fin de semana';
    }
    return dias.join(', ');
  }

  DateTime? proximaEjecucion(DateTime from) {
    if (!activa) return null;

    if (dias.isEmpty) {
      DateTime candidate = DateTime(
        from.year,
        from.month,
        from.day,
        hora24,
        minuto,
      );
      if (!candidate.isAfter(from)) {
        candidate = candidate.add(const Duration(days: 1));
      }
      return candidate;
    }

    const Map<String, int> weekdayFromLabel = {
      'Lun': DateTime.monday,
      'Mar': DateTime.tuesday,
      'Mie': DateTime.wednesday,
      'Jue': DateTime.thursday,
      'Vie': DateTime.friday,
      'Sab': DateTime.saturday,
      'Dom': DateTime.sunday,
    };

    DateTime? mejorFecha;
    for (final diaLabel in dias) {
      final int? targetWeekday = weekdayFromLabel[diaLabel];
      if (targetWeekday == null) continue;

      int daysAhead = (targetWeekday - from.weekday) % 7;
      DateTime candidate = DateTime(
        from.year,
        from.month,
        from.day + daysAhead,
        hora24,
        minuto,
      );
      if (!candidate.isAfter(from)) {
        candidate = candidate.add(const Duration(days: 7));
      }
      if (mejorFecha == null || candidate.isBefore(mejorFecha)) {
        mejorFecha = candidate;
      }
    }
    return mejorFecha;
  }

  bool coincideConAhora(DateTime now) {
    if (!activa) return false;
    if (now.hour != hora24 || now.minute != minuto) return false;

    if (dias.isNotEmpty) {
      const Map<int, String> weekdayMap = {
        DateTime.monday: 'Lun',
        DateTime.tuesday: 'Mar',
        DateTime.wednesday: 'Mie',
        DateTime.thursday: 'Jue',
        DateTime.friday: 'Vie',
        DateTime.saturday: 'Sab',
        DateTime.sunday: 'Dom',
      };
      final String hoyDia = weekdayMap[now.weekday] ?? '';
      if (!dias.contains(hoyDia)) return false;
    }

    if (ultimaActivacion != null &&
        ultimaActivacion!.year == now.year &&
        ultimaActivacion!.month == now.month &&
        ultimaActivacion!.day == now.day &&
        ultimaActivacion!.hour == now.hour &&
        ultimaActivacion!.minute == now.minute) {
      return false;
    }

    return true;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'hora12': hora12,
        'minuto': minuto,
        'esPm': esPm,
        'etiqueta': etiqueta,
        'dias': dias,
        'activa': activa,
        'concentracion': concentracion,
        'tonoId': tonoId,
        'tonoNombre': tonoNombre,
      };

  factory _AlarmItem.fromJson(Map<String, dynamic> json) {
    return _AlarmItem(
      id: (json['id'] ?? '').toString(),
      hora12: (json['hora12'] as num?)?.toInt() ?? 7,
      minuto: (json['minuto'] as num?)?.toInt() ?? 0,
      esPm: json['esPm'] == true,
      etiqueta: (json['etiqueta'] ?? 'Alarma').toString(),
      dias: (json['dias'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      activa: json['activa'] != false,
      concentracion: json['concentracion'] == true,
      tonoId: (json['tonoId'] ?? 'tono_1').toString(),
      tonoNombre: (json['tonoNombre'] ?? 'Tono 1').toString(),
    );
  }
}

class _AlarmHomeTab extends StatefulWidget {
  final Map<String, dynamic> userData;

  const _AlarmHomeTab({required this.userData});

  @override
  State<_AlarmHomeTab> createState() => _AlarmHomeTabState();
}

class _AlarmHomeTabState extends State<_AlarmHomeTab> with WidgetsBindingObserver {
  static const Color bgCream = Color(0xFFFAF3EA);
  static const Color cardWhite = Color(0xFFFFFCF8);
  static const Color cardSoft = Color(0xFFF7ECE1);
  static const Color accentOrange = Color(0xFFF27D31);
  static const Color textDark = Color(0xFF4A2511);
  static const Color textMuted = Color(0xFF8C7A6B);

  static const String _prefsAlarmsKey = 'with_time_alarms_v1';
  static const String _prefsCustomSoundsKey = 'with_time_custom_sounds_v1';
  static const String _prefsTriggeredAlarmKey = 'with_time_triggered_alarm_id';

  static const List<_AlarmSoundOption> _tonosPredeterminados = [
    _AlarmSoundOption(
      id: 'tono_1',
      nombre: 'Tono 1',
      descripcion: 'Tono predeterminado 1 (completo)',
      ruta: 'sounds/tono_1.mp3',
      esPersonalizado: false,
    ),
    _AlarmSoundOption(
      id: 'tono_2',
      nombre: 'Tono 2',
      descripcion: 'Tono predeterminado 2 (completo)',
      ruta: 'sounds/tono_2.mp3',
      esPersonalizado: false,
    ),
  ];

  final List<_AlarmSoundOption> _tonosPersonalizados = [];
  final List<_AlarmItem> _alarmas = [];

  final AudioPlayer _alarmPlayer = AudioPlayer();
  final AudioPlayer _previewPlayer = AudioPlayer();
  int _previewToken = 0;
  int _alarmToken = 0;
  ReceivePort? _uiPort;
  StreamSubscription<void>? _previewCompleteSub;

  bool _isEditingOrCreating = false;
  String? _editingAlarmId;

  Timer? _clockTimer;
  _AlarmItem? _alarmaSonando;
  bool _isPlayingPreview = false;
  String? _previewingSoundId;

  double _hourDragDelta = 0;
  double _minuteDragDelta = 0;
  double _ampmDragDelta = 0;

  int _selectedHour12 = 7;
  int _selectedMinute = 0;
  bool _isPm = false;
  final TextEditingController _nombreController = TextEditingController();
  final List<String> _todosLosDias = ['Lun', 'Mar', 'Mie', 'Jue', 'Vie', 'Sab', 'Dom'];
  final Set<String> _diasSeleccionados = {};
  bool _concentracion = false;
  String _selectedToneId = 'tono_1';

  List<_AlarmSoundOption> get _todosLosTonos => [
        ..._tonosPredeterminados,
        ..._tonosPersonalizados,
      ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _configurarReproductores();
    _registrarPuertoUI();
    _cargarDatosGuardados();
    _iniciarRelojAlarmas();
  }

  void _configurarReproductores() {
    _previewCompleteSub?.cancel();
    _previewCompleteSub = _previewPlayer.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _isPlayingPreview = false;
          _previewingSoundId = null;
        });
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTimer?.cancel();
    _previewCompleteSub?.cancel();
    _desregistrarPuertoUI();
    _alarmPlayer.dispose();
    _previewPlayer.dispose();
    _nombreController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _registrarPuertoUI();
      _revisarAlarmaDisparadaEnFondo();
      _revisarAlarmasActivas();
    } else if (state == AppLifecycleState.paused) {
      _desregistrarPuertoUI();
    }
  }

  Future<void> _programarAlarmaNativa(_AlarmItem alarma) async {
    await AndroidAlarmManager.cancel(alarma.nativeAlarmId);
    if (!alarma.activa) return;

    final DateTime? nextRun = alarma.proximaEjecucion(DateTime.now());
    if (nextRun == null) return;

    await AndroidAlarmManager.oneShotAt(
      nextRun,
      alarma.nativeAlarmId,
      withTimeAlarmCallback,
      exact: true,
      wakeup: true,
      alarmClock: true,
      allowWhileIdle: true,
      rescheduleOnReboot: true,
    );
  }

  Future<void> _cancelarAlarmaNativa(_AlarmItem alarma) async {
    await AndroidAlarmManager.cancel(alarma.nativeAlarmId);
  }

  Future<void> _revisarAlarmaDisparadaEnFondo() async {
    if (!mounted || _alarmaSonando != null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final String? triggeredId = prefs.getString(_prefsTriggeredAlarmKey);
    if (triggeredId == null || triggeredId.isEmpty) return;

    await prefs.remove(_prefsTriggeredAlarmKey);

    _AlarmItem? encontrada;
    for (final a in _alarmas) {
      if (a.id == triggeredId) {
        encontrada = a;
        break;
      }
    }

    if (encontrada != null && mounted) {
      await _dispararDesdeNativa(encontrada);
    }
  }

  void _registrarPuertoUI() {
    _desregistrarPuertoUI();
    final ReceivePort port = ReceivePort();
    _uiPort = port;
    IsolateNameServer.registerPortWithName(port.sendPort, kUiPortName);
    port.listen((dynamic msg) {
      if (!mounted || _alarmaSonando != null) return;
      final String id = msg.toString();
      for (final a in _alarmas) {
        if (a.id == id) {
          _dispararDesdeNativa(a);
          break;
        }
      }
    });
  }

  void _desregistrarPuertoUI() {
    IsolateNameServer.removePortNameMapping(kUiPortName);
    _uiPort?.close();
    _uiPort = null;
  }

  void _detenerAudioSegundoPlano() {
    IsolateNameServer.lookupPortByName(kBgPortName)?.send('stop');
  }

  Future<void> _dispararDesdeNativa(_AlarmItem a) async {
    if (!mounted) return;
    setState(() => _alarmaSonando = a);
    a.ultimaActivacion = DateTime.now();
    _detenerAudioSegundoPlano();
    try {
      await localNotificationsPlugin.cancel(a.nativeAlarmId);
    } catch (_) {}
    if (a.dias.isEmpty) {
      a.activa = false;
      await _guardarAlarmasEnPrefs();
    } else {
      await _programarAlarmaNativa(a);
    }
    await _empezarBucleAlarma(a);
  }

  Future<void> _cargarDatosGuardados() async {
    final prefs = await SharedPreferences.getInstance();

    final String? customSoundsRaw = prefs.getString(_prefsCustomSoundsKey);
    if (customSoundsRaw != null && customSoundsRaw.isNotEmpty) {
      final List<dynamic> decoded = jsonDecode(customSoundsRaw) as List<dynamic>;
      final List<_AlarmSoundOption> cargados = [];
      for (final item in decoded) {
        final opt =
            _AlarmSoundOption.fromJson(Map<String, dynamic>.from(item as Map));
        if (opt.esPersonalizado && await File(opt.ruta).exists()) {
          cargados.add(opt);
        }
      }
      if (mounted) {
        setState(() {
          _tonosPersonalizados
            ..clear()
            ..addAll(cargados);
        });
      }
    }

    final String? alarmsRaw = prefs.getString(_prefsAlarmsKey);
    if (alarmsRaw != null && alarmsRaw.isNotEmpty) {
      final List<dynamic> decoded = jsonDecode(alarmsRaw) as List<dynamic>;
      final List<_AlarmItem> cargadas = decoded
          .map((e) => _AlarmItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      if (mounted) {
        setState(() {
          _alarmas
            ..clear()
            ..addAll(cargadas);
        });
      }
      for (final alarma in cargadas) {
        if (alarma.activa) {
          await _programarAlarmaNativa(alarma);
        }
      }
    }

    await _revisarAlarmaDisparadaEnFondo();
  }

  Future<void> _guardarAlarmasEnPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(_alarmas.map((a) => a.toJson()).toList());
    await prefs.setString(_prefsAlarmsKey, encoded);
  }

  Future<void> _guardarTonosPersonalizadosEnPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded =
        jsonEncode(_tonosPersonalizados.map((t) => t.toJson()).toList());
    await prefs.setString(_prefsCustomSoundsKey, encoded);
  }

  _AlarmSoundOption _tonoPorId(String id) {
    return _todosLosTonos.firstWhere(
      (t) => t.id == id,
      orElse: () => _tonosPredeterminados.first,
    );
  }

  Source _sourceParaTono(_AlarmSoundOption tono) {
    if (tono.esPersonalizado) {
      return DeviceFileSource(tono.ruta);
    }
    return AssetSource(tono.ruta);
  }

  void _iniciarRelojAlarmas() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _revisarAlarmasActivas();
    });
  }

  void _revisarAlarmasActivas() {
    if (!mounted || _alarmaSonando != null) return;
    final DateTime now = DateTime.now();

    for (final alarma in _alarmas) {
      if (alarma.coincideConAhora(now)) {
        setState(() {
          alarma.ultimaActivacion = now;
          if (alarma.dias.isEmpty) {
            alarma.activa = false;
          }
          _alarmaSonando = alarma;
        });
        _guardarAlarmasEnPrefs();
        if (alarma.activa && alarma.dias.isNotEmpty) {
          _programarAlarmaNativa(alarma);
        }
        _empezarBucleAlarma(alarma);
        break;
      }
    }
  }

  Future<void> _reiniciarAlarmPlayer() async {
    _alarmToken++;
    try {
      await _alarmPlayer.stop();
    } catch (_) {}
  }

  Future<void> _empezarBucleAlarma(_AlarmItem alarma) async {
    await _detenerPreview();
    await _reiniciarAlarmPlayer();
    final int token = _alarmToken;
    final _AlarmSoundOption tono = _tonoPorId(alarma.tonoId);

    try {
      await _alarmPlayer.setReleaseMode(ReleaseMode.loop);
      await _alarmPlayer.setVolume(alarma.concentracion ? 0.55 : 1.0);
      await _alarmPlayer.setSource(_sourceParaTono(tono));
      if (token != _alarmToken) return;
      await _alarmPlayer.resume();
      if (token != _alarmToken) await _alarmPlayer.stop();
    } catch (e) {
      debugPrint('Error reproduciendo tono de alarma (${tono.nombre}): $e');
    }
  }

  Future<void> _detenerAlarmaSonando() async {
    final _AlarmItem? sonando = _alarmaSonando;
    _detenerAudioSegundoPlano();
    if (sonando != null) {
      try {
        await localNotificationsPlugin.cancel(sonando.nativeAlarmId);
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _alarmaSonando = null;
      });
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsTriggeredAlarmKey);
    } catch (_) {}

    await _detenerPreview();
    await _reiniciarAlarmPlayer();
  }

  Future<void> _posponerAlarmaSonando() async {
    final _AlarmItem? actual = _alarmaSonando;
    await _detenerAlarmaSonando();
    if (actual == null || !mounted) return;

    final DateTime nuevaHora = DateTime.now().add(const Duration(minutes: 5));
    final bool pm = nuevaHora.hour >= 12;
    int h12 = nuevaHora.hour % 12;
    if (h12 == 0) h12 = 12;

    setState(() {
      actual.hora12 = h12;
      actual.minuto = nuevaHora.minute;
      actual.esPm = pm;
      actual.activa = true;
      actual.ultimaActivacion = null;
    });
    await _guardarAlarmasEnPrefs();
    await _programarAlarmaNativa(actual);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Alarma pospuesta a ${actual.horaFormateada}'),
          backgroundColor: textDark,
        ),
      );
    }
  }

  Future<void> _detenerPreview() async {
    _previewToken++;
    try {
      await _previewPlayer.stop();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _isPlayingPreview = false;
        _previewingSoundId = null;
      });
    }
  }

  Future<void> _probarTonoCompleto(
    String tonoId, {
    VoidCallback? onSheetStateChanged,
  }) async {
    if (_isPlayingPreview && _previewingSoundId == tonoId) {
      await _detenerPreview();
      onSheetStateChanged?.call();
      return;
    }

    await _detenerPreview();
    final int token = _previewToken;
    final _AlarmSoundOption tono = _tonoPorId(tonoId);

    try {
      await _previewPlayer.setReleaseMode(ReleaseMode.stop);
      await _previewPlayer.setVolume(_concentracion ? 0.55 : 1.0);
      await _previewPlayer.setSource(_sourceParaTono(tono));
      if (token != _previewToken) return;
      await _previewPlayer.resume();
      if (token != _previewToken) {
        await _previewPlayer.stop();
        return;
      }
      if (mounted) {
        setState(() {
          _isPlayingPreview = true;
          _previewingSoundId = tono.id;
        });
      }
      onSheetStateChanged?.call();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo reproducir "${tono.nombre}". Verifica el archivo.'),
            backgroundColor: textDark,
          ),
        );
      }
    }
  }

  Future<_AlarmSoundOption?> _agregarTonoDesdeDispositivo() async {
    try {
      const XTypeGroup audioTypeGroup = XTypeGroup(
        label: 'Audio',
        extensions: <String>['mp3', 'wav', 'ogg', 'm4a', 'aac', 'flac'],
      );

      final XFile? picked = await openFile(
        acceptedTypeGroups: <XTypeGroup>[audioTypeGroup],
      );

      if (picked == null) return null;

      final String sourcePath = picked.path;
      if (sourcePath.isEmpty) return null;

      final Directory appDir = await getApplicationDocumentsDirectory();
      final Directory soundsDir = Directory('${appDir.path}/alarm_sounds');
      if (!await soundsDir.exists()) {
        await soundsDir.create(recursive: true);
      }

      final String rawName = picked.name.isNotEmpty
          ? picked.name
          : sourcePath.split(Platform.pathSeparator).last;
      final String dotPart =
          rawName.contains('.') ? rawName.split('.').last.toLowerCase() : 'mp3';
      final String extension = dotPart.isEmpty ? 'mp3' : dotPart;
      final String id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
      final String destPath = '${soundsDir.path}/$id.$extension';

      await File(sourcePath).copy(destPath);

      final String nombreLimpio = rawName.replaceAll(RegExp(r'\.[^.]+$'), '');
      final _AlarmSoundOption nuevoTono = _AlarmSoundOption(
        id: id,
        nombre: nombreLimpio.isEmpty ? 'Mi tono' : nombreLimpio,
        descripcion: 'Sonido propio (${extension.toUpperCase()})',
        ruta: destPath,
        esPersonalizado: true,
      );

      setState(() {
        _tonosPersonalizados.add(nuevoTono);
      });
      await _guardarTonosPersonalizadosEnPrefs();

      return nuevoTono;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo importar el archivo de audio.'),
            backgroundColor: textDark,
          ),
        );
      }
      return null;
    }
  }

  Future<void> _eliminarTonoPersonalizado(_AlarmSoundOption tono) async {
    if (!tono.esPersonalizado) return;
    if (_previewingSoundId == tono.id) {
      await _detenerPreview();
    }
    try {
      final File f = File(tono.ruta);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {}

    setState(() {
      _tonosPersonalizados.removeWhere((t) => t.id == tono.id);
      if (_selectedToneId == tono.id) {
        _selectedToneId = _tonosPredeterminados.first.id;
      }
      for (final alarma in _alarmas) {
        if (alarma.tonoId == tono.id) {
          alarma.tonoId = _tonosPredeterminados.first.id;
          alarma.tonoNombre = _tonosPredeterminados.first.nombre;
        }
      }
    });

    await _guardarTonosPersonalizadosEnPrefs();
    await _guardarAlarmasEnPrefs();
  }

  String get _inicialesUsuario {
    final String nombre = (widget.userData['nombre'] ?? 'WT').toString().trim();
    if (nombre.isEmpty) return 'WT';
    final partes = nombre.split(RegExp(r'\s+'));
    if (partes.length == 1) {
      return partes.first
          .substring(0, partes.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${partes[0][0]}${partes[1][0]}'.toUpperCase();
  }

  void _abrirNuevaAlarma() {
    _detenerPreview();
    setState(() {
      _editingAlarmId = null;
      _selectedHour12 = 7;
      _selectedMinute = 0;
      _isPm = false;
      _nombreController.clear();
      _diasSeleccionados.clear();
      _concentracion = false;
      _selectedToneId = _tonosPredeterminados.first.id;
      _isEditingOrCreating = true;
    });
  }

  void _abrirEditarAlarma(_AlarmItem alarma) {
    _detenerPreview();
    final _AlarmSoundOption tonoValido = _tonoPorId(alarma.tonoId);
    setState(() {
      _editingAlarmId = alarma.id;
      _selectedHour12 = alarma.hora12;
      _selectedMinute = alarma.minuto;
      _isPm = alarma.esPm;
      _nombreController.text = alarma.etiqueta;
      _diasSeleccionados
        ..clear()
        ..addAll(alarma.dias);
      _concentracion = alarma.concentracion;
      _selectedToneId = tonoValido.id;
      _isEditingOrCreating = true;
    });
  }

  Future<void> _guardarAlarma() async {
    await _detenerPreview();
    final String etiqueta = _nombreController.text.trim().isEmpty
        ? 'Alarma'
        : _nombreController.text.trim();
    final List<String> diasOrdenados =
        _todosLosDias.where((d) => _diasSeleccionados.contains(d)).toList();
    final _AlarmSoundOption tonoSeguro = _tonoPorId(_selectedToneId);

    final String? editingId = _editingAlarmId;
    final bool activaActual = editingId != null
        ? (_alarmas.firstWhere(
            (a) => a.id == editingId,
            orElse: () => _AlarmItem(
              id: editingId,
              hora12: _selectedHour12,
              minuto: _selectedMinute,
              esPm: _isPm,
              etiqueta: etiqueta,
              dias: diasOrdenados,
              activa: true,
            ),
          )).activa
        : true;

    final _AlarmItem alarmaGuardada = _AlarmItem(
      id: editingId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      hora12: _selectedHour12,
      minuto: _selectedMinute,
      esPm: _isPm,
      etiqueta: etiqueta,
      dias: diasOrdenados,
      activa: activaActual,
      concentracion: _concentracion,
      tonoId: tonoSeguro.id,
      tonoNombre: tonoSeguro.nombre,
    );

    setState(() {
      if (editingId != null) {
        final index = _alarmas.indexWhere((a) => a.id == editingId);
        if (index != -1) {
          _alarmas[index] = alarmaGuardada;
        } else {
          _alarmas.insert(0, alarmaGuardada);
        }
      } else {
        _alarmas.insert(0, alarmaGuardada);
      }
      _editingAlarmId = null;
      _nombreController.clear();
      _isEditingOrCreating = false;
    });

    await _guardarAlarmasEnPrefs();
    await _programarAlarmaNativa(alarmaGuardada);
  }

  Future<void> _eliminarAlarma(String id) async {
    if (_alarmaSonando?.id == id) {
      await _detenerAlarmaSonando();
    }
    _AlarmItem? objetivo;
    for (final item in _alarmas) {
      if (item.id == id) {
        objetivo = item;
        break;
      }
    }
    if (objetivo != null) {
      await _cancelarAlarmaNativa(objetivo);
    }
    setState(() {
      _alarmas.removeWhere((item) => item.id == id);
    });
    await _guardarAlarmasEnPrefs();
  }

  Future<void> _escribirHoraManual() async {
    final TextEditingController horaInput =
        TextEditingController(text: _selectedHour12.toString());
    final TextEditingController minInput =
        TextEditingController(text: _selectedMinute.toString().padLeft(2, '0'));
    bool tempPm = _isPm;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: cardWhite,
              title: const Text(
                'Escribir hora',
                style: TextStyle(color: textDark, fontWeight: FontWeight.w700),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: horaInput,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Hora (1-12)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: minInput,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Min (0-59)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ChoiceChip(
                        label: const Text('a. m.'),
                        selected: !tempPm,
                        selectedColor: accentOrange,
                        onSelected: (_) => setDialogState(() => tempPm = false),
                      ),
                      const SizedBox(width: 10),
                      ChoiceChip(
                        label: const Text('p. m.'),
                        selected: tempPm,
                        selectedColor: accentOrange,
                        onSelected: (_) => setDialogState(() => tempPm = true),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar', style: TextStyle(color: textMuted)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentOrange,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final int? h = int.tryParse(horaInput.text.trim());
                    final int? m = int.tryParse(minInput.text.trim());
                    setState(() {
                      if (h != null && h >= 1 && h <= 12) {
                        _selectedHour12 = h;
                      }
                      if (m != null && m >= 0 && m <= 59) {
                        _selectedMinute = m;
                      }
                      _isPm = tempPm;
                    });
                    Navigator.pop(context);
                  },
                  child: const Text('Aplicar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _seleccionarTono() async {
    String tempToneId = _tonoPorId(_selectedToneId).id;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final List<_AlarmSoundOption> listaTonos = _todosLosTonos;

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  14,
                  16,
                  16 + MediaQuery.of(context).viewInsets.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Selecciona o agrega un tono',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: textDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                          ),
                          onPressed: () async {
                            final _AlarmSoundOption? nuevo =
                                await _agregarTonoDesdeDispositivo();
                            if (nuevo != null) {
                              setSheetState(() {
                                tempToneId = nuevo.id;
                              });
                            }
                          },
                          icon: const Icon(
                            Icons.add_circle_outline,
                            size: 18,
                            color: accentOrange,
                          ),
                          label: const Text(
                            'Agregar mío',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: accentOrange,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.48,
                      ),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: listaTonos.length,
                        itemBuilder: (context, index) {
                          final tono = listaTonos[index];
                          final bool isCurrent = tempToneId == tono.id;
                          final bool isPlayingThis =
                              _isPlayingPreview && _previewingSoundId == tono.id;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: isCurrent ? cardSoft : cardWhite,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isCurrent
                                    ? accentOrange
                                    : textDark.withValues(alpha: 0.1),
                              ),
                            ),
                            child: ListTile(
                              leading: Icon(
                                tono.esPersonalizado
                                    ? Icons.audio_file
                                    : Icons.music_note,
                                color: isCurrent ? accentOrange : textDark,
                              ),
                              title: Text(
                                tono.nombre,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: textDark,
                                  fontWeight: isCurrent
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                tono.descripcion,
                                style: const TextStyle(
                                    fontSize: 12, color: textMuted),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: isPlayingThis
                                        ? 'Detener vista previa'
                                        : 'Escuchar tono completo',
                                    icon: Icon(
                                      isPlayingThis
                                          ? Icons.stop_circle
                                          : Icons.play_circle_fill,
                                      color: accentOrange,
                                    ),
                                    onPressed: () async {
                                      setSheetState(() => tempToneId = tono.id);
                                      await _probarTonoCompleto(
                                        tono.id,
                                        onSheetStateChanged: () {
                                          if (sheetContext.mounted) {
                                            setSheetState(() {});
                                          }
                                        },
                                      );
                                    },
                                  ),
                                  if (tono.esPersonalizado)
                                    IconButton(
                                      tooltip: 'Quitar tono personalizado',
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 20,
                                        color: textMuted,
                                      ),
                                      onPressed: () async {
                                        await _eliminarTonoPersonalizado(tono);
                                        if (sheetContext.mounted) {
                                          setSheetState(() {
                                            if (tempToneId == tono.id) {
                                              tempToneId =
                                                  _tonosPredeterminados.first.id;
                                            }
                                          });
                                        }
                                      },
                                    ),
                                  if (isCurrent)
                                    const Icon(
                                      Icons.check_circle,
                                      color: accentOrange,
                                    ),
                                ],
                              ),
                              onTap: () {
                                setSheetState(() => tempToneId = tono.id);
                              },
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentOrange,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        onPressed: () async {
                          await _detenerPreview();
                          setState(() => _selectedToneId = tempToneId);
                          if (sheetContext.mounted) {
                            Navigator.pop(sheetContext);
                          }
                        },
                        child: const Text(
                          'Usar este tono',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    await _detenerPreview();
  }

  Widget _buildAlarmaSonandoBanner(_AlarmItem alarma) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: textDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Alarma sonando: ${alarma.horaFormateada}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              Text(
                alarma.tonoNombre,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            alarma.etiqueta,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cardSoft,
                    foregroundColor: textDark,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  onPressed: _posponerAlarmaSonando,
                  child: const Text(
                    'Posponer 5m',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentOrange,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  onPressed: _detenerAlarmaSonando,
                  child: const Text(
                    'Detener',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: _isEditingOrCreating
          ? _buildCreateOrEditAlarmView()
          : _buildAlarmListView(),
    );
  }

  Widget _buildHeader({required bool showClose}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'WITH TIME',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                  color: textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                showClose
                    ? (_editingAlarmId != null ? 'Editar alarma' : 'Nueva alarma')
                    : 'Tu alarma',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: textDark,
                ),
              ),
            ],
          ),
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: cardSoft,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  _inicialesUsuario,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: textDark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () {
                  if (showClose) {
                    _detenerPreview();
                    setState(() {
                      _isEditingOrCreating = false;
                      _editingAlarmId = null;
                    });
                  }
                },
                icon: Icon(
                  showClose ? Icons.close : Icons.menu,
                  color: textDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAlarmListView() {
    final String tonoAProbarId = _selectedToneId;
    final bool isPreviewingSelected =
        _isPlayingPreview && _previewingSoundId == tonoAProbarId;

    return Column(
      children: [
        _buildHeader(showClose: false),
        if (_alarmaSonando != null) _buildAlarmaSonandoBanner(_alarmaSonando!),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Row(
            children: [
              SizedBox(
                height: 38,
                child: ElevatedButton.icon(
                  onPressed: _abrirNuevaAlarma,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentOrange,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text(
                    'Nueva alarma',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 38,
                child: OutlinedButton.icon(
                  onPressed: () => _probarTonoCompleto(tonoAProbarId),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textDark,
                    side: BorderSide(color: textDark.withValues(alpha: 0.18)),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  icon: Icon(
                    isPreviewingSelected ? Icons.stop : Icons.volume_up,
                    size: 17,
                    color: accentOrange,
                  ),
                  label: Text(
                    isPreviewingSelected ? 'Detener' : 'Probar tono',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: _alarmas.isEmpty
              ? const Center(
                  child: Text(
                    'Aún no tienes alarmas creadas.',
                    style: TextStyle(fontSize: 14, color: textMuted),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 88),
                  itemCount: _alarmas.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final alarma = _alarmas[index];
                    final Color timeColor = alarma.activa ? textDark : textMuted;

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardWhite,
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: textDark.withValues(alpha: 0.08)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: alarma.activa
                                          ? accentOrange
                                          : textMuted.withValues(alpha: 0.5),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    alarma.resumenDias,
                                    style: const TextStyle(
                                        fontSize: 12, color: textMuted),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => _abrirEditarAlarma(alarma),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    icon: const Icon(Icons.edit,
                                        size: 15, color: accentOrange),
                                    label: const Text(
                                      'Editar',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: accentOrange,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  TextButton.icon(
                                    onPressed: () => _eliminarAlarma(alarma.id),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    icon: const Icon(Icons.delete_outline,
                                        size: 15, color: textMuted),
                                    label: const Text(
                                      'Eliminar',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                alarma.horaFormateada,
                                style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w500,
                                  color: timeColor,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              Switch(
                                value: alarma.activa,
                                activeThumbColor: Colors.white,
                                activeTrackColor: accentOrange,
                                inactiveThumbColor: Colors.white,
                                inactiveTrackColor:
                                    textMuted.withValues(alpha: 0.25),
                                onChanged: (value) async {
                                  setState(() {
                                    alarma.activa = value;
                                    if (value) {
                                      alarma.ultimaActivacion = null;
                                    }
                                  });
                                  await _guardarAlarmasEnPrefs();
                                  if (value) {
                                    await _programarAlarmaNativa(alarma);
                                  } else {
                                    await _cancelarAlarmaNativa(alarma);
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${alarma.etiqueta} • ${alarma.tonoNombre}',
                            style: const TextStyle(
                                fontSize: 13, color: textMuted),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildCreateOrEditAlarmView() {
    final int prevHour = _selectedHour12 == 1 ? 12 : _selectedHour12 - 1;
    final int nextHour = _selectedHour12 == 12 ? 1 : _selectedHour12 + 1;
    final int prevMin = _selectedMinute == 0 ? 59 : _selectedMinute - 1;
    final int nextMin = _selectedMinute == 59 ? 0 : _selectedMinute + 1;
    final _AlarmSoundOption tonoActual = _tonoPorId(_selectedToneId);
    final bool isPreviewingCurrent =
        _isPlayingPreview && _previewingSoundId == tonoActual.id;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(showClose: true),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Desliza o escribe una hora',
                      style: TextStyle(fontSize: 12, color: textMuted),
                    ),
                    InkWell(
                      onTap: _escribirHoraManual,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: cardSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Escribir',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: textDark,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: _escribirHoraManual,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 14, horizontal: 16),
                    decoration: BoxDecoration(
                      color: cardSoft,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              prevHour.toString().padLeft(2, '0'),
                              style: TextStyle(
                                  fontSize: 17,
                                  color: textMuted.withValues(alpha: 0.7)),
                            ),
                            const SizedBox(width: 34),
                            Text(
                              prevMin.toString().padLeft(2, '0'),
                              style: TextStyle(
                                  fontSize: 17,
                                  color: textMuted.withValues(alpha: 0.7)),
                            ),
                            const SizedBox(width: 24),
                            Text(
                              _isPm ? 'a. m.' : 'p. m.',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: textMuted.withValues(alpha: 0.7)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            GestureDetector(
                              onVerticalDragUpdate: (details) {
                                _hourDragDelta += details.delta.dy;
                                if (_hourDragDelta.abs() >= 14) {
                                  final bool subir = _hourDragDelta < 0;
                                  setState(() {
                                    if (subir) {
                                      _selectedHour12 = _selectedHour12 == 12
                                          ? 1
                                          : _selectedHour12 + 1;
                                    } else {
                                      _selectedHour12 = _selectedHour12 == 1
                                          ? 12
                                          : _selectedHour12 - 1;
                                    }
                                  });
                                  _hourDragDelta = 0;
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 4),
                                child: Text(
                                  _selectedHour12.toString().padLeft(2, '0'),
                                  style: const TextStyle(
                                    fontSize: 38,
                                    fontWeight: FontWeight.w500,
                                    color: textDark,
                                  ),
                                ),
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                ':',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: accentOrange,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onVerticalDragUpdate: (details) {
                                _minuteDragDelta += details.delta.dy;
                                if (_minuteDragDelta.abs() >= 10) {
                                  final bool subir = _minuteDragDelta < 0;
                                  setState(() {
                                    if (subir) {
                                      _selectedMinute = _selectedMinute == 59
                                          ? 0
                                          : _selectedMinute + 1;
                                    } else {
                                      _selectedMinute = _selectedMinute == 0
                                          ? 59
                                          : _selectedMinute - 1;
                                    }
                                  });
                                  _minuteDragDelta = 0;
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 4),
                                child: Text(
                                  _selectedMinute.toString().padLeft(2, '0'),
                                  style: const TextStyle(
                                    fontSize: 38,
                                    fontWeight: FontWeight.w500,
                                    color: textDark,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            GestureDetector(
                              onTap: () => setState(() => _isPm = !_isPm),
                              onVerticalDragUpdate: (details) {
                                _ampmDragDelta += details.delta.dy;
                                if (_ampmDragDelta.abs() >= 18) {
                                  setState(() => _isPm = !_isPm);
                                  _ampmDragDelta = 0;
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 6),
                                child: Text(
                                  _isPm ? 'p. m.' : 'a. m.',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: textDark,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              nextHour.toString().padLeft(2, '0'),
                              style: TextStyle(
                                  fontSize: 17,
                                  color: textMuted.withValues(alpha: 0.7)),
                            ),
                            const SizedBox(width: 34),
                            Text(
                              nextMin.toString().padLeft(2, '0'),
                              style: TextStyle(
                                  fontSize: 17,
                                  color: textMuted.withValues(alpha: 0.7)),
                            ),
                            const SizedBox(width: 24),
                            Text(
                              _isPm ? 'a. m.' : 'p. m.',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: textMuted.withValues(alpha: 0.7)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Nombre de la alarma',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textDark),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nombreController,
                  style: const TextStyle(color: textDark),
                  decoration: InputDecoration(
                    hintText: 'Ej. Despertar',
                    hintStyle: const TextStyle(color: textMuted),
                    filled: true,
                    fillColor: cardWhite,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          BorderSide(color: textDark.withValues(alpha: 0.12)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: accentOrange),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Repetir',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: textDark),
                    ),
                    Text(
                      _diasSeleccionados.isEmpty
                          ? 'Solo hoy'
                          : _diasSeleccionados.join(', '),
                      style: const TextStyle(fontSize: 12, color: textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: _todosLosDias.map((dia) {
                    final bool selected = _diasSeleccionados.contains(dia);
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (selected) {
                            _diasSeleccionados.remove(dia);
                          } else {
                            _diasSeleccionados.add(dia);
                          }
                        });
                      },
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: selected ? textDark : cardWhite,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: textDark.withValues(alpha: 0.15)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          dia,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : textMuted,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                _buildOptionSwitch(
                  icon: Icons.nightlight_round,
                  title: 'Concentración',
                  value: _concentracion,
                  onChanged: (v) => setState(() => _concentracion = v),
                ),
                const SizedBox(height: 4),
                InkWell(
                  onTap: _seleccionarTono,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Tono',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: textDark,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                '(${tonoActual.nombre})',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12, color: textMuted),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: isPreviewingCurrent
                                  ? 'Detener vista previa'
                                  : 'Escuchar tono completo',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: Icon(
                                isPreviewingCurrent
                                    ? Icons.stop
                                    : Icons.play_arrow,
                                size: 20,
                                color: accentOrange,
                              ),
                              onPressed: () =>
                                  _probarTonoCompleto(tonoActual.id),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.chevron_right,
                                size: 22, color: textDark),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    height: 38,
                    child: ElevatedButton.icon(
                      onPressed: _guardarAlarma,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentOrange,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      icon: const Icon(Icons.check, size: 17),
                      label: const Text(
                        'Guardar alarma',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionSwitch({
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: textDark),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(fontSize: 14, color: textDark),
              ),
            ],
          ),
          Switch(
            value: value,
            activeThumbColor: Colors.white,
            activeTrackColor: accentOrange,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: textMuted.withValues(alpha: 0.25),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
