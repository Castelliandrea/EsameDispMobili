import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'tactical_pitch.dart';

class TacticalFormationsPage extends StatefulWidget {
  const TacticalFormationsPage({super.key, required this.seasonId});
  final String seasonId;
  @override
  State<TacticalFormationsPage> createState() => _TacticalFormationsPageState();
}

class _TacticalFormationsPageState extends State<TacticalFormationsPage> {
  List<Map<String, dynamic>> _items = [];
  String? _selected, _error;
  bool _loading = true, _canCreate = false;
  int _ticket = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant TacticalFormationsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seasonId != widget.seasonId) {
      _selected = null;
      _load();
    }
  }

  Map<String, dynamic>? get _current {
    for (final f in _items) {
      if (f['id'] == _selected) {
        return f;
      }
    }
    return null;
  }

  Future<void> _load() async {
    final ticket = ++_ticket;

    setState(() {
      _loading = true;
      _error = null;
      _canCreate = false;
    });

    try {
      final raw = await Supabase.instance.client.rpc(
        'tactical_formations_list',
        params: {'p_season_id': widget.seasonId},
      );

      if (!mounted || ticket != _ticket) {
        return;
      }

      final data = Map<String, dynamic>.from(raw as Map);

      final items = (data['items'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();

      setState(() {
        _items = items;
        _canCreate = data['can_create'] == true;

        final selectionExists = _items.any(
          (formation) => formation['id'] == _selected,
        );

        if (!selectionExists) {
          _selected = null;

          // Preferisce il 4-3-3 predefinito quando disponibile.
          for (final formation in _items) {
            if (formation['name'] == '4-3-3' &&
                formation['is_system'] == true) {
              _selected = formation['id'] as String;
              break;
            }
          }

          // Altrimenti seleziona il primo modulo disponibile.
          if (_selected == null && _items.isNotEmpty) {
            _selected = _items.first['id'] as String;
          }
        }
      });
    } catch (error) {
      debugPrint('Caricamento moduli: $error');

      if (mounted && ticket == _ticket) {
        setState(() {
          _error =
              'Catalogo moduli non disponibile. '
              'Verifica la connessione e l’incarico, poi riprova.';
        });
      }
    } finally {
      if (mounted && ticket == _ticket) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _create() async {
    final source = _current;
    if (source == null) {
      return;
    }
    final id = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) =>
            _FormationEditor(seasonId: widget.seasonId, source: source),
      ),
    );
    if (id != null && mounted) {
      _selected = id;
      await _load();
    }
  }

  Widget _preview(Map<String, dynamic> f) => SingleChildScrollView(
    padding: const EdgeInsets.only(bottom: 100),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(f['name'], style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              '${f['is_system'] == true ? 'Predefinito' : 'Della società'} · ${(f['positions'] as List).length} posizioni',
            ),
            if ((f['description']?.toString() ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(f['description']),
              ),
            const SizedBox(height: 12),
            TacticalPitch(
              positions: (f['positions'] as List)
                  .map((e) => Map<String, dynamic>.from(e as Map))
                  .toList(),
            ),
            const SizedBox(height: 8),
            const Text(
              'Portiere in basso · direzione di attacco verso l’alto. I giocatori si assegnano dalla formazione di ogni partita.',
            ),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Moduli tattici'),
      actions: [
        IconButton(
          onPressed: _loading ? null : _load,
          tooltip: 'Ricarica',
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    floatingActionButton: _canCreate && _current != null && !_loading
        ? FloatingActionButton.extended(
            onPressed: _create,
            icon: const Icon(Icons.copy_outlined),
            label: const Text('Crea copia personalizzata'),
          )
        : null,
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!),
                    TextButton(onPressed: _load, child: const Text('Riprova')),
                  ],
                ),
              )
            : _items.isEmpty
            ? const Center(child: Text('Nessun modulo disponibile.'))
            : LayoutBuilder(
                builder: (context, c) {
                  final current = _current;
                  if (c.maxWidth >= 1000) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 280,
                          child: ListView.builder(
                            itemCount: _items.length,
                            itemBuilder: (context, i) {
                              final f = _items[i];
                              return ListTile(
                                selected: f['id'] == _selected,
                                title: Text(f['name']),
                                subtitle: Text(
                                  f['is_system'] == true
                                      ? 'Predefinito'
                                      : 'Della società',
                                ),
                                onTap: () =>
                                    setState(() => _selected = f['id']),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: current == null
                              ? const SizedBox.shrink()
                              : _preview(current),
                        ),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      DropdownButtonFormField<String>(
                        key: ValueKey(_selected),
                        initialValue: _selected,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Modulo'),
                        items: _items
                            .map(
                              (f) => DropdownMenuItem(
                                value: f['id'] as String,
                                child: Text(f['name']),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _selected = v),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: current == null
                            ? const SizedBox.shrink()
                            : _preview(current),
                      ),
                    ],
                  );
                },
              ),
      ),
    ),
  );
}

