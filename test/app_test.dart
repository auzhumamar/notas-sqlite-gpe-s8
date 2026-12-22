import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notas_aurora/datos/notas_db.dart';
import 'package:notas_aurora/datos/preferencias.dart';
import 'package:notas_aurora/main.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late Directory carpeta;
  late NotasDb db;

  setUp(() async {
    carpeta = await Directory.systemTemp.createTemp('notas_app');
    db = NotasDb(fabrica: databaseFactoryFfi, ruta: p.join(carpeta.path, 'notas.db'));
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() async {
    await db.cerrar();
    await carpeta.delete(recursive: true);
  });

  /// Deja que terminen las consultas reales a SQLite (fuera del reloj falso de las pruebas).
  Future<void> esperar(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<void> abrirApp(WidgetTester tester) async {
    final prefs = await tester.runAsync(Preferencias.cargar);
    await tester.pumpWidget(NotasApp(preferencias: prefs!, db: db));
    await esperar(tester);
  }

  testWidgets('sin notas muestra un mensaje; crear desde el editor la agrega a la lista', (tester) async {
    await abrirApp(tester);
    expect(find.text('Todavía no tienes notas'), findsOneWidget);

    await tester.tap(find.text('Nueva nota'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear nota'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un título'), findsOneWidget); // el título es obligatorio

    await tester.enterText(find.widgetWithText(TextFormField, 'Título'), "Reunión con D'Angelo");
    await tester.enterText(find.widgetWithText(TextFormField, 'Contenido'), 'Llevar el informe');
    await tester.tap(find.text('Crear nota'));
    await esperar(tester);
    expect(find.text("Reunión con D'Angelo"), findsOneWidget);
    expect(find.text('Todavía no tienes notas'), findsNothing);
  });

  testWidgets('editar una nota con el mismo editor', (tester) async {
    await abrirApp(tester);
    await tester.tap(find.text('Nueva nota'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Título'), 'Primera');
    await tester.tap(find.text('Crear nota'));
    await esperar(tester);

    await tester.tap(find.text('Primera'));
    await tester.pumpAndSettle();
    expect(find.text('Editar nota'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Título'), 'Primera editada');
    await tester.tap(find.text('Guardar cambios'));
    await esperar(tester);
    expect(find.text('Primera editada'), findsOneWidget);
  });

  testWidgets('deslizar borra y «Deshacer» la recupera', (tester) async {
    await abrirApp(tester);
    await tester.tap(find.text('Nueva nota'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Título'), 'Para borrar');
    await tester.tap(find.text('Crear nota'));
    await esperar(tester);

    await tester.drag(find.text('Para borrar'), const Offset(-600, 0));
    // Sin pumpAndSettle: el SnackBar se cierra solo a los pocos segundos.
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Todavía no tienes notas'), findsOneWidget);
    expect(find.text('Deshacer'), findsOneWidget);

    await tester.tap(find.text('Deshacer'));
    await esperar(tester);
    expect(find.text('Para borrar'), findsOneWidget);
  });

  testWidgets('borrar desde el editor pide confirmación', (tester) async {
    await abrirApp(tester);
    await tester.tap(find.text('Nueva nota'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Título'), 'Confirmar');
    await tester.tap(find.text('Crear nota'));
    await esperar(tester);

    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Borrar nota'));
    await tester.pumpAndSettle();
    expect(find.text('¿Borrar esta nota?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Editar nota'), findsOneWidget);

    await tester.tap(find.byTooltip('Borrar nota'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Borrar'));
    await esperar(tester);
    expect(find.text('Todavía no tienes notas'), findsOneWidget);
  });

  testWidgets('el modo oscuro se guarda y sigue activo al volver a abrir la app', (tester) async {
    await abrirApp(tester);
    expect(Theme.of(tester.element(find.text('Mis notas'))).brightness, Brightness.light);
    await tester.tap(find.byType(Switch));
    await esperar(tester);
    expect(Theme.of(tester.element(find.text('Mis notas'))).brightness, Brightness.dark);

    // «Cerrar y abrir»: se quita la app y se crea otra vez leyendo las preferencias.
    await tester.pumpWidget(const SizedBox());
    await abrirApp(tester);
    expect(Theme.of(tester.element(find.text('Mis notas'))).brightness, Brightness.dark);
  });

  testWidgets('las notas siguen ahí al cerrar y abrir la app', (tester) async {
    await abrirApp(tester);
    for (final t in ['Uno', 'Dos', 'Tres']) {
      await tester.tap(find.text('Nueva nota'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Título'), t);
      await tester.tap(find.text('Crear nota'));
      await esperar(tester);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.cerrar);
    await abrirApp(tester);
    for (final t in ['Uno', 'Dos', 'Tres']) {
      expect(find.text(t), findsOneWidget);
    }
  });

  testWidgets('buscar filtra la lista', (tester) async {
    await abrirApp(tester);
    for (final t in ['Comprar pan', 'Estudiar SQLite']) {
      await tester.tap(find.text('Nueva nota'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Título'), t);
      await tester.tap(find.text('Crear nota'));
      await esperar(tester);
    }
    await tester.enterText(find.byType(TextField).first, 'sqlite');
    await esperar(tester);
    expect(find.text('Estudiar SQLite'), findsOneWidget);
    expect(find.text('Comprar pan'), findsNothing);
  });
}
