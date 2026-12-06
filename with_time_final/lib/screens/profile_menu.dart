import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'login_screen.dart';

/// Iniciales (máx. 2 letras) a partir del nombre de usuario.
String inicialesDe(Object? nombreRaw) {
  final String nombre = (nombreRaw ?? 'WT').toString().trim();
  if (nombre.isEmpty) return 'WT';
  final List<String> partes = nombre.split(RegExp(r'\s+'));
  if (partes.length == 1) {
    return partes.first
        .substring(0, partes.first.length >= 2 ? 2 : 1)
        .toUpperCase();
  }
  return '${partes[0][0]}${partes[1][0]}'.toUpperCase();
}

/// Muestra la caja con la foto de perfil, el nombre y el botón "Salir de la cuenta".
/// [oscuro] = true para combinar con la pantalla de Calendario.
Future<void> mostrarPerfilUsuario(
    BuildContext context,
    Map<String, dynamic> userData, {
      bool oscuro = false,
    }) {
  return showDialog<void>(
    context: context,
    builder: (_) => _PerfilDialog(userData: userData, oscuro: oscuro),
  );
}

class _PerfilDialog extends StatefulWidget {
  final Map<String, dynamic> userData;
  final bool oscuro;

  const _PerfilDialog({required this.userData, required this.oscuro});

  @override
  State<_PerfilDialog> createState() => _PerfilDialogState();
}

class _PerfilDialogState extends State<_PerfilDialog> {
  String? _fotoPath;

  String get _nombre => (widget.userData['nombre'] ?? 'Usuario').toString();
  String get _prefsKey => 'foto_perfil_$_nombre';

  // Paleta según la pantalla desde la que se abre
  Color get _fondo =>
      widget.oscuro ? const Color(0xFF212121) : const Color(0xFFFFFCF8);
  Color get _texto => widget.oscuro ? Colors.white : const Color(0xFF4A2511);
  Color get _suave =>
      widget.oscuro ? Colors.grey.shade400 : const Color(0xFF8C7A6B);
  Color get _acento =>
      widget.oscuro ? const Color(0xFFFF640A) : const Color(0xFFF27D31);

  @override
  void initState() {
    super.initState();
    _cargarFoto();
  }

  Future<void> _cargarFoto() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? path = prefs.getString(_prefsKey);
      if (path != null && await File(path).exists()) {
        if (!mounted) return;
        setState(() => _fotoPath = path);
      }
    } catch (_) {}
  }

  Future<void> _cambiarFoto() async {
    try {
      const XTypeGroup imagenes = XTypeGroup(
        label: 'Imágenes',
        extensions: <String>['jpg', 'jpeg', 'png', 'webp'],
        mimeTypes: <String>['image/jpeg', 'image/png', 'image/webp'],
      );
      final XFile? picked =
      await openFile(acceptedTypeGroups: <XTypeGroup>[imagenes]);
      if (picked == null) return;

      final Directory docs = await getApplicationDocumentsDirectory();
      final Directory carpeta = Directory('${docs.path}/perfil');
      if (!await carpeta.exists()) await carpeta.create(recursive: true);

      final String ext = picked.name.contains('.')
          ? picked.name.split('.').last.toLowerCase()
          : 'jpg';
      final String seguro = _nombre.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      // Nombre único: evita que Flutter muestre la imagen anterior en caché
      final String destino =
          '${carpeta.path}/${seguro}_${DateTime.now().millisecondsSinceEpoch}.$ext';
      await picked.saveTo(destino);

      final prefs = await SharedPreferences.getInstance();
      final String? anterior = prefs.getString(_prefsKey);
      await prefs.setString(_prefsKey, destino);
      if (anterior != null && anterior != destino) {
        try {
          await File(anterior).delete();
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() => _fotoPath = destino);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo cambiar la foto de perfil.')),
      );
    }
  }

  void _salirDeLaCuenta() {
    // Quita todas las pantallas (incluida esta caja) y vuelve al login
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hayFoto = _fotoPath != null;

    return Dialog(
      backgroundColor: _fondo,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: widget.oscuro
            ? const BorderSide(color: Color(0xFF424242), width: 1.5)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: _cambiarFoto,
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: _acento.withValues(alpha: 0.22),
                    backgroundImage:
                    hayFoto ? FileImage(File(_fotoPath!)) : null,
                    child: hayFoto
                        ? null
                        : Text(
                      inicialesDe(_nombre),
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: _texto,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: _acento,
                        shape: BoxShape.circle,
                        border: Border.all(color: _fondo, width: 2),
                      ),
                      child: const Icon(Icons.camera_alt,
                          size: 15, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _nombre,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: _texto,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Toca la foto para cambiarla',
              style: TextStyle(fontSize: 12, color: _suave),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _salirDeLaCuenta,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _acento,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.logout),
                label: const Text(
                  'Salir de la cuenta',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
