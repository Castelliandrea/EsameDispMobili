import 'match_edit_guard.dart';
import 'match_error_box.dart';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _groups = <String, ({String label, int limit, bool ordered})>{
  'penalty_takers': (label: "Rigoristi", limit: 3, ordered: true),
  'free_for_far_right': (
    label: "Punizioni a favore — lontano destra",
    limit: 1,
    ordered: false,
  ),
  'free_for_far_left': (
    label: "Punizioni a favore — lontano sinistra",
    limit: 1,
    ordered: false,
  ),
  'free_for_near_right': (
    label: "Punizioni a favore — vicino destra",
    limit: 1,
    ordered: false,
  ),
  'free_for_near_left': (
    label: "Punizioni a favore — vicino sinistra",
    limit: 1,
    ordered: false,
  ),
  'free_against_central_wall': (
    label: "Punizioni contro — barriera centrale",
    limit: 5,
    ordered: true,
  ),
  'free_against_side_wall': (
    label: "Punizioni contro — barriera laterale",
    limit: 2,
    ordered: true,
  ),
  'corners_for_takers': (
    label: "Angoli a favore — battitori",
    limit: 2,
    ordered: true,
  ),
  'corners_for_jumpers': (
    label: "Angoli a favore — saltatori in area",
    limit: 6,
    ordered: false,
  ),
  'corners_for_edge': (
    label: "Angoli a favore — rimane al limite",
    limit: 1,
    ordered: false,
  ),
  'corners_for_back': (
    label: "Angoli a favore — rimangono dietro",
    limit: 11,
    ordered: false,
  ),
  'corners_against_marking': (
    label: "Angoli contro — in marcatura",
    limit: 11,
    ordered: false,
  ),
  'corners_against_post': (
    label: "Angoli contro — sul palo",
    limit: 11,
    ordered: false,
  ),
  'corners_against_vertex': (
    label: "Angoli contro — sul vertice",
    limit: 11,
    ordered: false,
  ),
  'corners_against_edge': (
    label: "Angoli contro — al limite",
    limit: 11,
    ordered: false,
  ),
  'corners_against_high': (
    label: "Angoli contro — rimangono alti",
    limit: 11,
    ordered: false,
  ),
};

class MatchTacticalPlanPanel extends StatefulWidget {
  const MatchTacticalPlanPanel({
    super.key,
    required this.matchId,
    required this.onChanged,
  });
  final String matchId;
  final Future<void> Function() onChanged;
  @override
  State<MatchTacticalPlanPanel> createState() => _MatchTacticalPlanPanelState();
}

