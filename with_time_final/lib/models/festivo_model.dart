class FestivoModel {
  final String fecha;
  final String nombreLocal;
  final String tipo;

  FestivoModel({
    required this.fecha,
    required this.nombreLocal,
    required this.tipo,
  });

  factory FestivoModel.fromJson(Map<String, dynamic> json) {
    return FestivoModel(
      fecha: json['date'] ?? 'Fecha desconocida',
      nombreLocal: json['localName'] ?? 'Sin nombre',
      tipo: (json['types'] != null && (json['types'] as List).isNotEmpty)
          ? json['types'][0]
          : 'General',
    );
  }
}