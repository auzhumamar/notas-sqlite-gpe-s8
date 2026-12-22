import 'package:flutter_test/flutter_test.dart';
import 'package:notas_aurora/datos/preferencias.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('el modo oscuro empieza apagado y se recuerda al volver a cargar', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await Preferencias.cargar();
    expect(prefs.modoOscuro, isFalse);
    await prefs.guardarModoOscuro(true);
    expect((await Preferencias.cargar()).modoOscuro, isTrue);
  });
}