class _MatchTacticalPlanPanelState extends State<MatchTacticalPlanPanel>
    with MatchEditTracking<MatchTacticalPlanPanel> {
  @override
  bool get hasUnsavedMatchEdits => _dirty;
  @override
  String get matchEditLabel => 'Capitano e piazzati';
  final _client = Supabase.instance.client;
  final _notes = TextEditingController();
  bool _gameCorrection = false;
  int _gameRevision = 0;
  List<Map<String, dynamic>> _players = [], _savedPlayers = [];
  Set<String> _starters = {};
  Map<String, List<String>> _assignments = {};
  String? _captain, _vice, _lineupVersion, _error;
  int _revision = 0, _ticket = 0;
  bool _loading = true,
      _busy = false,
      _canManage = false,
      _dirty = false,
      _stale = false,
      _hasSaved = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant MatchTacticalPlanPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.matchId != widget.matchId) {
      _load();
    }
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  String _name(String id) {
    for (final p in [..._players, ..._savedPlayers]) {
      if (p['player_id'] == id) {
        return '${p['shirt_number'] ?? '—'} · ${p['name']}';
      }
    }
    return 'Giocatore da verificare';
  }

  bool _isStarter(String id) => _starters.contains(id);
  static const _cornersFor = {
    'corners_for_takers',
    'corners_for_jumpers',
    'corners_for_edge',
    'corners_for_back',
  };
  static const _cornersAgainst = {
    'corners_against_marking',
    'corners_against_post',
    'corners_against_vertex',
    'corners_against_edge',
    'corners_against_high',
  };
  Set<String> _taken(String key) {
    final scope = _cornersFor.contains(key)
        ? _cornersFor
        : _cornersAgainst.contains(key)
        ? _cornersAgainst
        : {key};
    return {for (final k in scope) ...(_assignments[k] ?? <String>[])};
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
        'match_tactical_plan_get',
        params: {'p_match_id': widget.matchId},
      );
      if (!mounted || ticket != _ticket) {
        return;
      }
      final d = Map<String, dynamic>.from(raw as Map);
      final plan = Map<String, dynamic>.from(d['plan'] as Map);
      setState(() {
        _players = (d['players'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _savedPlayers = (d['saved_players'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _starters = (d['starters'] as List)
            .map((e) => (e as Map)['player_id'] as String)
            .toSet();
        _assignments = {
          for (final key in _groups.keys)
            key: ((plan[key] as List?) ?? []).map((e) => e.toString()).toList(),
        };
        _captain = plan['captain_id'] as String?;
        _vice = plan['vice_captain_id'] as String?;
        _notes.text = plan['notes'] as String? ?? '';
        _gameCorrection = d['game_correction'] == true;
        _gameRevision = (d['game_revision'] as num).toInt();
        _lineupVersion = d['lineup_version_id'] as String?;
        _revision = (d['revision'] as num).toInt();
        _canManage = d['can_manage'] == true;
        _stale = d['stale'] == true;
        _hasSaved = d['has_saved'] == true;
        _dirty = false;
      });
    } catch (e) {
      debugPrint('Piazzati: $e');
      if (mounted && ticket == _ticket) {
        setState(
          () => _error = 'Piano non disponibile. Verifica la connessione e l’incarico, poi riprova.',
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
  Future<void> _reload() async {
    if (_dirty &&
        !await _confirm(
          'Scartare modifiche?',
          'Le assegnazioni non salvate andranno perse.',
        )) {
      return;
    }
    if (mounted) {
      await _load();
    }
  }

  Future<void> _add(String key) async {
    final used = _taken(key);
    final options = _players
        .where(
          (p) => _isStarter(p['player_id']) && !used.contains(p['player_id']),
        )
        .toList();
    final id = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(_groups[key]!.label),
        children: [
          ...options.map(
            (p) => SimpleDialogOption(
              onPressed: () => Navigator.pop(c, p['player_id'] as String),
              child: Text(_name(p['player_id'])),
            ),
          ),
          if (options.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Nessun altro titolare disponibile.'),
            ),
        ],
      ),
    );
    if (id != null && mounted) {
      setState(() {
        _assignments[key]!.add(id);
        _dirty = true;
      });
    }
  }

  Widget _leader(String label, String? value, bool captain) {
    final ids = _players
        .where((p) => !captain || _isStarter(p['player_id']))
        .map((p) => p['player_id'] as String)
        .toSet();
    if (value != null) {
      ids.add(value);
    }
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value ?? '',
          isExpanded: true,
          isDense: true,
          items: [
            const DropdownMenuItem(value: '', child: Text('Non assegnato')),
            ...ids.map(
              (id) => DropdownMenuItem(
                value: id,
                child: Text(
                  '${_name(id)}${captain && !_isStarter(id) ? ' · da verificare' : ''}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          onChanged: !_canManage || _busy
              ? null
              : (id) => setState(() {
                  if (captain) {
                    _captain = id == '' ? null : id;
                  } else {
                    _vice = id == '' ? null : id;
                  }
                  _dirty = true;
                }),
        ),
      ),
    );
  }

  Future<void> _mutate(String rpc, Map<String, dynamic> extra) async {
    if (_busy) {
      return;
    }
    String? reason;
    if (_gameCorrection) {
      reason = await showMatchCorrectionReason(context);
      if (reason == null || !mounted) {
        return;
      }
      rpc = rpc == 'match_tactical_plan_save'
          ? 'match_tactical_plan_correct'
          : 'match_tactical_plan_correct_reset';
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
          if (_gameCorrection) 'p_expected_game_revision': _gameRevision,
          if (_gameCorrection) 'p_reason': reason,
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
      debugPrint('Salvataggio piazzati: $e');
      if (mounted) {
        setState(
          () => _error = e.code == 'PT409'
              ? 'Piano o formazione modificati. Ricarica.'
              : e.code == '22023'
              ? e.message
              : 'Operazione non confermata. Verifica incarico e connessione.',
        );
      }
    } catch (e) {
      debugPrint('Salvataggio piazzati: $e');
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
    if (_captain != null && _captain == _vice) {
      setState(() => _error = 'Capitano e vice devono essere diversi.');
      return;
    }
    if (_vice != null && _captain == null) {
      setState(() => _error = 'Scegli prima il capitano.');
      return;
    }
    if (!await _confirm(
      'Salvare il piano della partita?',
      'Gli incarichi saranno salvati per questa formazione. Non cambiano ruoli o gerarchie stagionali.',
    )) {
      return;
    }
    if (mounted) {
      await _mutate('match_tactical_plan_save', {
        'p_expected_lineup_version': _lineupVersion,
        'p_data': {
          'captain_id': _captain,
          'vice_captain_id': _vice,
          'notes': _notes.text.trim(),
          ..._assignments,
        },
      });
    }
  }

  Future<void> _reset() async {
    if (!await _confirm(
      'Azzerare il piano?',
      'Capitano, vice e incarichi attivi saranno rimossi. Le versioni precedenti restano nello storico.',
    )) {
      return;
    }
    if (mounted) {
      await _mutate('match_tactical_plan_reset', {});
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Divider(height: 16),
      Text(
        'Capitano e calci piazzati',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (!_loading && _canManage)
            FilledButton.icon(
              onPressed: _busy || (!_dirty && !_stale) ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Salva piano'),
            ),
          if (!_loading && _canManage && _hasSaved)
            OutlinedButton(
              onPressed: _busy ? null : _reset,
              child: const Text('Azzera piano'),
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
        if (_lineupVersion == null)
          const Text(
            'Salva prima la formazione iniziale per assegnare gli incarichi.',
          ),
        if (!_canManage && _lineupVersion != null)
          const Text(
            'Sola lettura: controlla incarico e stato partita. Le correzioni nel consuntivo aperto richiedono un motivo.',
          ),
        if (_stale)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'La formazione è cambiata. Verifica tutti gli incarichi e salva di nuovo, oppure azzera il piano prima di avviare il consuntivo.',
            ),
          ),
        if (_dirty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Modifiche non salvate: salva prima di cambiare partita o pannello.',
            ),
          ),
        if (_gameCorrection)
          const Text(
            'Correzione della fotografia tattica: motivo obbligatorio e storico conservato. Dopo il salvataggio riconferma ordine e risultato.',
          ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _leader('Capitano (titolari)', _captain, true)),
            const SizedBox(width: 8),
            Expanded(child: _leader('Vice (convocati)', _vice, false)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'C = capitano, V = vice (può essere in panchina: senza indicatore sul campo).',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        ..._groups.entries.map((entry) {
          final key = entry.key, config = entry.value;
          final ids = _assignments[key] ?? [];
          return Card(
            child: ExpansionTile(
              title: Text(config.label),
              subtitle: Text(
                '${ids.length} / ${config.limit}${config.ordered ? ' · ordine significativo' : ''}',
              ),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                if (ids.isEmpty) const Text('Nessun incarico assegnato.'),
                ...ids.asMap().entries.map(
                  (slot) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${config.ordered ? '${slot.key + 1}. ' : ''}${_name(slot.value)}${!_isStarter(slot.value) ? ' · NON PIÙ TITOLARE' : ''}',
                        ),
                        if (_canManage)
                          Wrap(
                            children: [
                              if (config.ordered)
                                IconButton(
                                  tooltip: 'Sposta prima',
                                  onPressed: _busy || slot.key == 0
                                      ? null
                                      : () => setState(() {
                                          final id = ids.removeAt(slot.key);
                                          ids.insert(slot.key - 1, id);
                                          _dirty = true;
                                        }),
                                  icon: const Icon(Icons.arrow_upward),
                                ),
                              if (config.ordered)
                                IconButton(
                                  tooltip: 'Sposta dopo',
                                  onPressed: _busy || slot.key == ids.length - 1
                                      ? null
                                      : () => setState(() {
                                          final id = ids.removeAt(slot.key);
                                          ids.insert(slot.key + 1, id);
                                          _dirty = true;
                                        }),
                                  icon: const Icon(Icons.arrow_downward),
                                ),
                              TextButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () => setState(() {
                                        ids.removeAt(slot.key);
                                        _dirty = true;
                                      }),
                                icon: const Icon(Icons.close),
                                label: const Text('Rimuovi'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                if (_canManage && ids.length < config.limit)
                  TextButton.icon(
                    onPressed: _busy ? null : () => _add(key),
                    icon: const Icon(Icons.person_add_alt),
                    label: const Text('Assegna titolare'),
                  ),
              ],
            ),
          );
        }),
        const SizedBox(height: 12),
        TextField(
          controller: _notes,
          enabled: _canManage && !_busy,
          maxLength: 2000,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'Note tattiche e varianti',
          ),
          onChanged: (_) {
            if (!_dirty) {
              setState(() => _dirty = true);
            }
          },
        ),
        const Text(
          'Gli ordini sono priorità/posizioni del piano, non regole automatiche durante le sostituzioni. Le sezioni possono restare incomplete come bozza.',
        ),
      ],
    ],
  );
}
