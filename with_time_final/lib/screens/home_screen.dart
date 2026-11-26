import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    const Color bgCream = Color(0xFFFAF3EA);
    const Color accentOrange = Color(0xFFF27D31);
    const Color textDark = Color(0xFF4A2511);
    const Color textMuted = Color(0xFF8C7A6B);

    final List<Widget> screens = [
      _AlarmHomeTab(userData: widget.userData),
      CalendarScreen(userData: widget.userData),
      const UbicacionScreen(),
    ];

    return Scaffold(
      backgroundColor: bgCream,
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: bgCream,
          border: Border(
            top: BorderSide(color: textDark.withValues(alpha: 0.08)),
          ),
        ),
        child: BottomNavigationBar(
          backgroundColor: bgCream,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          currentIndex: _currentIndex,
          selectedItemColor: accentOrange,
          unselectedItemColor: textMuted,
          selectedLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          unselectedLabelStyle: const TextStyle(fontSize: 12),
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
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
            BottomNavigationBarItem(
              icon: Icon(Icons.location_on_outlined),
              label: 'Mapa',
            ),
          ],
        ),
      ),
    );
  }
}

class _AlarmTheme {
  final String id;
  final String nombre;
  final String descripcion;
  final IconData icono;
  final int pulsos;
  final Duration pausaEntrePulsos;

  const _AlarmTheme({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.icono,
    required this.pulsos,
    required this.pausaEntrePulsos,
  });
}

class _AlarmItem {
  String id;
  int hora12;
  int minuto;
  bool esPm;
  String etiqueta;
  List<String> dias;
  bool activa;
  bool vibrar;
  bool unaSolaVez;
  bool concentracion;
  String tono;
  DateTime? ultimaActivacion;

  _AlarmItem({
    required this.id,
    required this.hora12,
    required this.minuto,
    required this.esPm,
    required this.etiqueta,
    required this.dias,
    this.activa = true,
    this.vibrar = true,
    this.unaSolaVez = false,
    this.concentracion = false,
    this.tono = 'Amanecer suave',
  });

  int get hora24 {
    if (esPm) {
      return hora12 == 12 ? 12 : hora12 + 12;
    } else {
      return hora12 == 12 ? 0 : hora12;
    }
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
}

class _AlarmHomeTab extends StatefulWidget {
  final Map<String, dynamic> userData;

  const _AlarmHomeTab({required this.userData});

  @override
  State<_AlarmHomeTab> createState() => _AlarmHomeTabState();
}

class _AlarmHomeTabState extends State<_AlarmHomeTab> with WidgetsBindingObserver {
  static const Color cardWhite = Color(0xFFFFFCF8);
  static const Color cardSoft = Color(0xFFF7ECE1);
  static const Color accentOrange = Color(0xFFF27D31);
  static const Color textDark = Color(0xFF4A2511);
  static const Color textMuted = Color(0xFF8C7A6B);

  static const List<_AlarmTheme> _cuatroTemasAlarma = [
    _AlarmTheme(
      id: 'amanecer',
      nombre: 'Amanecer suave',
      descripcion: 'Tono gradual de inicio de día',
      icono: Icons.wb_twilight,
      pulsos: 2,
      pausaEntrePulsos: Duration(milliseconds: 550),
    ),
    _AlarmTheme(
      id: 'campana',
      nombre: 'Campana clásica',
      descripcion: 'Timbre claro y rítmico',
      icono: Icons.notifications_active,
      pulsos: 3,
      pausaEntrePulsos: Duration(milliseconds: 420),
    ),
    _AlarmTheme(
      id: 'pulso',
      nombre: 'Pulso digital',
      descripcion: 'Señal firme de alerta',
      icono: Icons.graphic_eq,
      pulsos: 4,
      pausaEntrePulsos: Duration(milliseconds: 260),
    ),
    _AlarmTheme(
      id: 'brisa',
      nombre: 'Brisa matinal',
      descripcion: 'Alerta ligera y constante',
      icono: Icons.spa,
      pulsos: 2,
      pausaEntrePulsos: Duration(milliseconds: 650),
    ),
  ];

  bool _isEditingOrCreating = false;
  String? _editingAlarmId;

  final List<_AlarmItem> _alarmas = [];

  Timer? _clockTimer;
  Timer? _ringLoopTimer;
  _AlarmItem? _alarmaSonando;
  bool _isPlayingPreview = false;