class _FormationEditor extends StatefulWidget {
  const _FormationEditor({required this.seasonId, required this.source});
  final String seasonId;
  final Map<String, dynamic> source;
  @override
  State<_FormationEditor> createState() => _FormationEditorState();
}

class _FormationEditorState extends State<_FormationEditor> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _description = TextEditingController();
  final _request = const Uuid().v4();
  late List<Map<String, dynamic>> _positions;
  bool _saving = false, _dirty = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _name.text = '${widget.source['name']} personale';
    _description.text = widget.source['description'] ?? '';
    _positions = (widget.source['positions'] as List).map((raw) {
      final p = Map<String, dynamic>.from(raw as Map);
      return <String, dynamic>{
        'code': p['code'],
        'label': p['label'],
        'x_percent': p['x_percent'],
        'y_percent': p['y_percent'],
        'is_goalkeeper': p['is_goalkeeper'] == true,
      };
    }).toList();
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _exit() async {
    if (_saving) {
      return;
    }
    if (_dirty) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Scartare la copia?'),
          content: const Text(
            'Le modifiche non salvate al modulo andranno perse.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Annulla'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Esci'),
            ),
          ],
        ),
      );
      if (yes != true || !mounted) {
        return;
      }
    }
    if (mounted) {
      setState(() => _dirty = false);
      Navigator.pop(context);
    }
  }

  Future<void> _editSlot(int i) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) =>
          _SlotEditor(initial: _positions[i], canDelete: _positions.length > 5),
    );
    if (result == null || !mounted) {
      return;
    }
    setState(() {
      if (result['delete'] == true) {
        _positions.removeAt(i);
      } else {
        if (result['is_goalkeeper'] == true) {
          for (final p in _positions) {
            p['is_goalkeeper'] = false;
          }
        }
        _positions[i] = result;
      }
      _dirty = true;
    });
  }

  void _addSlot() {
    var n = 1;
    while (_positions.any((p) => p['code'] == 'P$n')) {
      n++;
    }
    setState(() {
      _positions.add({
        'code': 'P$n',
        'label': 'Posizione $n',
        'x_percent': 50.0,
        'y_percent': 50.0,
        'is_goalkeeper': false,
      });
      _dirty = true;
    });
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) {
      return;
    }
    if (_positions.where((p) => p['is_goalkeeper'] == true).length != 1) {
      setState(
        () => _error = 'Deve esserci esattamente un portiere. Tocca una posizione per modificarla.',
      );
      return;
    }
    final codes = _positions
        .map((p) => p['code'].toString().trim().toUpperCase())
        .toSet();
    if (codes.length != _positions.length) {
      setState(
        () => _error = 'I codici delle posizioni devono essere diversi.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final id = await Supabase.instance.client.rpc(
        'tactical_formation_create',
        params: {
          'p_season_id': widget.seasonId,
          'p_request_id': _request,
          'p_name': _name.text.trim(),
          'p_description': _description.text.trim(),
          'p_positions': _positions,
        },
      );
      if (mounted) {
        setState(() {
          _saving = false;
          _dirty = false;
        });
        Navigator.pop(context, id as String);
      }
    } on PostgrestException catch (e) {
      debugPrint('Salvataggio modulo: $e');
      if (mounted) {
        setState(
          () => _error = e.code == '22023'
              ? e.message
              : 'Salvataggio non confermato. Verifica catalogo e permessi.',
        );
      }
    } catch (e) {
      debugPrint('Salvataggio modulo: $e');
      if (mounted) {
        setState(
          () => _error = 'Connessione non disponibile. Controlla il catalogo prima di creare una nuova copia.',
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
    canPop: !_saving && !_dirty,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop && !_saving) {
        _exit();
      }
    },
    child: Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: _saving ? null : _exit,
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Nuovo modulo personalizzato'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _name,
                      enabled: !_saving,
                      maxLength: 80,
                      decoration: const InputDecoration(
                        labelText: 'Nome del nuovo modulo',
                      ),
                      onChanged: (_) => _dirty = true,
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Campo obbligatorio'
                          : null,
                    ),
                    TextFormField(
                      controller: _description,
                      enabled: !_saving,
                      maxLength: 2000,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Descrizione',
                      ),
                      onChanged: (_) => _dirty = true,
                    ),
                    const Text(
                      'Trascina le posizioni. Tocca una posizione per modificarne codice, etichetta e coordinate. Portiere in giallo.',
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: TacticalPitch(
                          positions: _positions,
                          onTap: _saving ? null : _editSlot,
                          onMove: _saving
                              ? null
                              : (i, x, y) => setState(() {
                                  _positions[i]['x_percent'] = x;
                                  _positions[i]['y_percent'] = y;
                                  _dirty = true;
                                }),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Posizioni: ${_positions.length} · Portieri: ${_positions.where((p) => p['is_goalkeeper'] == true).length}',
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _saving || _positions.length >= 11
                              ? null
                              : _addSlot,
                          icon: const Icon(Icons.add),
                          label: const Text('Aggiungi posizione'),
                        ),
                        FilledButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: const Icon(Icons.save_outlined),
                          label: Text(
                            _saving ? 'Salvataggio…' : 'Salva nuovo modulo',
                          ),
                        ),
                      ],
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _SlotEditor extends StatefulWidget {
  const _SlotEditor({required this.initial, required this.canDelete});
  final Map<String, dynamic> initial;
  final bool canDelete;
  @override
  State<_SlotEditor> createState() => _SlotEditorState();
}

