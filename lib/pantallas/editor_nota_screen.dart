import 'package:material_ui/material_ui.dart';

import '../datos/notas_db.dart';
import '../modelos/nota.dart';

/// Un solo editor para crear y para editar: si recibe [nota] edita, si no, crea.
/// Al guardar devuelve true con Navigator.pop para que la lista se recargue.
class EditorNotaScreen extends StatefulWidget {
  const EditorNotaScreen({super.key, required this.db, this.nota});

  final NotasDb db;
  final Nota? nota;

  @override
  State<EditorNotaScreen> createState() => _EditorNotaScreenState();
}

class _EditorNotaScreenState extends State<EditorNotaScreen> {
  final _formulario = GlobalKey<FormState>();
  late final _titulo = TextEditingController(text: widget.nota?.titulo);
  late final _contenido = TextEditingController(text: widget.nota?.contenido);
  late final _etiqueta = TextEditingController(text: widget.nota?.etiqueta);
  late bool _importante = widget.nota?.importante ?? false;
  bool _guardando = false;

  bool get _editando => widget.nota != null;

  @override
  void dispose() {
    _titulo.dispose();
    _contenido.dispose();
    _etiqueta.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formulario.currentState!.validate()) return;
    setState(() => _guardando = true);
    final ahora = DateTime.now();
    final original = widget.nota;
    if (original == null) {
      await widget.db.crear(Nota(
        titulo: _titulo.text.trim(),
        contenido: _contenido.text.trim(),
        creada: ahora,
        editada: ahora,
        importante: _importante,
        etiqueta: _etiqueta.text.trim(),
      ));
    } else {
      await widget.db.editar(original.copiar(
        titulo: _titulo.text.trim(),
        contenido: _contenido.text.trim(),
        editada: ahora,
        importante: _importante,
        etiqueta: _etiqueta.text.trim(),
      ));
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  /// Borrar desde el editor pide confirmación antes de tocar la base.
  Future<void> _borrar() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Borrar esta nota?'),
        content: Text('«${widget.nota!.titulo}» se borrará para siempre.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Borrar')),
        ],
      ),
    );
    if (confirmado != true) return;
    await widget.db.borrar(widget.nota!.id!);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final nota = widget.nota;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar nota' : 'Nueva nota'),
        actions: [
          if (_editando)
            IconButton(tooltip: 'Borrar nota', icon: const Icon(Icons.delete_outline), onPressed: _borrar),
        ],
      ),
      body: Form(
        key: _formulario,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titulo,
              autofocus: !_editando,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Título', border: OutlineInputBorder()),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Escribe un título' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _contenido,
              minLines: 5,
              maxLines: 12,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Contenido',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _etiqueta,
              decoration: const InputDecoration(
                labelText: 'Etiqueta (opcional)',
                prefixText: '#',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 4),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Importante'),
              subtitle: const Text('Se guarda como 1 (sí) o 0 (no)'),
              value: _importante,
              onChanged: (v) => setState(() => _importante = v),
            ),
            if (nota != null)
              Text(
                'Creada: ${formatearFecha(nota.creada)}   ·   Editada: ${formatearFecha(nota.editada)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _guardando ? null : _guardar,
              icon: const Icon(Icons.save),
              label: Text(_editando ? 'Guardar cambios' : 'Crear nota'),
            ),
          ],
        ),
      ),
    );
  }
}
