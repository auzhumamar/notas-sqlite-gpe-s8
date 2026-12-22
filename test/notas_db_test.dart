import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:notas_aurora/datos/notas_db.dart';
import 'package:notas_aurora/modelos/nota.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late NotasDb db;
  late Directory carpeta;

  Nota nueva(String titulo, {bool importante = false}) {
    final ahora = DateTime.now();
    return Nota(titulo: titulo, creada: ahora, editada: ahora, importante: importante);
  }

  setUp(() async {
    carpeta = await Directory.systemTemp.createTemp('notas_test');
    db = NotasDb(fabrica: databaseFactoryFfi, ruta: p.join(carpeta.path, 'notas.db'));
  });

  tearDown(() async {
    await db.cerrar();
    await carpeta.delete(recursive: true);
  });

  test('crear y listar: la tabla se crea en onCreate y guarda las notas', () async {
    expect(await db.listar(), isEmpty);
    for (final t in ['Uno', 'Dos', 'Tres']) {
      await db.crear(nueva(t));
    }
    expect((await db.listar()).map((n) => n.titulo), containsAll(['Uno', 'Dos', 'Tres']));
  });

  test('la tabla tiene al menos cinco columnas', () async {
    await db.crear(nueva('x'));
    final abierta = await databaseFactoryFfi.openDatabase(db.ruta!);
    final columnas = await abierta.rawQuery('PRAGMA table_info(notas)');
    expect(columnas.map((c) => c['name']),
        containsAll(['id', 'titulo', 'contenido', 'creada', 'editada', 'importante', 'etiqueta']));
  });

  test("un título con apóstrofo (Reunión con D'Angelo) se guarda sin error", () async {
    final id = await db.crear(nueva("Reunión con D'Angelo"));
    expect((await db.buscarPorId(id))!.titulo, "Reunión con D'Angelo");
  });

  test('editar cambia solo esa nota', () async {
    final id = await db.crear(nueva('Antes'));
    await db.crear(nueva('Otra'));
    final nota = (await db.buscarPorId(id))!;
    expect(await db.editar(nota.copiar(titulo: 'Después', importante: true)), 1);
    final editada = (await db.buscarPorId(id))!;
    expect(editada.titulo, 'Después');
    expect(editada.importante, isTrue);
    expect((await db.listar()).length, 2);
  });

  test('borrar y deshacer (volver a insertar con el mismo id)', () async {
    final id = await db.crear(nueva('Borrar'));
    final nota = (await db.buscarPorId(id))!;
    expect(await db.borrar(id), 1);
    expect(await db.listar(), isEmpty);
    await db.crear(nota);
    expect((await db.buscarPorId(id))!.titulo, 'Borrar');
  });

  test('las importantes salen primero', () async {
    await db.crear(nueva('Normal'));
    await db.crear(nueva('Urgente', importante: true));
    expect((await db.listar()).first.titulo, 'Urgente');
  });

  test('búsqueda con LIKE y whereArgs, también con apóstrofo', () async {
    await db.crear(nueva("Reunión con D'Angelo"));
    await db.crear(nueva('Comprar pan'));
    expect((await db.listar(busqueda: 'reunión')).single.titulo, "Reunión con D'Angelo");
    expect((await db.listar(busqueda: "D'Ang")).length, 1);
    expect(await db.listar(busqueda: 'xyz'), isEmpty);
  });

  test('onUpgrade: una base de la versión 1 pasa a la 2 sin perder notas', () async {
    await db.cerrar();
    final ruta = db.ruta!;
    final v1 = await databaseFactoryFfi.openDatabase(ruta,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (d, _) => d.execute(
              'CREATE TABLE notas (id INTEGER PRIMARY KEY AUTOINCREMENT, titulo TEXT NOT NULL, contenido TEXT NOT NULL DEFAULT \'\', '
              'creada INTEGER NOT NULL, editada INTEGER NOT NULL, importante INTEGER NOT NULL DEFAULT 0)'),
        ));
    await v1.insert('notas', {'titulo': 'Vieja', 'contenido': '', 'creada': 0, 'editada': 0, 'importante': 1});
    await v1.close();

    final notas = await NotasDb(fabrica: databaseFactoryFfi, ruta: ruta).listar();
    expect(notas.single.titulo, 'Vieja');
    expect(notas.single.etiqueta, '');
    expect(notas.single.importante, isTrue);
  });

  test('ninguna consulta del código interpola valores en el SQL', () {
    final codigo = File('lib/datos/notas_db.dart').readAsStringSync();
    expect(RegExp(r"where: '[^']*\$").hasMatch(codigo), isFalse);
    expect(RegExp(r'rawQuery|rawUpdate|rawDelete|rawInsert').hasMatch(codigo), isFalse);
  });
}
