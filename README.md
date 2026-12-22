# Mis notas · GPE S8 (Programación Móvil, UIDE)

App de notas en Flutter, aparte del proyecto integrador. Guarda las notas en **SQLite** (`sqflite`) y recuerda el **modo oscuro** con `shared_preferences`, aunque se cierre la app.

**Autora:** Aurora Zhuma · Docente: Ing. Richard Armijos

## Cómo ejecutarla

```bash
flutter pub get
flutter run          # después de instalar plugins, detener y volver a ejecutar (no hot reload)
flutter test         # 21 pruebas: modelo, base de datos, preferencias y pantallas
```

## Qué tiene

| Requisito | Dónde |
|---|---|
| Tabla `notas` creada en `onCreate`, 7 columnas: `id`, `titulo`, `contenido`, `creada` y `editada` (fechas como número), `importante` (0 o 1), `etiqueta` | `lib/datos/notas_db.dart` |
| Modelo `Nota` con `toMap` y `fromMap` que convierten la fecha y el booleano | `lib/modelos/nota.dart` |
| Crear, listar, editar y borrar; todas las condiciones con `whereArgs` | `lib/datos/notas_db.dart` |
| Lista con mensaje cuando no hay notas, deslizar para borrar con «Deshacer» | `lib/pantallas/lista_notas_screen.dart` |
| Un solo editor para crear y editar; borrar desde el editor con confirmación | `lib/pantallas/editor_nota_screen.dart` |
| Interruptor de modo oscuro guardado con `shared_preferences` | `lib/datos/preferencias.dart`, `lib/main.dart` |
| Reto: búsqueda con `LIKE ?` y `whereArgs` | `NotasDb.listar(busqueda:)` |
| Reto: versión 2 de la base con la columna `etiqueta` y su `onUpgrade` | `NotasDb._actualizar` |