class _SlotEditorState extends State<_SlotEditor> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController(),
      _label = TextEditingController(),
      _x = TextEditingController(),
      _y = TextEditingController();
  late bool _keeper;
  @override
  void initState() {
    super.initState();
    _code.text = widget.initial['code'];
    _label.text = widget.initial['label'];
    _x.text = (widget.initial['x_percent'] as num).toStringAsFixed(2);
    _y.text = (widget.initial['y_percent'] as num).toStringAsFixed(2);
    _keeper = widget.initial['is_goalkeeper'] == true;
  }

  @override
  void dispose() {
    _code.dispose();
    _label.dispose();
    _x.dispose();
    _y.dispose();
    super.dispose();
  }

  String? _coordinate(String? v) {
    final n = double.tryParse((v ?? '').replaceAll(',', '.'));
    return n == null || !n.isFinite || n < 0 || n > 100
        ? 'Valore da 0 a 100'
        : null;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Posizione sul campo'),
    content: SingleChildScrollView(
      child: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _code,
                maxLength: 15,
                decoration: const InputDecoration(labelText: 'Codice, es. DCS'),
                validator: (v) =>
                    RegExp(r'^[A-Z0-9_]{2,15}$')
                        .hasMatch((v ?? '').trim().toUpperCase())
                    ? null
                    : 'Da 2 a 15 lettere, numeri o underscore',
              ),
              TextFormField(
                controller: _label,
                maxLength: 50,
                decoration: const InputDecoration(labelText: 'Etichetta'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Campo obbligatorio' : null,
              ),
              TextFormField(
                controller: _x,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'X: 0 sinistra, 100 destra',
                ),
                validator: _coordinate,
              ),
              TextFormField(
                controller: _y,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Y: 0 difesa, 100 attacco',
                ),
                validator: _coordinate,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Posizione del portiere'),
                value: _keeper,
                onChanged: (v) => setState(() => _keeper = v),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      if (widget.canDelete)
        TextButton(
          onPressed: () =>
              Navigator.pop(context, <String, dynamic>{'delete': true}),
          child: const Text('Rimuovi posizione'),
        ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annulla'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, <String, dynamic>{
              'code': _code.text.trim().toUpperCase(),
              'label': _label.text.trim(),
              'x_percent': double.parse(_x.text.replaceAll(',', '.')),
              'y_percent': double.parse(_y.text.replaceAll(',', '.')),
              'is_goalkeeper': _keeper,
            });
          }
        },
        child: const Text('Applica'),
      ),
    ],
  );
}
