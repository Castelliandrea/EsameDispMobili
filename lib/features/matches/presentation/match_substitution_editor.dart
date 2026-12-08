import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

Future<Map<String, dynamic>?> showMatchSubstitutionEditor(
  BuildContext context, {
  required int halfMinutes,
  required List<Map<String, dynamic>> players,
  required Set<String> starterIds,
  Map<String, dynamic>? initial,
}) =>
    showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _Editor(
        halfMinutes: halfMinutes,
        players: players,
        starterIds: starterIds,
        initial: initial,
      ),
    );

class _Editor extends StatefulWidget {
  const _Editor({
    required this.halfMinutes,
    required this.players,
    required this.starterIds,
    this.initial,
  });

  final int halfMinutes;
  final List<Map<String, dynamic>> players;
  final Set<String> starterIds;
  final Map<String, dynamic>? initial;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  final _form = GlobalKey<FormState>();
  final _minute = TextEditingController(),
      _extra = TextEditingController(),
      _note = TextEditingController();
  String? _out, _in, _error;
  late final String _id;
  int _period = 1;

  @override
  void initState() {
    super.initState();
    final x = widget.initial;
    _id = x?['id'] as String? ?? const Uuid().v4();
    _out = x?['out_player_id'] as String?;
    _in = x?['in_player_id'] as String?;
    _period = int.tryParse('${x?['period'] ?? 1}') ?? 1;
    _minute.text = '${x?['period_minute'] ?? 0}';
    _extra.text = '${x?['extra_minute'] ?? 0}';
    _note.text = x?['note'] as String? ?? '';
  }

  @override
  void dispose() {
    _minute.dispose();
    _extra.dispose();
    _note.dispose();
    super.dispose();
  }

  String? _number(String? v, int max) {
    final n = int.tryParse(v?.trim() ?? '');
    return n == null || n < 0 || n > max ? 'Da 0 a $max' : null;
  }

  List<DropdownMenuItem<String>> _items(Iterable<Map<String, dynamic>> list) =>
      list
          .map(
            (p) => DropdownMenuItem(
              value: p['player_id'] as String,
              child: Text(
                '${p['shirt_number'] ?? '—'} · ${p['name']}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList();

  List<DropdownMenuItem<String>> get _outChoices => _items(widget.players);

  // Entra: solo chi era inizialmente in panchina.
  List<DropdownMenuItem<String>> get _inChoices => _items(
        widget.players.where(
          (p) =>
              widget.starterIds.isEmpty ||
              !widget.starterIds.contains(p['player_id']) ||
              p['player_id'] == _in,
        ),
      );

  void _save() {
    if (!_form.currentState!.validate()) {
      return;
    }
    if (_in == null || _out == null || _in == _out) {
      setState(() => _error = 'Scegli uscente ed entrante diversi.');
      return;
    }
    if (widget.starterIds.contains(_in) && widget.initial?['in_player_id'] != _in) {
      setState(() => _error = 'Chi entra deve essere in panchina.');
      return;
    }
    final minute = int.parse(_minute.text.trim());
    final extra = int.parse(_extra.text.trim());
    if (extra > 0 && minute != widget.halfMinutes) {
      setState(() => _error = 'Recupero solo al minuto ${widget.halfMinutes} del tempo.');
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'id': _id,
      'out_player_id': _out,
      'in_player_id': _in,
      'period': _period,
      'period_minute': minute,
      'extra_minute': extra,
      'note': _note.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.initial == null ? 'Aggiungi sostituzione' : 'Modifica sostituzione'),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 520,
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _out,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Esce'),
                    items: _outChoices,
                    onChanged: (v) => _out = v,
                    validator: (v) => v == null ? 'Seleziona uscente' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _in,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Entra (dalla panchina)'),
                    items: _inChoices,
                    onChanged: (v) => _in = v,
                    validator: (v) => v == null ? 'Seleziona entrante' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _period,
                    decoration: const InputDecoration(labelText: 'Tempo'),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('Primo tempo')),
                      DropdownMenuItem(value: 2, child: Text('Secondo tempo')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        _period = v;
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _minute,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Minuto nel tempo (0–${widget.halfMinutes})',
                    ),
                    validator: (v) => _number(v, widget.halfMinutes),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _extra,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Minuti extra di recupero'),
                    validator: (v) => _number(v, 30),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Cambio all’intervallo: secondo tempo, minuto 0, extra 0. I secondi non sono richiesti.',
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _note,
                    minLines: 2,
                    maxLines: 4,
                    maxLength: 500,
                    decoration: const InputDecoration(labelText: 'Nota facoltativa'),
                  ),
                  if (_error != null)
                    Text(
                      _error!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: _save,
            child: const Text('Continua al salvataggio'),
          ),
        ],
      );
}