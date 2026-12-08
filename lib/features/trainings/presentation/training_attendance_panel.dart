import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _attendanceStates = <String, String>{
  'pending': 'Da registrare',
  'present': 'Presente',
  'late': 'In ritardo',
  'absent': 'Assente',
  'excused': 'Giustificato',
  'injured': 'Infortunato',
};
final trainingDraftDirty = ValueNotifier<bool>(false);

class TrainingAttendancePanel extends StatefulWidget {
  const TrainingAttendancePanel({
    super.key,
    required this.trainingId,
    required this.onChanged,
  });
  final String trainingId;
  final Future<void> Function() onChanged;
  @override
  State<TrainingAttendancePanel> createState() =>
      _TrainingAttendancePanelState();
}

class _TrainingAttendancePanelState extends State<TrainingAttendancePanel> {
  final _client = Supabase.instance.client;
  bool _loading = true,
      _busy = false,
      _initialized = false,
      _canInitialize = false,
      _canSave = false,
      _dirty = false,
      _finalized = false,
      _canFinalize = false,
      _canReopen = false;
  String? _error;
  int _revision = 0, _eligible = 0, _ticket = 0;
  List<Map<String, dynamic>> _items = [], _history = [];
  List<String> _issues = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    if (trainingDraftDirty.value != _dirty) {
      trainingDraftDirty.value = _dirty;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      trainingDraftDirty.value = false;
    });
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant TrainingAttendancePanel oldWidget) {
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
        'training_attendance_get',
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
        _history = (d['history'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _initialized = d['initialized'] == true;
        _canInitialize = d['can_initialize'] == true;
        _canSave = d['can_save'] == true;
        _finalized = d['finalized'] == true;
        _canFinalize = d['can_finalize'] == true;
        _canReopen = d['can_reopen'] == true;
        _issues = (d['close_issues'] as List).map((e) => e.toString()).toList();
        _revision = (d['revision'] as num).toInt();
        _eligible = (d['eligible_count'] as num).toInt();
        _dirty = false;
      });
    } catch (e) {
      debugPrint('Registro: $e');
      if (mounted && ticket == _ticket) {
        setState(
          () => _error = 'Registro non disponibile. Verifica la connessione e l’incarico, poi riprova.',
        );
      }
    } finally {
      if (mounted && ticket == _ticket) {
        setState(() => _loading = false);
      }
    }
  }

  Future<bool> _confirm(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Annulla'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Conferma'),
            ),
          ],
        ),
      ) ==
      true;
  Future<void> _reload() async {
    if (_dirty &&
        !await _confirm(
          'Scartare le modifiche?',
          'Le presenze non ancora salvate andranno perse.',
        )) {
      return;
    }
    if (mounted) {
      await _load();
    }
  }

  Future<void> _initialize() async {
    if (!await _confirm(
      'Preparare il registro?',
      'Verranno fissati i giocatori previsti alla data della seduta. Nessuno sarà segnato presente automaticamente. La data verrà bloccata.',
    )) {
      return;
    }
    if (mounted) {
      await _mutate('training_attendance_initialize', {});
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
        params: {'p_training_id': widget.trainingId, ...extra},
      );
      if (mounted) {
        setState(() => _dirty = false);
        await widget.onChanged();
        if (mounted) {
          await _load();
        }
      }
    } on PostgrestException catch (e) {
      debugPrint('Registro modifica: $e');
      if (mounted) {
        setState(
          () => _error = e.code == 'PT409'
              ? 'Registro cambiato da un altro operatore. Ricarica prima di riprovare.'
              : e.code == '22023'
              ? e.message
              : 'Operazione non confermata. Verifica incarico e connessione.',
        );
      }
    } catch (e) {
      debugPrint('Registro modifica: $e');
      if (mounted) {
        setState(
          () => _error = 'Connessione non disponibile. Ricarica per verificare prima di riprovare.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _save() async {
    if (_items.any(
      (e) =>
          e['status'] == 'pending' &&
          (e['reason']?.toString().trim() ?? '').isNotEmpty,
    )) {
      setState(
        () => _error =
            'Scegli uno stato per le motivazioni compilate, oppure rimuovile.',
      );
      return;
    }
    await _mutate('training_attendance_save', {
      'p_expected_revision': _revision,
      'p_entries': _items
          .map(
            (e) => {
              'participant_id': e['participant_id'],
              'status': e['status'],
              'reason': e['reason']?.toString().trim(),
            },
          )
          .toList(),
    });
  }

  Future<void> _finalize() async {
    if (_dirty) {
      setState(() => _error = 'Salva la bozza prima della chiusura.');
      return;
    }
    if (!await _confirm(
      'Chiudere il registro?',
      'Le presenze salvate verranno fotografate e contribuiranno ai KPI della rosa. Eventuali correzioni richiederanno una riapertura motivata.',
    )) {
      return;
    }
    if (mounted) {
      await _mutate('training_attendance_finalize', {
        'p_expected_revision': _revision,
      });
    }
  }

  Future<void> _reopen() async {
    final reason = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _ReopenReasonDialog(),
    );
    if (reason != null && mounted) {
      await _mutate('training_attendance_reopen', {
        'p_expected_revision': _revision,
        'p_reason': reason,
      });
    }
  }

  String _when(dynamic raw) {
    final d = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
    if (d == null) {
      return '—';
    }
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final done = _items.where((e) => e['status'] != 'pending').length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 32),
        Text(
          _finalized
              ? 'Registro presenze — chiuso'
              : 'Registro presenze — bozza',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (!_loading && _canInitialize)
              FilledButton.icon(
                onPressed: _busy ? null : _initialize,
                icon: const Icon(Icons.group_add_outlined),
                label: const Text('Prepara registro'),
              ),
            if (!_loading && _canSave)
              FilledButton.icon(
                onPressed: _busy || !_dirty ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(_busy ? 'Operazione in corso…' : 'Salva bozza'),
              ),
            if (!_loading && _canFinalize)
              FilledButton.icon(
                onPressed: _busy || _dirty ? null : _finalize,
                icon: const Icon(Icons.lock_outline),
                label: const Text('Chiudi registro'),
              ),
            if (!_loading && _canReopen)
              OutlinedButton.icon(
                onPressed: _busy ? null : _reopen,
                icon: const Icon(Icons.lock_open_outlined),
                label: const Text('Riapri con motivazione'),
              ),
            TextButton.icon(
              onPressed: _busy || _loading ? null : _reload,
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
        else if (!_initialized)
          Text(
            'Registro non preparato. Giocatori compatibili alla data: $_eligible.',
          )
        else ...[
          Text(
            'Registrati: $done / ${_items.length} · Da registrare: ${_items.length - done}',
          ),
          if (_dirty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Modifiche non salvate: salva prima di cambiare seduta, pannello o pagina.',
              ),
            ),
          if (_finalized)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Presenze bloccate. Questa chiusura contribuisce ai KPI se la seduta è Svolta.',
              ),
            ),
          if (!_finalized && !_canSave)
            const Text(
              'Sola lettura: verifica incarico, inizio e stato della seduta.',
            ),
          if (!_finalized && _issues.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Prima di chiudere il registro:',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    ..._issues.map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('• $s'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ..._items.map(
            (p) => Card(
              key: ValueKey(p['participant_id']),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      p['name'],
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      key: ValueKey(
                        '${p['participant_id']}_${p['status']}_$_revision',
                      ),
                      initialValue: _attendanceStates.containsKey(p['status'])
                          ? p['status']
                          : 'pending',
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Presenza'),
                      items: _attendanceStates.entries
                          .map(
                            (e) => DropdownMenuItem(
                              value: e.key,
                              child: Text(e.value),
                            ),
                          )
                          .toList(),
                      onChanged: !_canSave || _busy
                          ? null
                          : (v) {
                              if (v != null) {
                                setState(() {
                                  p['status'] = v;
                                  _dirty = true;
                                });
                              }
                            },
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: ValueKey('reason_${p['participant_id']}_$_revision'),
                      initialValue: p['reason'] ?? '',
                      enabled: _canSave && !_busy,
                      maxLength: 500,
                      minLines: 1,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Motivazione facoltativa',
                        hintText: 'Non inserire diagnosi o dettagli sanitari',
                      ),
                      onChanged: (v) {
                        p['reason'] = v;
                        if (!_dirty) {
                          setState(() => _dirty = true);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (!_loading && _history.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Ultime chiusure',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          ..._history.map(
            (h) => Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Chiuso: ${_when(h['closed_at'])} · ${h['participant_count']} giocatori${h['reopened_at'] == null ? '' : '\nRiaperto: ${_when(h['reopened_at'])}\nMotivo: ${h['reopen_reason']}'}',
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        const Text(
          'Solo le chiusure attive delle sedute svolte contribuiscono alla percentuale. Una riapertura esclude temporaneamente la seduta dai KPI. Ricarica la rosa per vedere i valori aggiornati.',
        ),
      ],
    );
  }
}

class _ReopenReasonDialog extends StatefulWidget {
  const _ReopenReasonDialog();
  @override
  State<_ReopenReasonDialog> createState() => _ReopenReasonDialogState();
}

class _ReopenReasonDialogState extends State<_ReopenReasonDialog> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Riapri il registro'),
    content: SingleChildScrollView(
      child: SizedBox(
        width: 500,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'La chiusura precedente rimarrà nello storico. La seduta sarà esclusa dai KPI finché non la chiuderai nuovamente. Inserisci una motivazione operativa, senza diagnosi o dettagli sensibili.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _reason,
                minLines: 3,
                maxLines: 5,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Motivazione della riapertura',
                ),
                validator: (v) => v == null || v.trim().length < 10
                    ? 'Scrivi almeno 10 caratteri'
                    : null,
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
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, _reason.text.trim());
          }
        },
        child: const Text('Conferma riapertura'),
      ),
    ],
  );
}