  double _hourDragDelta = 0;
  double _minuteDragDelta = 0;
  double _ampmDragDelta = 0;

  int _selectedHour12 = 7;
  int _selectedMinute = 0;
  bool _isPm = false;
  final TextEditingController _nombreController = TextEditingController();
  final List<String> _todosLosDias = ['Lun', 'Mar', 'Mie', 'Jue', 'Vie', 'Sab', 'Dom'];
  final Set<String> _diasSeleccionados = {};
  bool _vibrar = true;
  bool _unaSolaVez = false;
  bool _concentracion = false;
  String _selectedTone = 'Amanecer suave';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _iniciarRelojAlarmas();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTimer?.cancel();
    _ringLoopTimer?.cancel();
    _nombreController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _revisarAlarmasActivas();
    }
  }

  _AlarmTheme _temaPorNombre(String nombre) {
    return _cuatroTemasAlarma.firstWhere(
          (t) => t.nombre == nombre,
      orElse: () => _cuatroTemasAlarma.first,
    );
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
          if (alarma.unaSolaVez) {
            alarma.activa = false;
          }
          _alarmaSonando = alarma;
        });
        _empezarBucleAlarma(alarma);
        break;
      }
    }
  }

  Future<void> _ejecutarSecuenciaTema(
      _AlarmTheme tema, {
        required bool vibrar,
        required bool concentracion,
      }) async {
    final int totalPulsos = concentracion ? 1 : tema.pulsos;
    for (int i = 0; i < totalPulsos; i++) {
      if (!mounted) return;
      SystemSound.play(SystemSoundType.alert);
      if (vibrar) {
        HapticFeedback.heavyImpact();
      }
      if (i < totalPulsos - 1) {
        await Future<void>.delayed(tema.pausaEntrePulsos);
      }
    }
  }

  void _empezarBucleAlarma(_AlarmItem alarma) {
    _ringLoopTimer?.cancel();
    final _AlarmTheme tema = _temaPorNombre(alarma.tono);

    _ejecutarSecuenciaTema(
      tema,
      vibrar: alarma.vibrar,
      concentracion: alarma.concentracion,
    );

    _ringLoopTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || _alarmaSonando == null) {
        _ringLoopTimer?.cancel();
        return;
      }
      _ejecutarSecuenciaTema(
        tema,
        vibrar: alarma.vibrar,
        concentracion: alarma.concentracion,
      );
    });
  }

  void _detenerAlarmaSonando() {
    _ringLoopTimer?.cancel();
    if (mounted) {
      setState(() {
        _alarmaSonando = null;
      });
    }
  }

  void _posponerAlarmaSonando() {
    final _AlarmItem? actual = _alarmaSonando;
    _ringLoopTimer?.cancel();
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
      _alarmaSonando = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Alarma pospuesta a ${actual.horaFormateada}'),
        backgroundColor: textDark,
      ),
    );
  }

  Future<void> _probarTemaSeleccionado(String nombreTema) async {
    if (_isPlayingPreview) return;
    setState(() => _isPlayingPreview = true);
    final _AlarmTheme tema = _temaPorNombre(nombreTema);
    await _ejecutarSecuenciaTema(
      tema,
      vibrar: _vibrar,
      concentracion: _concentracion,
    );
    if (mounted) {
      setState(() => _isPlayingPreview = false);
    }
  }

  String get _inicialesUsuario {
    final String nombre = (widget.userData['nombre'] ?? 'WT').toString().trim();
    if (nombre.isEmpty) return 'WT';
    final partes = nombre.split(RegExp(r'\s+'));
    if (partes.length == 1) {
      return partes.first.substring(0, partes.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${partes[0][0]}${partes[1][0]}'.toUpperCase();
  }

  void _abrirNuevaAlarma() {
    setState(() {
      _editingAlarmId = null;
      _selectedHour12 = 7;
      _selectedMinute = 0;
      _isPm = false;
      _nombreController.clear();
      _diasSeleccionados.clear();
      _vibrar = true;
      _unaSolaVez = false;
      _concentracion = false;
      _selectedTone = _cuatroTemasAlarma.first.nombre;
      _isEditingOrCreating = true;
    });
  }

  void _abrirEditarAlarma(_AlarmItem alarma) {
    final _AlarmTheme temaValido = _temaPorNombre(alarma.tono);
    setState(() {
      _editingAlarmId = alarma.id;
      _selectedHour12 = alarma.hora12;
      _selectedMinute = alarma.minuto;
      _isPm = alarma.esPm;
      _nombreController.text = alarma.etiqueta;
      _diasSeleccionados
        ..clear()
        ..addAll(alarma.dias);
      _vibrar = alarma.vibrar;
      _unaSolaVez = alarma.unaSolaVez;
      _concentracion = alarma.concentracion;
      _selectedTone = temaValido.nombre;
      _isEditingOrCreating = true;
    });
  }

  void _guardarAlarma() {
    final String etiqueta = _nombreController.text.trim().isEmpty
        ? 'Alarma'
        : _nombreController.text.trim();
    final List<String> diasOrdenados =
    _todosLosDias.where((d) => _diasSeleccionados.contains(d)).toList();
    final String tonoSeguro = _temaPorNombre(_selectedTone).nombre;

    setState(() {
      if (_editingAlarmId != null) {
        final index = _alarmas.indexWhere((a) => a.id == _editingAlarmId);
        if (index != -1) {
          _alarmas[index] = _AlarmItem(
            id: _editingAlarmId!,
            hora12: _selectedHour12,
            minuto: _selectedMinute,
            esPm: _isPm,
            etiqueta: etiqueta,
            dias: diasOrdenados,
            activa: _alarmas[index].activa,
            vibrar: _vibrar,
            unaSolaVez: _unaSolaVez,
            concentracion: _concentracion,
            tono: tonoSeguro,
          );
        }
      } else {
        _alarmas.insert(
          0,
          _AlarmItem(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            hora12: _selectedHour12,
            minuto: _selectedMinute,
            esPm: _isPm,
            etiqueta: etiqueta,
            dias: diasOrdenados,
            activa: true,
            vibrar: _vibrar,
            unaSolaVez: _unaSolaVez,
            concentracion: _concentracion,
            tono: tonoSeguro,
          ),
        );
      }
      _editingAlarmId = null;
      _nombreController.clear();
      _isEditingOrCreating = false;
    });
  }

  void _eliminarAlarma(String id) {
    if (_alarmaSonando?.id == id) {
      _detenerAlarmaSonando();
    }
    setState(() {
      _alarmas.removeWhere((item) => item.id == id);
    });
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
    String tempTone = _temaPorNombre(_selectedTone).nombre;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: cardWhite,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Elige uno de los 4 temas',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: textDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ..._cuatroTemasAlarma.map((tema) {
                      final bool isCurrent = tempTone == tema.nombre;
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
                            tema.icono,
                            color: isCurrent ? accentOrange : textDark,
                          ),
                          title: Text(
                            tema.nombre,
                            style: TextStyle(
                              color: textDark,
                              fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            tema.descripcion,
                            style: const TextStyle(fontSize: 12, color: textMuted),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Probar tono',
                                icon: const Icon(Icons.play_circle_fill, color: accentOrange),
                                onPressed: () async {
                                  setSheetState(() => tempTone = tema.nombre);
                                  await _probarTemaSeleccionado(tema.nombre);
                                },
                              ),
                              if (isCurrent)
                                const Icon(Icons.check_circle, color: accentOrange),
                            ],
                          ),
                          onTap: () {
                            setSheetState(() => tempTone = tema.nombre);
                          },
                        ),
                      );
                    }),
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
                        onPressed: () {
                          setState(() => _selectedTone = tempTone);
                          Navigator.pop(sheetContext);
                        },
                        child: const Text(
                          'Usar este tema',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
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
  }

  Widget _buildRingingBanner() {
    final _AlarmItem? alarma = _alarmaSonando;
    if (alarma == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: textDark,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.alarm_on, color: accentOrange, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Alarma sonando • ${alarma.horaFormateada}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              Text(
                alarma.tono,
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
      child: _isEditingOrCreating ? _buildCreateOrEditAlarmView() : _buildAlarmListView(),
    );
  }

  Widget _buildHeader({required bool showClose}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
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
              const SizedBox(width: 4),
              IconButton(
                onPressed: () {
                  if (showClose) {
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
    return Column(
      children: [
        _buildHeader(showClose: false),
        _buildRingingBanner(),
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
                  onPressed: () => _probarTemaSeleccionado(_selectedTone),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textDark,
                    side: BorderSide(color: textDark.withValues(alpha: 0.18)),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  icon: const Icon(Icons.volume_up, size: 17, color: accentOrange),
                  label: const Text(
                    'Probar tono',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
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
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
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
                  border: Border.all(color: textDark.withValues(alpha: 0.08)),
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
                              style: const TextStyle(fontSize: 12, color: textMuted),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton.icon(
                              onPressed: () => _abrirEditarAlarma(alarma),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              icon: const Icon(Icons.edit, size: 15, color: accentOrange),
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
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              icon: const Icon(Icons.delete_outline, size: 15, color: textMuted),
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
                          inactiveTrackColor: textMuted.withValues(alpha: 0.25),
                          onChanged: (value) {
                            setState(() {
                              alarma.activa = value;
                              if (value) {
                                alarma.ultimaActivacion = null;
                              }
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${alarma.etiqueta} • ${alarma.tono}',
                      style: const TextStyle(fontSize: 13, color: textMuted),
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

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 28),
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
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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

                // Selector deslizable para hora, minutos y a. m. / p. m.
                GestureDetector(
                  onTap: _escribirHoraManual,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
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
                              style: TextStyle(fontSize: 17, color: textMuted.withValues(alpha: 0.7)),
                            ),
                            const SizedBox(width: 28),
                            Text(
                              prevMin.toString().padLeft(2, '0'),
                              style: TextStyle(fontSize: 17, color: textMuted.withValues(alpha: 0.7)),
                            ),
                            const SizedBox(width: 20),
                            Text(
                              _isPm ? 'a. m.' : 'p. m.',
                              style: TextStyle(fontSize: 13, color: textMuted.withValues(alpha: 0.7)),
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
                                      _selectedHour12 = _selectedHour12 == 12 ? 1 : _selectedHour12 + 1;
                                    } else {
                                      _selectedHour12 = _selectedHour12 == 1 ? 12 : _selectedHour12 - 1;
                                    }
                                  });
                                  _hourDragDelta = 0;
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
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
                              padding: EdgeInsets.symmetric(horizontal: 6),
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
                                      _selectedMinute = _selectedMinute == 59 ? 0 : _selectedMinute + 1;
                                    } else {
                                      _selectedMinute = _selectedMinute == 0 ? 59 : _selectedMinute - 1;
                                    }
                                  });
                                  _minuteDragDelta = 0;
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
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
                            const SizedBox(width: 8),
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
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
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
                              style: TextStyle(fontSize: 17, color: textMuted.withValues(alpha: 0.7)),
                            ),
                            const SizedBox(width: 28),
                            Text(
                              nextMin.toString().padLeft(2, '0'),
                              style: TextStyle(fontSize: 17, color: textMuted.withValues(alpha: 0.7)),
                            ),
                            const SizedBox(width: 20),
                            Text(
                              _isPm ? 'a. m.' : 'p. m.',
                              style: TextStyle(fontSize: 13, color: textMuted.withValues(alpha: 0.7)),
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
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textDark),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _nombreController,
                  style: const TextStyle(color: textDark),
                  decoration: InputDecoration(
                    hintText: 'Ej. Despertar',
                    hintStyle: const TextStyle(color: textMuted),
                    filled: true,
                    fillColor: cardWhite,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: textDark.withValues(alpha: 0.12)),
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
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textDark),
                    ),
                    Text(
                      _diasSeleccionados.isEmpty ? 'Solo hoy' : _diasSeleccionados.join(', '),
                      style: const TextStyle(fontSize: 12, color: textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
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
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: selected ? textDark : cardWhite,
                          shape: BoxShape.circle,
                          border: Border.all(color: textDark.withValues(alpha: 0.15)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          dia,
                          style: TextStyle(
                            fontSize: 10.5,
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
                  icon: Icons.vibration,
                  title: 'Vibrar',
                  value: _vibrar,
                  onChanged: (v) => setState(() => _vibrar = v),
                ),
                _buildOptionSwitch(
                  icon: Icons.repeat_one,
                  title: 'Una sola vez',
                  value: _unaSolaVez,
                  onChanged: (v) => setState(() => _unaSolaVez = v),
                ),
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
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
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
                                  '($_selectedTone)',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, color: textMuted),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Probar tema',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: const Icon(Icons.play_arrow, size: 20, color: accentOrange),
                              onPressed: () => _probarTemaSeleccionado(_selectedTone),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.chevron_right, size: 22, color: textDark),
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
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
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
      padding: const EdgeInsets.symmetric(vertical: 0),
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
