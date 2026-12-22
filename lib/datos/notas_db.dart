import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../modelos/nota.dart';

/// Acceso a la base SQLite de las notas: abrir, crear la tabla y el CRUD.
///
/// Todas las condiciones usan `?` con whereArgs: sqflite envía los valores
/// aparte del SQL, así que un título como «Reunión con D'Angelo» no rompe la
/// consulta y nadie puede meter SQL dentro de un texto (inyección SQL).
class NotasDb {
  /// [fabrica] y [ruta] solo se cambian en las pruebas (base en memoria).
  NotasDb({DatabaseFactory? fabrica, this.ruta}) : _fabrica = fabrica ?? databaseFactory;

  final DatabaseFactory _fabrica;

  /// Archivo de la base. Si es null, se usa notas.db en la carpeta de bases del teléfono.
  final String? ruta;

  /// Versión 1: id, titulo, contenido, creada, editada, importante.
  /// Versión 2: se agrega la columna etiqueta (onUpgrade).
  static const version = 2;
  static const tabla = 'notas';

  Database? _db;

  /// La base se abre una sola vez y se reutiliza.
  Future<Database> get _base async => _db ??= await _abrir();

  Future<Database> _abrir() async {
    final archivo = ruta ?? join(await getDatabasesPath(), 'notas.db');
    return _fabrica.openDatabase(
      archivo,
      options: OpenDatabaseOptions(version: version, onCreate: _crearTabla, onUpgrade: _actualizar),
    );
  }

  /// onCreate: solo corre la primera vez, cuando el archivo de la base no existe.
  static Future<void> _crearTabla(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tabla (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        titulo TEXT NOT NULL,
        contenido TEXT NOT NULL DEFAULT '',
        creada INTEGER NOT NULL,
        editada INTEGER NOT NULL,
        importante INTEGER NOT NULL DEFAULT 0,
        etiqueta TEXT NOT NULL DEFAULT ''
      )
    ''');
  }

  /// onUpgrade: corre cuando el teléfono tiene una base de una versión anterior.
  /// Agrega lo que falta sin borrar las notas que ya existen.
  static Future<void> _actualizar(Database db, int anterior, int nueva) async {
    if (anterior < 2) {
      await db.execute("ALTER TABLE $tabla ADD COLUMN etiqueta TEXT NOT NULL DEFAULT ''");
    }
  }

  /// Crear. Devuelve el id que asignó SQLite.
  /// Si la nota ya trae id (por ejemplo, al deshacer un borrado), se guarda con ese mismo id.
  Future<int> crear(Nota nota) async => (await _base).insert(tabla, nota.toMap());

  /// Listar, primero las importantes y luego las más recientes.
  /// Con [busqueda] filtra por título o contenido usando LIKE y whereArgs.
  Future<List<Nota>> listar({String busqueda = ''}) async {
    final texto = busqueda.trim();
    final filas = await (await _base).query(
      tabla,
      where: texto.isEmpty ? null : 'titulo LIKE ? OR contenido LIKE ?',
      whereArgs: texto.isEmpty ? null : ['%$texto%', '%$texto%'],
      orderBy: 'importante DESC, editada DESC',
    );
    return filas.map(Nota.fromMap).toList();
  }

  /// Leer una sola nota por su id.
  Future<Nota?> buscarPorId(int id) async {
    final filas = await (await _base).query(tabla, where: 'id = ?', whereArgs: [id], limit: 1);
    return filas.isEmpty ? null : Nota.fromMap(filas.first);
  }

  /// Editar. Devuelve cuántas filas cambió (1 si la nota existía).
  Future<int> editar(Nota nota) async =>
      (await _base).update(tabla, nota.toMap(), where: 'id = ?', whereArgs: [nota.id]);

  /// Borrar. Devuelve cuántas filas borró.
  Future<int> borrar(int id) async => (await _base).delete(tabla, where: 'id = ?', whereArgs: [id]);

  Future<void> cerrar() async {
    await _db?.close();
    _db = null;
  }
}
