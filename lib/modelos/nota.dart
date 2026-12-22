/// Una nota de la app.
///
/// SQLite no tiene tipos para fechas ni para booleanos, así que [toMap] los
/// convierte antes de guardar y [Nota.fromMap] los recupera al leer:
/// - las fechas se guardan como número (milisegundos desde 1970);
/// - el booleano [importante] se guarda como 1 (sí) o 0 (no).
class Nota {
  const Nota({
    this.id,
    required this.titulo,
    this.contenido = '',
    required this.creada,
    required this.editada,
    this.importante = false,
    this.etiqueta = '',
  });

  /// Lo pone SQLite al insertar (AUTOINCREMENT). Es null mientras la nota no se ha guardado.
  final int? id;
  final String titulo;
  final String contenido;
  final DateTime creada;
  final DateTime editada;
  final bool importante;

  /// Columna nueva de la versión 2 de la base (ver onUpgrade en notas_db.dart).
  final String etiqueta;

  /// De objeto Dart a fila de la tabla.
  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'titulo': titulo,
        'contenido': contenido,
        'creada': creada.millisecondsSinceEpoch,
        'editada': editada.millisecondsSinceEpoch,
        'importante': importante ? 1 : 0,
        'etiqueta': etiqueta,
      };

  /// De fila de la tabla a objeto Dart.
  factory Nota.fromMap(Map<String, Object?> fila) => Nota(
        id: fila['id'] as int?,
        titulo: fila['titulo'] as String,
        contenido: (fila['contenido'] as String?) ?? '',
        creada: DateTime.fromMillisecondsSinceEpoch(fila['creada'] as int),
        editada: DateTime.fromMillisecondsSinceEpoch(fila['editada'] as int),
        importante: fila['importante'] == 1,
        etiqueta: (fila['etiqueta'] as String?) ?? '',
      );

  /// Copia con algunos campos cambiados (para editar sin modificar el original).
  Nota copiar({String? titulo, String? contenido, DateTime? editada, bool? importante, String? etiqueta}) => Nota(
        id: id,
        titulo: titulo ?? this.titulo,
        contenido: contenido ?? this.contenido,
        creada: creada,
        editada: editada ?? this.editada,
        importante: importante ?? this.importante,
        etiqueta: etiqueta ?? this.etiqueta,
      );
}

/// Fecha corta para la lista: 22/12/2026 18:05.
String formatearFecha(DateTime f) {
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${dos(f.day)}/${dos(f.month)}/${f.year} ${dos(f.hour)}:${dos(f.minute)}';
}
