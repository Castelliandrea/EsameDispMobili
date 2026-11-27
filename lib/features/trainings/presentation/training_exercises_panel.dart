import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'exercise_library_dialog.dart';

class TrainingExercisesPanel extends StatefulWidget {
  const TrainingExercisesPanel({
    super.key,
    required this.trainingId,
    required this.onChanged,
  });
  final String trainingId;
  final Future<void> Function() onChanged;
  @override
  State<TrainingExercisesPanel> createState() => _TrainingExercisesPanelState();
}

class _TrainingExercisesPanelState extends State<TrainingExercisesPanel> {
  final _client = Supabase.instance.client;
  bool _loading = true, _busy = false, _canManage = false;
  String? _error;
  int _revision = 0, _total = 0, _ticket = 0;
  num? _window;
  List<Map<String, dynamic>> _items = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _openLibrary() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final added = await showExerciseLibrary(
        context,
        trainingId: widget.trainingId,
        revision: _revision,
      );
      if (added == true && mounted) {
        await _refreshAfterChange();
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _saveToLibrary(Map<String, dynamic> exercise) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final saved = await saveExerciseToLibrary(
        context,
        trainingId: widget.trainingId,
        exerciseId: exercise['id'] as String,
        initialTitle: exercise['title'] as String,
      );
      if (saved == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Modello salvato nella libreria della società'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  void didUpdateWidget(covariant TrainingExercisesPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trainingId != widget.trainingId) {
      _load();
    }
  }

  Future<void> _load() async {
    final ticket = ++_ticket;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await _client.rpc(
        'training_exercises_get',
        params: {'p_training_id': widget.trainingId},
      );
      if (!mounted || ticket != _ticket) {
        return;
      }
      final d = Map<String, dynamic>.from(raw as Map);
      setState(() {
        _items = (d['items'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _revision = (d['revision'] as num).toInt();
        _total = (d['total_minutes'] as num).toInt();
        _window = d['window_minutes'] as num?;
        _canManage = d['can_manage'] == true;
      });
    } catch (e) {
      debugPrint('Esercizi: $e');
      if (mounted && ticket == _ticket) {
        setState(
          () => _error = 'Esercizi non disponibili. Verifica la connessione e l’incarico, poi riprova.',
        );
      }
    } finally {
      if (mounted && ticket == _ticket) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _refreshAfterChange() async {
    await widget.onChanged();
    if (mounted) {
      await _load();
    }
  }

  Future<void> _edit([Map<String, dynamic>? exercise]) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final saved = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ExerciseEditor(
          trainingId: widget.trainingId,
          revision: _revision,
          initial: exercise,
        ),
      );
      if (saved == true && mounted) {
        await _refreshAfterChange();
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _mutate(String rpc, Map<String, dynamic> extra) async {
    if (_busy) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _client.rpc(
        rpc,
        params: {
          'p_training_id': widget.trainingId,
          'p_expected_revision': _revision,
          ...extra,
        },
      );
      if (mounted) {
        await _refreshAfterChange();
      }
    } on PostgrestException catch (e) {
      debugPrint('Modifica esercizi: $e');
      if (mounted) {
        setState(
          () => _error = e.code == 'PT409'
              ? 'Programma cambiato. Premi Ricarica prima di riprovare.'
              : 'Operazione non confermata. Ricarica per verificare.',
        );
      }
    } catch (e) {
      debugPrint('Modifica esercizi: $e');
      if (mounted) {
        setState(
          () =>
              _error = 'Connessione non disponibile. Ricarica per verificare.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _archive(Map<String, dynamic> e) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Rimuovere dalla seduta?'),
        content: Text(
          'L’esercizio “${e['title']}” verrà archiviato, non cancellato fisicamente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Archivia'),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      await _mutate('training_exercise_archive', {'p_exercise_id': e['id']});
    }
  }

  Future<void> _move(int index, int delta) async {
    final ids = _items.map((e) => e['id'] as String).toList();
    final dest = index + delta;
    if (dest < 0 || dest >= ids.length) {
      return;
    }
    final id = ids.removeAt(index);
    ids.insert(dest, id);
    await _mutate('training_exercises_reorder', {'p_ids': ids});
  }

  Widget _field(String label, dynamic raw) {
    final text = raw?.toString().trim() ?? '';
    return text.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text('$label: $text'),
          );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Divider(height: 32),
      Text(
        'Esercizi della seduta',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (_canManage && !_loading)
            FilledButton.icon(
              onPressed: _busy ? null : () => _edit(),
              icon: const Icon(Icons.add),
              label: const Text('Aggiungi esercizio'),
            ),
          if (_canManage && !_loading)
            OutlinedButton.icon(
              onPressed: _busy ? null : _openLibrary,
              icon: const Icon(Icons.menu_book_outlined),
              label: const Text('Dalla libreria'),
            ),
          TextButton.icon(
            onPressed: _busy || _loading ? null : _load,
            icon: const Icon(Icons.refresh),
            label: const Text('Ricarica'),
          ),
        ],
      ),
      if (_loading)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        )
      else ...[
        Text('Esercizi: ${_items.length} · Durata totale: $_total min'),
        if (_window != null)
          Text('Finestra della seduta: ${_window!.toStringAsFixed(0)} min'),
        if (_window != null && _total > _window!)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Attenzione: gli esercizi superano il tempo previsto. Verifica programma e pause.',
            ),
          ),
        if (!_canManage)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Sola lettura: servono permessi di gestione e una seduta programmata con registro aperto.',
            ),
          ),
        if (_items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('Nessun esercizio inserito.'),
          ),
        ..._items.asMap().entries.map((entry) {
          final index = entry.key, e = entry.value;
          return Card(
            key: ValueKey(e['id']),
            child: ExpansionTile(
              leading: CircleAvatar(child: Text('${index + 1}')),
              title: Text(e['title']),
              subtitle: Text(
                '${e['duration_minutes'] ?? 0} min${e['purpose'] == null ? '' : ' · ${e['purpose']}'}',
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _field('Descrizione', e['description']),
                _field('Finalità', e['purpose']),
                _field('Giocatori', e['num_players']),
                _field('Materiali', e['material']),
                _field('Spazio', e['space_required']),
                if (_canManage)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _busy ? null : () => _edit(e),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Modifica'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : () => _saveToLibrary(e),
                        icon: const Icon(Icons.bookmark_add_outlined),
                        label: const Text('Salva in libreria'),
                      ),
                      IconButton(
                        onPressed: _busy || index == 0
                            ? null
                            : () => _move(index, -1),
                        tooltip: 'Sposta prima',
                        icon: const Icon(Icons.arrow_upward),
                      ),
                      IconButton(
                        onPressed: _busy || index == _items.length - 1
                            ? null
                            : () => _move(index, 1),
                        tooltip: 'Sposta dopo',
                        icon: const Icon(Icons.arrow_downward),
                      ),
                      TextButton.icon(
                        onPressed: _busy ? null : () => _archive(e),
                        icon: const Icon(Icons.archive_outlined),
                        label: const Text('Rimuovi dalla seduta'),
                      ),
                    ],
                  ),
              ],
            ),
          );
        }),
      ],
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
    ],
  );
}

