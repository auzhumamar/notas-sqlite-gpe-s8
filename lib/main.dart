import 'package:material_ui/material_ui.dart';

import 'datos/notas_db.dart';
import 'datos/preferencias.dart';
import 'pantallas/lista_notas_screen.dart';

Future<void> main() async {
  // Necesario antes de usar plugins (shared_preferences, sqflite) en main.
  WidgetsFlutterBinding.ensureInitialized();
  // El modo oscuro se lee antes de dibujar la primera pantalla, para que no parpadee.
  final preferencias = await Preferencias.cargar();
  runApp(NotasApp(preferencias: preferencias, db: NotasDb()));
}

class NotasApp extends StatefulWidget {
  const NotasApp({super.key, required this.preferencias, required this.db});

  final Preferencias preferencias;
  final NotasDb db;

  @override
  State<NotasApp> createState() => _NotasAppState();
}

class _NotasAppState extends State<NotasApp> {
  late bool _oscuro = widget.preferencias.modoOscuro;

  Future<void> _cambiarModo(bool oscuro) async {
    setState(() => _oscuro = oscuro);
    await widget.preferencias.guardarModoOscuro(oscuro);
  }

  @override
  Widget build(BuildContext context) {
    const semilla = Color(0xFF00897B);
    return MaterialApp(
      title: 'Mis notas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: semilla, brightness: Brightness.light),
      darkTheme: ThemeData(colorSchemeSeed: semilla, brightness: Brightness.dark),
      themeMode: _oscuro ? ThemeMode.dark : ThemeMode.light,
      home: ListaNotasScreen(db: widget.db, oscuro: _oscuro, alCambiarModo: _cambiarModo),
    );
  }
}
