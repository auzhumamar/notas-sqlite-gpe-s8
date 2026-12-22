import 'package:material_ui/material_ui.dart';

import '../datos/notas_db.dart';
import '../modelos/nota.dart';
import 'editor_nota_screen.dart';

/// Lista de notas: buscar, crear, abrir para editar, deslizar para borrar
/// (con «Deshacer») y el interruptor del modo oscuro.
class ListaNotasScreen extends StatefulWidget {
  const ListaNotasScreen({super.key, required this.db, required this.oscuro, required this.alCambiarModo});

  final NotasDb db;
  final bool oscuro;
  final ValueChanged<bool> alCambiarModo;

  @override
  State<ListaNotasScreen> createState() => _ListaNotasScreenState();
}

class _ListaNotasScreenState extends State<ListaNotasScreen> {
  List<Nota> _notas = [];
  bool _cargando = true;
  String _busqueda = '';
  final _buscador = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _buscador.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    final notas = await widget.db.listar(busqueda: _busqueda);
    if (!mounted) return;
    setState(() {
      _notas = notas;
      _cargando = false;
    });
  }

  /// Abre el editor (nota null = crear). Si se guardó algo, recarga la lista.
  Future<void> _abrirEditor([Nota? nota]) async {
    final cambio = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EditorNotaScreen(db: widget.db, nota: nota)),
    );
    if (cambio == true) await _cargar();
  }

  /// Borra de la base y ofrece deshacer: la misma nota se vuelve a insertar con su id.
  Future<void> _borrar(Nota nota) async {
    setState(() => _notas.remove(nota));
    await widget.db.borrar(nota.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Nota «${nota.titulo}» borrada'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () async {
            await widget.db.crear(nota);
            await _cargar();
          },
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis notas'),
        actions: [
          Icon(widget.oscuro ? Icons.dark_mode : Icons.light_mode),
          Switch(
            value: widget.oscuro,
            onChanged: widget.alCambiarModo,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _buscador,
              decoration: InputDecoration(
                hintText: 'Buscar en título o contenido',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _busqueda.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar búsqueda',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _buscador.clear();
                          _busqueda = '';
                          _cargar();
                        },
                      ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
                isDense: true,
              ),
              onChanged: (texto) {
                _busqueda = texto;
                _cargar();
              },
            ),
          ),
          Expanded(child: _cuerpo(colores)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Nueva nota'),
      ),
    );
  }

  Widget _cuerpo(ColorScheme colores) {
    if (_cargando) return const Center(child: CircularProgressIndicator());
    if (_notas.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.note_alt_outlined, size: 72, color: colores.outline),
              const SizedBox(height: 12),
              Text(
                _busqueda.isEmpty ? 'Todavía no tienes notas' : 'Ninguna nota coincide con «$_busqueda»',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (_busqueda.isEmpty) ...[
                const SizedBox(height: 4),
                const Text('Toca «Nueva nota» para crear la primera.', textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: _notas.length,
      itemBuilder: (context, i) {
        final nota = _notas[i];
        return Dismissible(
          key: ValueKey(nota.id),
          direction: DismissDirection.endToStart,
          background: Container(
            color: colores.errorContainer,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            child: Icon(Icons.delete, color: colores.onErrorContainer),
          ),
          onDismissed: (_) => _borrar(nota),
          child: Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: ListTile(
              leading: Icon(
                nota.importante ? Icons.star : Icons.sticky_note_2_outlined,
                color: nota.importante ? Colors.amber.shade700 : colores.primary,
              ),
              title: Text(nota.titulo, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                [
                  if (nota.contenido.isNotEmpty) nota.contenido.split('\n').first,
                  [formatearFecha(nota.editada), if (nota.etiqueta.isNotEmpty) '#${nota.etiqueta}'].join('  ·  '),
                ].join('\n'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => _abrirEditor(nota),
            ),
          ),
        );
      },
    );
  }
}