class _ExerciseEditor extends StatefulWidget {
  const _ExerciseEditor({
    required this.trainingId,
    required this.revision,
    this.initial,
  });
  final String trainingId;
  final int revision;
  final Map<String, dynamic>? initial;
  @override
  State<_ExerciseEditor> createState() => _ExerciseEditorState();
}

class _ExerciseEditorState extends State<_ExerciseEditor> {
  final _form = GlobalKey<FormState>();
  final _request = const Uuid().v4();
  final _title = TextEditingController(),
      _description = TextEditingController(),
      _purpose = TextEditingController(),
      _duration = TextEditingController(),
      _players = TextEditingController(),
      _material = TextEditingController(),
      _space = TextEditingController();
  bool _saving = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    final e = widget.initial;
    _title.text = e?['title'] ?? '';
    _description.text = e?['description'] ?? '';
    _purpose.text = e?['purpose'] ?? '';
    _duration.text = e?['duration_minutes']?.toString() ?? '15';
    _players.text = e?['num_players']?.toString() ?? '';
    _material.text = e?['material'] ?? '';
    _space.text = e?['space_required'] ?? '';
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _description,
      _purpose,
      _duration,
      _players,
      _material,
      _space,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.rpc(
        'training_exercise_save',
        params: {
          'p_training_id': widget.trainingId,
          'p_exercise_id': widget.initial?['id'],
          'p_request_id': _request,
          'p_expected_revision': widget.revision,
          'p_data': {
            'title': _title.text.trim(),
            'description': _description.text.trim(),
            'purpose': _purpose.text.trim(),
            'duration_minutes': int.parse(_duration.text.trim()),
            'num_players': int.tryParse(_players.text.trim()),
            'material': _material.text.trim(),
            'space_required': _space.text.trim(),
          },
        },
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } on PostgrestException catch (e) {
      debugPrint('Salvataggio esercizio: $e');
      if (mounted) {
        setState(
          () => _error = e.code == 'PT409'
              ? 'Programma modificato da un altro operatore. Chiudi e ricarica gli esercizi.'
              : e.code == '22023'
              ? e.message
              : 'Salvataggio non confermato. Verifica permessi e connessione.',
        );
      }
    } catch (e) {
      debugPrint('Salvataggio esercizio: $e');
      if (mounted) {
        setState(
          () => _error = 'Salvataggio non confermato. Ricarica prima di ricreare l’esercizio.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: Text(
        widget.initial == null ? 'Nuovo esercizio' : 'Modifica esercizio',
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 600,
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _title,
                  enabled: !_saving,
                  maxLength: 120,
                  decoration: const InputDecoration(labelText: 'Titolo'),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Campo obbligatorio'
                      : null,
                ),
                TextFormField(
                  controller: _duration,
                  enabled: !_saving,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Durata in minuti',
                  ),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    return n == null || n < 1 || n > 480
                        ? 'Da 1 a 480 minuti'
                        : null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _players,
                  enabled: !_saving,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Numero giocatori (facoltativo)',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return null;
                    }
                    final n = int.tryParse(v.trim());
                    return n == null || n < 1 || n > 100 ? 'Da 1 a 100' : null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _purpose,
                  enabled: !_saving,
                  maxLength: 1000,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Finalità'),
                ),
                TextFormField(
                  controller: _description,
                  enabled: !_saving,
                  maxLength: 5000,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'Descrizione e organizzazione',
                  ),
                ),
                TextFormField(
                  controller: _material,
                  enabled: !_saving,
                  maxLength: 1000,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Materiali'),
                ),
                TextFormField(
                  controller: _space,
                  enabled: !_saving,
                  maxLength: 500,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Spazio necessario',
                  ),
                ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Salvataggio…' : 'Salva esercizio'),
        ),
      ],
    ),
  );
}
