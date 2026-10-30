import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/registro_model.dart';

class DatabaseHelper {
  // Patrón Singleton para mantener una única instancia activa de la BD
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('with_time.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE registros (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        titulo TEXT NOT NULL,
        descripcion TEXT NOT NULL,
        fecha TEXT NOT NULL
      )
    ''');
  }

  // ==========================================
  // 1. CREATE (Insertar un nuevo registro)
  // ==========================================
  Future<int> createRegistro(RegistroModel registro) async {
    final db = await instance.database;
    return await db.insert('registros', registro.toMap());
  }

  // ==========================================
  // 2. READ (Consultar / Leer todos los registros)
  // ==========================================
  Future<List<RegistroModel>> readAllRegistros() async {
    final db = await instance.database;
    final result = await db.query('registros', orderBy: 'id DESC');

    // Convertimos cada fila de la base de datos en una lista de objetos Modelo
    return result.map((json) => RegistroModel.fromMap(json)).toList();
  }

  // ==========================================
  // 3. UPDATE (Actualizar un registro existente)
  // ==========================================
  Future<int> updateRegistro(RegistroModel registro) async {
    final db = await instance.database;
    return await db.update(
      'registros',
      registro.toMap(),
      where: 'id = ?',
      whereArgs: [registro.id],
    );
  }

  // ==========================================
  // 4. DELETE (Eliminar un registro por su ID)
  // ==========================================
  Future<int> deleteRegistro(int id) async {
    final db = await instance.database;
    return await db.delete(
      'registros',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Cerrar la conexión de la base de datos
  Future close() async {
    final db = await instance.database;
    db.close();
  }
}