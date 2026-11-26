import 'package:flutter/material.dart';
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
    this.tono = 'Predeterminado',
  });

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
}

class _AlarmHomeTab extends StatefulWidget {
  final Map<String, dynamic> userData;

  const _AlarmHomeTab({required this.userData});

  @override
  State<_AlarmHomeTab> createState() => _AlarmHomeTabState();
}

class _AlarmHomeTabState extends State<_AlarmHomeTab> {
  static const Color bgCream = Color(0xFFFAF3EA);
  static const Color cardWhite = Color(0xFFFFFCF8);
  static const Color cardSoft = Color(0xFFF7ECE1);
  static const Color accentOrange = Color(0xFFF27D31);
  static const Color textDark = Color(0xFF4A2511);
  static const Color textMuted = Color(0xFF8C7A6B);

  bool _isEditingOrCreating = false;
  String? _editingAlarmId;

  final List<_AlarmItem> _alarmas = [];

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
  String _selectedTone = 'Predeterminado';

  final List<String> _tonosDisponibles = [
    'Predeterminado',
    'Amanecer suave',
    'Campana clásica',
    'Pulso digital',
    'Brisa matinal',
  ];

  @override
  void dispose() {
    _nombreController.dispose();
    super.dispose();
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
      _selectedTone = 'Predeterminado';
      _isEditingOrCreating = true;
    });
  }

  void _abrirEditarAlarma(_AlarmItem alarma) {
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
      _selectedTone = alarma.tono;
      _isEditingOrCreating = true;
    });
  }

  void _guardarAlarma() {
    final String etiqueta = _nombreController.text.trim().isEmpty
        ? 'Alarma'
        : _nombreController.text.trim();
    final List<String> diasOrdenados =
    _todosLosDias.where((d) => _diasSeleccionados.contains(d)).toList();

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
            tono: _selectedTone,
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
            tono: _selectedTone,
          ),
        );
      }
      _editingAlarmId = null;
      _nombreController.clear();
      _isEditingOrCreating = false;
    });
  }

  void _eliminarAlarma(String id) {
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

  Future<void> _agregarArchivoAudio(BuildContext sheetContext) async {
    final TextEditingController fileController = TextEditingController();
    String extSeleccionada = '.mp3';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: cardWhite,
              title: const Text(
                'Agregar tono (MP3 / MP4)',
                style: TextStyle(color: textDark, fontWeight: FontWeight.w700),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: fileController,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del archivo',
                      hintText: 'Ej. mi_alarma',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ChoiceChip(
                        label: const Text('.mp3'),
                        selected: extSeleccionada == '.mp3',
                        selectedColor: accentOrange,
                        onSelected: (_) => setDialogState(() => extSeleccionada = '.mp3'),
                      ),
                      const SizedBox(width: 10),
                      ChoiceChip(
                        label: const Text('.mp4'),
                        selected: extSeleccionada == '.mp4',
                        selectedColor: accentOrange,
                        onSelected: (_) => setDialogState(() => extSeleccionada = '.mp4'),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar', style: TextStyle(color: textMuted)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentOrange,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    String raw = fileController.text.trim();
                    if (raw.isEmpty) raw = 'tono_personalizado';
                    final String nombreFinal =
                    (raw.endsWith('.mp3') || raw.endsWith('.mp4'))
                        ? raw
                        : '$raw$extSeleccionada';

                    setState(() {
                      if (!_tonosDisponibles.contains(nombreFinal)) {
                        _tonosDisponibles.add(nombreFinal);
                      }
                      _selectedTone = nombreFinal;
                    });
                    Navigator.pop(dialogContext);
                    if (sheetContext.mounted) {
                      Navigator.pop(sheetContext);
                    }
                  },
                  child: const Text('Agregar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _seleccionarTono() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Seleccionar tono',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textDark,
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.audio_file, color: accentOrange),
                  title: const Text(
                    'Agregar archivo (MP3 / MP4)',
                    style: TextStyle(
                      color: textDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => _agregarArchivoAudio(sheetContext),
                ),
                const Divider(height: 8),
                ..._tonosDisponibles.map((tono) {
                  final bool isCurrent = _selectedTone == tono;
                  return ListTile(
                    title: Text(
                      tono,
                      style: TextStyle(
                        color: textDark,
                        fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                    trailing: isCurrent
                        ? const Icon(Icons.check, color: accentOrange)
                        : null,
                    onTap: () {
                      setState(() => _selectedTone = tono);
                      Navigator.pop(sheetContext);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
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
      padding: const EdgeInsets.only(bottom: 24),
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
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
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
                            const SizedBox(width: 34),
                            Text(
                              prevMin.toString().padLeft(2, '0'),
                              style: TextStyle(fontSize: 17, color: textMuted.withValues(alpha: 0.7)),
                            ),
                            const SizedBox(width: 24),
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
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                                      _selectedMinute = _selectedMinute == 59 ? 0 : _selectedMinute + 1;
                                    } else {
                                      _selectedMinute = _selectedMinute == 0 ? 59 : _selectedMinute - 1;
                                    }
                                  });
                                  _minuteDragDelta = 0;
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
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
                            const SizedBox(width: 34),
                            Text(
                              nextMin.toString().padLeft(2, '0'),
                              style: TextStyle(fontSize: 17, color: textMuted.withValues(alpha: 0.7)),
                            ),
                            const SizedBox(width: 24),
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

                const SizedBox(height: 16),
                const Text(
                  'Nombre de la alarma',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textDark),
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
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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

                const SizedBox(height: 16),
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
                          border: Border.all(color: textDark.withValues(alpha: 0.15)),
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

                const SizedBox(height: 14),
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

                const SizedBox(height: 6),
                InkWell(
                  onTap: _seleccionarTono,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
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
                            if (_selectedTone != 'Predeterminado') ...[
                              const SizedBox(width: 8),
                              Text(
                                '($_selectedTone)',
                                style: const TextStyle(fontSize: 12, color: textMuted),
                              ),
                            ],
                          ],
                        ),
                        const Icon(Icons.add, size: 22, color: textDark),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),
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