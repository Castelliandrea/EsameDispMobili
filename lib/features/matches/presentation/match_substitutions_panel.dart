import 'match_edit_guard.dart';
import 'match_error_box.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'match_substitution_editor.dart';

class MatchSubstitutionsPanel extends StatefulWidget {
  const MatchSubstitutionsPanel({
    super.key,
    required this.matchId,
    required this.onChanged,
  });
  final String matchId;
  final Future<void> Function() onChanged;
  @override
  State<MatchSubstitutionsPanel> createState() => _PanelState();
}

class _PanelState extends State<MatchSubstitutionsPanel> {
  final _client = Supabase.instance.client;
  bool _loading = true, _busy = false, _canManage = false, _initialized = false;
  int _revision = 0, _gameRevision = 0, _half = 45, _ticket = 0;
  String? _error;
  List<Map<String, dynamic>> _players = [], _items = [], _history = [];
  Set<String> _starters={};
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant MatchSubstitutionsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.matchId != widget.matchId) {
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
      final d = Map<String, dynamic>.from(
        await matchGuardedRpc(
          _client,
          context,
          this,
          'match_substitutions_get_v2',
          params: {'p_match_id': widget.matchId},
        ) as Map,
      );
      if (!mounted || ticket != _ticket) {
        return;
      }
      setState(() {
        _revision = (d['revision'] as num).toInt();
        _gameRevision = (d['game_revision'] as num).toInt();
        _half = (d['half_minutes'] as num).toInt();
        _canManage = d['can_manage'] == true;
        _initialized = d['initialized'] == true;
        _starters=((d['starters'] as List?)??[]).map((x)=>(x as Map)['player_id'].toString()).toSet();
        _players = (d['players'] as List)
            .map((x) => Map<String, dynamic>.from(x as Map))
            .toList();
        _items = (d['items'] as List).map((x) {
          final item = Map<String, dynamic>.from(x as Map);
          item['id'] ??= const Uuid().v4();
          return item;
        }).toList();
        _history = (d['history'] as List)
            .map((x) => Map<String, dynamic>.from(x as Map))
            .toList();
      });
    } catch (e) {
      debugPrint('Sostituzioni031b: $e');
      if (mounted && ticket == _ticket) {
        setState(
          () => _error = 'Sostituzioni non disponibili. Verifica la connessione e l’incarico, poi riprova.',
        );
      }
    } finally {
      if (mounted && ticket == _ticket) {
        setState(() => _loading = false);
      }
    }
  }

  Future<bool> _confirm(String title, String text) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(text),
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
  Map<String, dynamic> _payload(Map<String, dynamic> x) => <String, dynamic>{
    'id': x['id'],
    'out_player_id': x['out_player_id'],
    'in_player_id': x['in_player_id'],
    'period': int.parse('${x['period']}'),
    'period_minute': int.parse('${x['period_minute']}'),
    'extra_minute': int.parse('${x['extra_minute']}'),
    'note': x['note'],
  };
  Future<void> _persist(List<Map<String, dynamic>> proposed) async {
    await matchGuardedRpc(
      _client,
      context,
      this,
      'match_substitutions_save_v2',
      params: {
        'p_match_id': widget.matchId,
        'p_expected_revision': _revision,
        'p_expected_game_revision': _gameRevision,
        'p_data': proposed.map(_payload).toList(),
      },
    );
    if (mounted) {
      await widget.onChanged();
      if (mounted) {
        await _load();
      }
    }
  }

  void _report(Object e) {
    debugPrint('Sostituzioni031b: $e');
    if (!mounted) {
      return;
    }
    setState(
      () => _error = e is PostgrestException
          ? (e.code == 'PT409'
                ? 'Consuntivo cambiato. Premi Ricarica e ripeti.'
                : e.code == '22023'
                ? e.message
                : 'Operazione non confermata. Verifica permessi e ricarica.')
          : 'Risposta non confermata. Ricarica per verificare se il salvataggio è riuscito prima di riprovare.',
    );
  }

  Future<void> _edit([int? index]) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final item = await showMatchSubstitutionEditor(
        context,
        starterIds:_starters,
        halfMinutes: _half,
        players: _players,
        initial: index == null ? null : _items[index],
      );
      if (item == null || !mounted) {
        return;
      }
      if (!await _confirm(
        'Salvare la sostituzione?',
        'Sarà aggiornata la lista completa dei cambi. Gli altri cambi verranno conservati.',
      )) {
        return;
      }
      final proposed = _items.map((x) => Map<String, dynamic>.from(x)).toList();
      if (index == null) {
        proposed.add(item);
      } else {
        proposed[index] = item;
      }
      await _persist(proposed);
    } catch (e) {
      _report(e);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _remove(int index) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      if (!await _confirm(
        'Rimuovere questo cambio?',
        'Gli altri cambi resteranno. La coerenza dei cambi successivi sarà verificata nell’anteprima: eventuali anomalie vanno corrette prima della finalizzazione. Lo storico viene conservato.',
      )) {
        return;
      }
      final proposed = _items.map((x) => Map<String, dynamic>.from(x)).toList()
        ..removeAt(index);
      await _persist(proposed);
    } catch (e) {
      _report(e);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _clear() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      if (await _confirm(
        'Rimuovere tutti i cambi?',
        'Verrà salvata una nuova versione vuota. Le versioni precedenti restano nello storico; il consuntivo rimane aperto.',
      )) {
        await _persist([]);
      }
    } catch (e) {
      _report(e);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  String _time(Map<String, dynamic> x) {
    final period = int.parse('${x['period']}'),
        local = int.parse('${x['period_minute']}'),
        extra = int.parse('${x['extra_minute']}');
    if (period == 2 && local == 0 && extra == 0) {
      return 'Intervallo';
    }
    return '${period}T · ${(period - 1) * _half + local}${extra > 0 ? '+$extra' : ''}′';
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Divider(height: 32),
      Text(
        'Sostituzioni — consuntivo in bozza',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (!_loading && _canManage)
            FilledButton.icon(
              onPressed: _busy ? null : () => _edit(),
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Aggiungi sostituzione'),
            ),
          if (!_loading && _canManage && _items.isNotEmpty)
            OutlinedButton(
              onPressed: _busy ? null : _clear,
              child: const Text('Rimuovi tutti i cambi'),
            ),
          TextButton.icon(
            onPressed: _busy || _loading ? null : _load,
            icon: const Icon(Icons.refresh),
            label: const Text('Ricarica'),
          ),
        ],
      ),
      if(_error!=null)MatchErrorBox(message:_error!),
      if (_loading)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        )
      else ...[
        if (!_initialized)
          const Text('Avvia prima il consuntivo dal pannello dei gol.'),
        if (_initialized && !_canManage)
          const Text(
            'Sola lettura: verifica incarico, stato partita e fotografia della formazione.',
          ),
        if (_initialized && _items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Nessun cambio registrato. Non equivale a conferma che la partita sia stata giocata senza cambi.',
            ),
          ),
        ..._items.asMap().entries.map((entry) {
          final i = entry.key, x = entry.value;
          return Card(
            child: ExpansionTile(
              title: Text('${_time(x)} · ${x['out_name']} → ${x['in_name']}'),
              subtitle: const Text('Esce → entra'),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                if ((x['note']?.toString() ?? '').isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(x['note']),
                  ),
                if (_canManage)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _busy ? null : () => _edit(i),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Modifica'),
                      ),
                      TextButton.icon(
                        onPressed: _busy ? null : () => _remove(i),
                        icon: const Icon(Icons.archive_outlined),
                        label: const Text('Rimuovi'),
                      ),
                    ],
                  ),
              ],
            ),
          );
        }),
        if (_history.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Ultime versioni',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          ..._history.map(
            (h) => Text(
              'Rev. ${h['revision']} · ${h['action']} · ${h['saved_at']}',
            ),
          ),
        ],
      ],
      const SizedBox(height: 12),
      const Text(
        'Modalità senza rientri. Un subentrato può successivamente uscire; chi è uscito non può rientrare. Entrate, uscite, espulsioni e ordine sono verificati nell’anteprima unificata; una bozza incoerente non è una gara finalizzata.',
      ),
    ],
  );
}
