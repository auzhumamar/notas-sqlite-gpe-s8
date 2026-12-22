import 'package:shared_preferences/shared_preferences.dart';

/// Preferencias de la app con shared_preferences (pares clave-valor).
///
/// El modo oscuro no va en SQLite: es un solo dato sencillo (sí o no) de la
/// configuración, no un registro que se lista, edita o busca como las notas.
class Preferencias {
  Preferencias._(this._prefs);

  final SharedPreferences _prefs;

  static const claveModoOscuro = 'modo_oscuro';

  static Future<Preferencias> cargar() async => Preferencias._(await SharedPreferences.getInstance());

  /// Si nunca se guardó, empieza en claro.
  bool get modoOscuro => _prefs.getBool(claveModoOscuro) ?? false;

  Future<void> guardarModoOscuro(bool activo) => _prefs.setBool(claveModoOscuro, activo);
}
