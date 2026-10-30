class RegistroModel {
  int? id;
  String titulo;
  String descripcion;
  String fecha;

  RegistroModel({
    this.id,
    required this.titulo,
    required this.descripcion,
    required this.fecha,
  });

  // Convertir el Objeto a un Map (para guardar en SQLite)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'titulo': titulo,
      'descripcion': descripcion,
      'fecha': fecha,
    };
  }

  // Crear un Objeto a partir de un Map (cuando consultamos la BD)
  factory RegistroModel.fromMap(Map<String, dynamic> map) {
    return RegistroModel(
      id: map['id'],
      titulo: map['titulo'],
      descripcion: map['descripcion'],
      fecha: map['fecha'],
    );
  }
}