import 'package:flutter_test/flutter_test.dart';
import 'package:notas_aurora/modelos/nota.dart';

void main() {
  final fecha = DateTime(2026, 12, 22, 18, 5);

  test('toMap guarda la fecha como número y el booleano como 0 o 1', () {
    final mapa = Nota(titulo: 'Tarea', creada: fecha, editada: fecha, importante: true).toMap();
    expect(mapa['creada'], fecha.millisecondsSinceEpoch);
    expect(mapa['creada'], isA<int>());
    expect(mapa['importante'], 1);
    expect(mapa.containsKey('id'), isFalse); // la nota nueva no trae id: lo pone SQLite
    expect(Nota(titulo: 'x', creada: fecha, editada: fecha).toMap()['importante'], 0);
  });

  test('fromMap recupera la fecha y el booleano', () {
    final nota = Nota.fromMap({
      'id': 7,
      'titulo': 'Reunión con D\'Angelo',
      'contenido': 'Llevar el informe',
      'creada': fecha.millisecondsSinceEpoch,
      'editada': fecha.millisecondsSinceEpoch,
      'importante': 0,
      'etiqueta': 'uide',
    });
    expect(nota.id, 7);
    expect(nota.creada, fecha);
    expect(nota.importante, isFalse);
    expect(nota.etiqueta, 'uide');
  });

  test('ida y vuelta sin perder datos', () {
    final original = Nota(id: 3, titulo: 'A', contenido: 'B', creada: fecha, editada: fecha, importante: true, etiqueta: 'c');
    final copia = Nota.fromMap(original.toMap());
    expect(copia.toMap(), original.toMap());
  });

  test('formatearFecha', () => expect(formatearFecha(fecha), '22/12/2026 18:05'));
}
