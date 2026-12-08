import 'package:flutter/material.dart';

import '../data/training_sessions_repository.dart';
import 'training_session_editor.dart';
import 'training_exercises_panel.dart';
import 'training_attendance_panel.dart';

class TrainingSessionsPage extends StatefulWidget {
  const TrainingSessionsPage({super.key, required this.seasonId});
  final String seasonId;
  @override
  State<TrainingSessionsPage> createState() => _TrainingSessionsPageState();
}

class _TrainingSessionsPageState extends State<TrainingSessionsPage> {
  final _repo = TrainingSessionsRepository();
  late DateTime _from, _to;
  bool _loading = true, _canManage = false, _hasMore = false;
  String? _error, _selected;
  String _status = '';
  List<Map<String, dynamic>> _items = [];
  int _request = 0;
  @override
  void initState() {
    super.initState();
    final now = DateUtils.dateOnly(DateTime.now());
    _from = now.subtract(const Duration(days: 30));
    _to = now.add(const Duration(days: 90));
    _load();
  }

  @override
  void didUpdateWidget(covariant TrainingSessionsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seasonId != widget.seasonId) {
      _selected = null;
      _load();
    }
  }

  Future<void> _load() async {
    final ticket = ++_request;
    setState(() {
      _loading = true;
      _error = null;
      _canManage = false;
    });
    try {
      final d = await _repo.list(widget.seasonId, _from, _to);
      if (!mounted || ticket != _request) {
        return;
      }
      setState(() {
        _items = (d['items'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _canManage = d['can_manage'] == true;
        _hasMore = d['has_more'] == true;
        if (!_items.any((e) => e['id'] == _selected)) {
          _selected = null;
        }
      });
    } catch (e) {
      debugPrint('Elenco allenamenti: $e');
      if (mounted && ticket == _request) {
        setState(
          () => _error = 'Allenamenti non disponibili. Verifica la connessione e l’incarico, poi riprova.',
        );
      }
    } finally {
      if (mounted && ticket == _request) {
        setState(() => _loading = false);
      }
    }
  }

  Future<bool> _mayLeave() async {
    if (!trainingDraftDirty.value) {
      return true;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Scartare le presenze non salvate?'),
        content: const Text(
          'Hai modificato il registro presenze senza salvare la bozza.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Resta qui'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Scarta'),
          ),
        ],
      ),
    );
    if (discard == true) {
      trainingDraftDirty.value = false;
    }
    return discard == true;
  }

  Future<void> _refreshQuiet() async {
    if (_loading) {
      return;
    }
    final ticket = ++_request;
    try {
      final d = await _repo.list(widget.seasonId, _from, _to);
      if (!mounted || ticket != _request) {
        return;
      }
      setState(() {
        _items = (d['items'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _canManage = d['can_manage'] == true;
        _hasMore = d['has_more'] == true;
        if (!_items.any((e) => e['id'] == _selected)) {
          _selected = null;
        }
      });
    } catch (e) {
      debugPrint('Aggiornamento elenco allenamenti: $e');
    }
  }

  Future<void> _create() async {
    final saved = await showTrainingEditor(context, seasonId: widget.seasonId);
    if (saved == true && mounted) {
      await _load();
    }
  }

  Future<void> _period() async {
    if (!await _mayLeave() || !mounted) {
      return;
    }
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (range == null || !mounted) {
      return;
    }
    if (range.end.difference(range.start).inDays > 366) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Scegli un intervallo di massimo 367 giorni inclusi.'),
        ),
      );
      return;
    }
    setState(() {
      _from = range.start;
      _to = range.end;
      _selected = null;
    });
    await _load();
  }

  Future<void> _open(Map<String, dynamic> item, bool wide) async {
    if (wide && _selected == item['id']) {
      return;
    }
    if (!await _mayLeave() || !mounted) {
      return;
    }
    if (wide) {
      setState(() => _selected = item['id'] as String);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ValueListenableBuilder<bool>(
          valueListenable: trainingDraftDirty,
          builder: (context, dirty, child) => PopScope(
            canPop: !dirty,
            onPopInvokedWithResult: (didPop, result) async {
              if (didPop) {
                return;
              }
              if (await _mayLeave() && context.mounted) {
                Navigator.of(context).pop();
              }
            },
            child: child!,
          ),
          child: Scaffold(
            appBar: AppBar(title: const Text('Dettaglio allenamento')),
            body: SafeArea(
              child: TrainingSessionDetail(
                id: item['id'] as String,
                onChanged: _refreshQuiet,
              ),
            ),
          ),
        ),
      ),
    );
    if (mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items
        .where((e) => _status.isEmpty || e['session_status'] == _status)
        .toList();
    final selectedVisible = items.any((e) => e['id'] == _selected);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Allenamenti'),
        actions: [
          IconButton(
            onPressed: _loading
                ? null
                : () async {
                    if (await _mayLeave()) {
                      await _load();
                    }
                  },
            tooltip: 'Ricarica',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: _canManage && !_loading
          ? FloatingActionButton.extended(
              onPressed: _create,
              icon: const Icon(Icons.add),
              label: const Text('Nuova seduta'),
            )
          : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: _loading ? null : _period,
                    icon: const Icon(Icons.date_range),
                    label: Text(
                      '${trainingDateLabel(trainingDate(_from))} — ${trainingDateLabel(trainingDate(_to))}',
                    ),
                  ),
                  SizedBox(
                    width: 210,
                    child: DropdownButtonFormField<String>(
                      initialValue: _status,
                      decoration: const InputDecoration(labelText: 'Stato'),
                      items: const [
                        DropdownMenuItem(value: '', child: Text('Tutti')),
                        DropdownMenuItem(
                          value: 'scheduled',
                          child: Text('Programmati'),
                        ),
                        DropdownMenuItem(
                          value: 'completed',
                          child: Text('Svolti'),
                        ),
                        DropdownMenuItem(
                          value: 'cancelled',
                          child: Text('Annullati'),
                        ),
                      ],
                      onChanged: (v) => setState(() => _status = v ?? ''),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_hasMore)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Mostrate le prime 200 sedute del periodo: restringi le date. Il filtro stato agisce sulle sedute caricate.',
                  ),
                ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!),
                            TextButton(
                              onPressed: _load,
                              child: const Text('Riprova'),
                            ),
                          ],
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, c) {
                          final wide = c.maxWidth >= 1000;
                          final list = items.isEmpty
                              ? const Center(
                                  child: Text(
                                    'Nessun allenamento nel periodo e nello stato selezionati.',
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.only(bottom: 100),
                                  itemCount: items.length,
                                  itemBuilder: (context, i) {
                                    final t = items[i];
                                    return Card(
                                      child: ListTile(
                                        selected: t['id'] == _selected,
                                        title: Text(
                                          t['title'] ?? 'Allenamento',
                                        ),
                                        subtitle: Text(
                                          '${trainingDateLabel(t['training_date'])} · ${trainingTimeLabel(t['start_time'])}\n${trainingStatusLabel(t['session_status'])}',
                                        ),
                                        isThreeLine: true,
                                        trailing: const Icon(
                                          Icons.chevron_right,
                                        ),
                                        onTap: () => _open(t, wide),
                                      ),
                                    );
                                  },
                                );
                          if (!wide) {
                            return list;
                          }
                          return Row(
                            children: [
                              SizedBox(width: 340, child: list),
                              const SizedBox(width: 20),
                              Expanded(
                                child: !selectedVisible
                                    ? const Center(
                                        child: Text(
                                          'Seleziona una seduta per vedere i dettagli.',
                                        ),
                                      )
                                    : TrainingSessionDetail(
                                        key: ValueKey(_selected),
                                        id: _selected!,
                                        onChanged: _refreshQuiet,
                                      ),
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TrainingSessionDetail extends StatefulWidget {
  const TrainingSessionDetail({
    super.key,
    required this.id,
    required this.onChanged,
  });
  final String id;
  final Future<void> Function() onChanged;
  @override
  State<TrainingSessionDetail> createState() => _TrainingSessionDetailState();
}

class _TrainingSessionDetailState extends State<TrainingSessionDetail> {
  final _repo = TrainingSessionsRepository();
  bool _loading = true, _canManage = false;
  String? _error;
  Map<String, dynamic>? _item;
  int _ticket = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant TrainingSessionDetail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _item = null;
      _load();
    }
  }

  Future<void> _load() async {
    final ticket = ++_ticket;
    setState(() {
      _loading = _item == null;
      _error = null;
    });
    try {
      final d = await _repo.get(widget.id);
      if (mounted && ticket == _ticket) {
        setState(() {
          _item = Map<String, dynamic>.from(d['item'] as Map);
          _canManage = d['can_manage'] == true;
        });
      }
    } catch (e) {
      debugPrint('Dettaglio seduta: $e');
      if (mounted && ticket == _ticket) {
        setState(() => _error = 'Dettaglio non disponibile.');
      }
    } finally {
      if (mounted && ticket == _ticket) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _edit() async {
    final t = _item;
    if (t == null) {
      return;
    }
    final saved = await showTrainingEditor(
      context,
      seasonId: t['season_id'] as String,
      initial: t,
    );
    if (saved == true && mounted) {
      await _load();
      if (mounted) {
        await widget.onChanged();
      }
    }
  }

  Widget _field(String label, dynamic raw) {
    final s = raw?.toString().trim() ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          SelectableText(s.isEmpty ? '—' : s),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_item == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error ?? 'Dettaglio non disponibile'),
            TextButton(onPressed: _load, child: const Text('Riprova')),
          ],
        ),
      );
    }
    final t = _item!;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t['title'] ?? 'Allenamento',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          if (_canManage)
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: _edit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Modifica seduta'),
              ),
            ),
          const SizedBox(height: 16),
          _field('Data', trainingDateLabel(t['training_date'])),
          _field(
            'Orario',
            '${trainingTimeLabel(t['start_time'])} — ${trainingTimeLabel(t['end_time'])}',
          ),
          _field('Stato', trainingStatusLabel(t['session_status'])),
          _field('Luogo', t['location']),
          _field('Obiettivo', t['objective']),
          _field('Note interne staff', t['notes']),
          TrainingExercisesPanel(
            key: ValueKey('exercises_${t['id']}'),
            trainingId: t['id'] as String,
            onChanged: _load,
          ),
          TrainingAttendancePanel(
            key: ValueKey('attendance_${t['id']}'),
            trainingId: t['id'] as String,
            onChanged: _load,
          ),
          const Divider(),
          Text(
            t['attendance_finalized_at'] == null
                ? 'Registro presenze non chiuso.'
                : 'Registro presenze chiuso: modifica bloccata.',
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
