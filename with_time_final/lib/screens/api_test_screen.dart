import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/post_model.dart'; // Importamos nuestro modelo

class ApiTestScreen extends StatefulWidget {
  const ApiTestScreen({super.key});

  @override
  State<ApiTestScreen> createState() => _ApiTestScreenState();
}

class _ApiTestScreenState extends State<ApiTestScreen> {
  // Controlador para el campo donde el usuario altera el ID
  final TextEditingController _idController = TextEditingController(text: '1');

  bool _isLoading = false;
  PostModel? _postObjeto;
  String? _errorMessage;

  // Método para hacer la petición GET dinámica alterando el campo ID
  Future<void> _consultarApiPost() async {
    final String idInput = _idController.text.trim();

    if (idInput.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor ingresa un ID válido')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _postObjeto = null;
    });

    try {
      // Endpoint dinámico simulando GET /api/v1/posts/{id}
      final url = Uri.parse('https://jsonplaceholder.typicode.com/posts/$idInput');

      // Verbo HTTP: GET
      final response = await http.get(url);

      // Validar el código de estado HTTP
      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = jsonDecode(response.body);

        // Traducir el JSON a un Objeto tipado (PostModel)
        setState(() {
          _postObjeto = PostModel.fromJson(jsonData);
          _isLoading = false;
        });
      } else if (response.statusCode == 404) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Error 404: El registro con ID $idInput no existe en el servidor.';
        });
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Error HTTP: Código ${response.statusCode}';
        });
      }
    } catch (e) {
      // Manejo de excepciones de red
      setState(() {
        _isLoading = false;
        _errorMessage = 'Falla de red o conexión: $e';
      });
    }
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
          'Prueba Dinámica API',
          style: TextStyle(color: vermilionLight, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: vermilionLight),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Alterar parámetro de consulta (ID):',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            // --- CAMPO PARA ALTERAR EL VALOR (ID) ---
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _idController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey.shade900,
                      labelText: 'Escribe un ID (ej. 1, 5, 10)',
                      labelStyle: const TextStyle(color: Colors.grey),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade700),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade700),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Botón para procesar la petición GET
                SizedBox(
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: vermilionPrimary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _isLoading ? null : _consultarApiPost,
                    child: _isLoading
                        ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                        : const Text(
                      'Consultar GET',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),

            const Text(
              'Resultado procesado en Objeto (No JSON plano):',
              style: TextStyle(color: vermilionLight, fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // --- MOSTRAR RESULTADO, ERROR O ESTADO VACÍO ---
            Expanded(
              child: Center(
                child: _errorMessage != null
                    ? Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 16),
                  textAlign: TextAlign.center,
                )
                    : _postObjeto == null
                    ? Text(
                  'Ingresa un ID y presiona "Consultar GET" para ver la respuesta mapeada.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 15),
                  textAlign: TextAlign.center,
                )
                    : Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade900,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: vermilionPrimary, width: 1.5),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Post ID: ${_postObjeto!.id}',
                              style: const TextStyle(
                                color: vermilionLight,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'User ID: ${_postObjeto!.userId}',
                              style: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                            ),
                          ],
                        ),
                        const Divider(color: Colors.grey, height: 20),
                        const Text(
                          'Título:',
                          style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _postObjeto!.title,
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Detalle / Contenido:',
                          style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _postObjeto!.body,
                          style: TextStyle(color: Colors.grey.shade300, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}