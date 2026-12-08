import '../data/matches_repository.dart';
import 'match_edit_guard.dart';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'match_error_box.dart';

import '../../tactics/presentation/tactical_pitch.dart';

class MatchLineupPanel extends StatefulWidget {
  const MatchLineupPanel({
    super.key,
    required this.matchId,
    required this.onChanged,
  });
  final String matchId;
  final Future<void> Function() onChanged;
  @override
  State<MatchLineupPanel> createState() => _MatchLineupPanelState();
}

class _MatchLineupPanelState extends State<MatchLineupPanel>
    with MatchEditTracking<MatchLineupPanel> {
  @override
  bool get hasUnsavedMatchEdits => _dirty;
  @override
  String get matchEditLabel => 'Formazione in preparazione';
  final _client = Supabase.instance.client;
  List<Map<String, dynamic>> _players = [], _formations = [], _history = [];
  Map<String, dynamic>? _formation;
  Map<String, String> _assignments = {};
  String? _captainId;
  String? _viceCaptainId;
  bool _loading = true,
      _busy = false,
      _canManage = false,
      _dirty = false,
      _stored = false,
      _legacy = false;
  int _revision = 0, _callupsRevision = 0, _ticket = 0;
  String? _error;
  List<Map<String, dynamic>> get _positions =>
      ((_formation?['positions'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
  Map<String, dynamic>? _player(String? id) {
    for (final p in _players) {
      if (p['player_id'] == id) {
        return p;
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant MatchLineupPanel oldWidget) {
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
      final raw = await matchGuardedRpc(
        _client,
        context,
        this,
        'match_lineup_get',
        params: {'p_match_id': widget.matchId},
      );
      if (!mounted || ticket != _ticket) {
        return;
      }
      final d = Map<String, dynamic>.from(raw as Map);
      setState(() {
        _players = (d['players'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _formations = (d['formations'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _history = (d['history'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _revision = (d['revision'] as num).toInt();
        _callupsRevision = (d['callups_revision'] as num).toInt();
        _canManage = d['can_manage'] == true;
        _legacy = d['legacy'] == true;
        _dirty = false;
        _assignments = {};
        final current = d['current'];
        _stored = current != null;
        if (current != null) {
          final saved = Map<String, dynamic>.from(current as Map);
          _formation = Map<String, dynamic>.from(saved['formation'] as Map);
          for (final raw in saved['assignments'] as List) {
            final a = Map<String, dynamic>.from(raw as Map);
            _assignments[a['position_id'] as String] = a['player_id'] as String;
          }
        } else {
          _formation = null;
        }
        _captainId = d['captain_id'] as String?;
        _viceCaptainId = d['vice_captain_id'] as String?;
      });
    } catch (e) {
      debugPrint('Formazione: $e');
      if (mounted && ticket == _ticket) {
        setState(
          () => _error = 'Formazione non disponibile. Verifica la connessione e l’incarico, poi riprova.',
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
          'Le assegnazioni non salvate andranno perse.',
        )) {
      return;
    }
    if (mounted) {
      await _load();
    }
  }

  Future<void> _changeModule(String? id) async {
    if (id == null || id == _formation?['id']) {
      return;
    }
    if (_assignments.isNotEmpty &&
        !await _confirm(
          'Cambiare modulo?',
          'Le assegnazioni locali saranno azzerate. La versione salvata cambierà solo premendo Salva formazione.',
        )) {
      return;
    }
    if (!mounted) {
      return;
    }
    for (final f in _formations) {
      if (f['id'] == id) {
        setState(() {
          _formation = Map<String, dynamic>.from(f);
          _assignments = {};
          _dirty = true;
        });
        break;
      }
    }
  }

  Future<void> _choose(int index) async {
    if (!_canManage || _busy) {
      return;
    }
    final position = _positions[index];
    final slot = position['id'] as String;
    final current = _assignments[slot];
    final used = _assignments.entries
        .where((e) => e.key != slot)
        .map((e) => e.value)
        .toSet();
    final options = _players
        .where((p) => p['eligible'] == true && !used.contains(p['player_id']))
        .toList();
    final selected = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text('Assegna ${position['code']}'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(c, ''),
            child: const Text('Lascia posizione vuota'),
          ),
          ...options.map(
            (p) => SimpleDialogOption(
              onPressed: () => Navigator.pop(c, p['player_id'] as String),
              child: Text(
                '${p['shirt_number'] ?? '—'} · ${p['name']}${p['player_id'] == current ? ' ✓' : ''}',
              ),
            ),
          ),
          if (options.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Nessun altro convocato disponibile.'),
            ),
        ],
      ),
    );
    if (selected == null || !mounted) {
      return;
    }
    setState(() {
      if (selected.isEmpty) {
        _assignments.remove(slot);
      } else {
        _assignments[slot] = selected;
      }
      _dirty = true;
    });
  }

  Future<void> _mutation(String rpc, Map<String, dynamic> extra) async {
    if (_busy) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await matchGuardedRpc(
        _client,
        context,
        this,
        rpc,
        params: {
          'p_match_id': widget.matchId,
          'p_expected_revision': _revision,
          ...extra,
        },
      );
      if (mounted) {
        setState(() => _dirty = false);
        await widget.onChanged();
        if (mounted) {
          await _load();
        }
      }
    } on PostgrestException catch (e) {
      debugPrint('Salvataggio formazione: $e');
      if (mounted) {
        setState(
          () => _error = e.code == 'PT409'
              ? 'Formazione, distinta o modulo cambiati. Ricarica prima di riprovare.'
              : e.code == '22023'
              ? e.message
              : 'Operazione non confermata. Verifica permessi e connessione.',
        );
      }
    } catch (e) {
      debugPrint('Salvataggio formazione: $e');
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
    if (_formation == null) {
      return;
    }
    if (!await _confirm(
      'Salvare la formazione in bozza?',
      'Titolari assegnati: ${_assignments.length}. Gli altri convocati resteranno in panchina. Il salvataggio blocca le modifiche alla distinta finché la formazione non viene azzerata.',
    )) {
      return;
    }
    if (mounted) {
      await _mutation('match_lineup_save', {
        'p_expected_callups_revision': _callupsRevision,
        'p_formation_id': _formation!['id'],
        'p_formation_snapshot': _formation,
        'p_assignments': _assignments.entries
            .map((e) => {'position_id': e.key, 'player_id': e.value})
            .toList(),
      });
    }
  }

  Future<void> _reset() async {
    if (!await _confirm(
      'Azzerare la formazione salvata?',
      'Verranno rimosse le assegnazioni attive, non i convocati. Le versioni precedenti restano nello storico. Potrai quindi modificare la distinta.',
    )) {
      return;
    }
    if (mounted) {
      await _mutation('match_lineup_reset', {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final positions = _positions;
    final bench = _players
        .where((p) => !_assignments.values.contains(p['player_id']))
        .toList();
    final previews = positions.map((position) {
      final copy = Map<String, dynamic>.from(position);

      final assignedPlayerId = _assignments[position['id']];
      final player = _player(assignedPlayerId);

      if (player != null) {
        copy['code'] = '${position['code']}\n${player['shirt_number'] ?? '—'}';

        copy['label'] = '${position['label']} · ${player['name']}';
      }

      copy['leader_badge'] = null;

      if (assignedPlayerId != null) {
        if (assignedPlayerId == _captainId) {
          copy['leader_badge'] = 'C';
        } else if (assignedPlayerId == _viceCaptainId) {
          copy['leader_badge'] = 'V';
        }
      }

      return copy;
    }).toList();
    final selectedId = _formation?['id'] as String?;
    final options = List<Map<String, dynamic>>.from(_formations);
    if (_formation != null && !options.any((f) => f['id'] == selectedId)) {
      options.add(_formation!);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 16),
        Text(
          'Formazione iniziale — bozza',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (_canManage && !_loading)
              FilledButton.icon(
                onPressed:
                    _busy || !_dirty || _formation == null || _players.isEmpty
                    ? null
                    : _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Salva formazione'),
              ),
            if (_canManage && _stored && !_loading)
              OutlinedButton.icon(
                onPressed: _busy ? null : _reset,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Azzera formazione'),
              ),
            TextButton.icon(
              onPressed: _busy || _loading ? null : _reload,
              icon: const Icon(Icons.refresh),
              label: const Text('Ricarica'),
            ),
          ],
        ),
        if (_error != null) MatchErrorBox(message: _error!),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          if (_legacy)
            const Text(
              'Formazione inserita con una versione precedente dell’app: da qui non è modificabile. Contatta l’amministratore.',
            ),
          if (!_canManage && !_legacy)
            const Text(
              'Sola lettura: servono i permessi di gestione e una partita senza dati di gara.',
            ),
          if (_players.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Salva prima i convocati nel pannello della distinta.',
              ),
            ),
          if (_players.any((p) => p['eligible'] != true))
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Un convocato non è più compatibile alla data gara. Azzera la formazione salvata e correggi la distinta prima di salvare di nuovo.',
              ),
            ),
          if (_dirty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Assegnazioni non salvate: salva prima di cambiare partita o modificare altri pannelli.',
              ),
            ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 220,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Modulo',
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedId,
                    isExpanded: true,
                    isDense: true,
                    hint: const Text('Seleziona un modulo'),
                    items: options
                        .map(
                          (f) => DropdownMenuItem(
                            value: f['id'] as String,
                            child: Text(
                              f['name'],
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: !_canManage || _busy || _players.isEmpty
                        ? null
                        : _changeModule,
                  ),
                ),
              ),
            ),
          ),
          if (_formation != null) ...[
            const SizedBox(height: 12),
            Text(
              'Titolari assegnati: ${_assignments.length} / ${positions.length} · Convocati non assegnati: ${bench.length}',
            ),
            if (_assignments.length < positions.length)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Formazione incompleta: è consentito salvare una bozza. Non è una distinta ufficiale finalizzata.',
                ),
              ),
            const SizedBox(height: 16),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: TacticalPitch(
                  positions: previews,
                  onTap: !_canManage || _busy ? null : _choose,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ...positions.asMap().entries.map((entry) {
              final p = entry.value, player = _player(_assignments[p['id']]);
              return Card(
                child: ListTile(
                  title: Text('${p['code']} · ${p['label']}'),
                  subtitle: Text(
                    player == null
                        ? 'Posizione non assegnata'
                        : '${player['shirt_number'] ?? '—'} · ${player['name']}',
                  ),
                  trailing: const Icon(Icons.person_outline),
                  onTap: !_canManage || _busy ? null : () => _choose(entry.key),
                ),
              );
            }),
            const SizedBox(height: 12),
            Text(
              'Panchina / convocati non assegnati',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (bench.isEmpty)
              const Text('Tutti i convocati sono assegnati alle posizioni.')
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: bench
                    .map(
                      (p) => Chip(
                        label: Text(
                          '${p['shirt_number'] ?? '—'} · ${p['name']}',
                        ),
                      ),
                    )
                    .toList(),
              ),
          ],
          if (_history.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Ultime versioni',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            ..._history.map(
              (h) => Text(
                '${matchDateTimeLabel(h['saved_at'])} · ${h['action'] == 'reset' ? 'Azzerata' : h['formation_name']}',
              ),
            ),
          ],
        ],

        const SizedBox(height: 12),
        const Text(
          'Solo convocati attivi. Titolare in bozza non significa presenza o minuti giocati. Il modulo viene conservato come fotografia della partita.',
        ),
      ],
    );
  }
}
