import 'match_edit_guard.dart';
import 'match_error_box.dart';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/matches_repository.dart';

class MatchCallupsPanel extends StatefulWidget {
  const MatchCallupsPanel({
    super.key,
    required this.matchId,
    required this.onChanged,
  });
  final String matchId;
  final Future<void> Function() onChanged;
  @override
  State<MatchCallupsPanel> createState() => _MatchCallupsPanelState();
}

class _MatchCallupsPanelState extends State<MatchCallupsPanel>
    with MatchEditTracking<MatchCallupsPanel> {
  @override
  bool get hasUnsavedMatchEdits => _dirty;
  @override
  String get matchEditLabel => 'Convocati e ritrovo';
  final _client = Supabase.instance.client;
  final _location = TextEditingController();
  final _numbers = <String, TextEditingController>{};
  List<Map<String, dynamic>> _items = [], _history = [];
  bool _loading = true,
      _busy = false,
      _canManage = false,
      _dirty = false,
      _selectedOnly = false;
  String _query = '';
  String? _error;
  DateTime? _meetingDate;
  TimeOfDay? _meetingTime;
  int _revision = 0, _ticket = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant MatchCallupsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.matchId != widget.matchId) {
      _load();
    }
  }

  @override
  void dispose() {
    _location.dispose();
    for (final c in _numbers.values) {
      c.dispose();
    }
    super.dispose();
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
        'match_callups_get',
        params: {'p_match_id': widget.matchId},
      );
      if (!mounted || ticket != _ticket) {
        return;
      }
      final d = Map<String, dynamic>.from(raw as Map);
      final items = (d['items'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      for (final c in _numbers.values) {
        c.dispose();
      }
      _numbers.clear();
      for (final p in items) {
        _numbers[p['player_id'] as String] = TextEditingController(
          text: p['shirt_number']?.toString() ?? '',
        );
      }
      final parts = d['meeting_time']?.toString().split(':');
      setState(() {
        _items = items;
        _history = (d['history'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _revision = (d['revision'] as num).toInt();
        _canManage = d['can_manage'] == true;
        _dirty = false;
        _meetingDate = DateTime.tryParse(d['meeting_date']?.toString() ?? '');
        _meetingTime = parts != null && parts.length >= 2
            ? TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]))
            : null;
        _location.text = d['meeting_location'] ?? '';
      });
    } catch (e) {
      debugPrint('Convocazioni: $e');
      if (mounted && ticket == _ticket) {
        setState(
          () => _error = 'Distinta non disponibile. Verifica la connessione e l’incarico, poi riprova.',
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
          'Le modifiche non salvate alla distinta e al ritrovo andranno perse.',
        )) {
      return;
    }
    if (mounted) {
      await _load();
    }
  }

  void _markDirty() {
    if (!_dirty) {
      setState(() => _dirty = true);
    }
  }

  Future<void> _save() async {
    if (_busy || !_canManage) {
      return;
    }
    final players = <Map<String, dynamic>>[];
    final used = <int>{};
    for (final p in _items.where((p) => p['selected'] == true)) {
      if (p['eligible'] != true) {
        setState(
          () => _error = 'Deseleziona i giocatori non più compatibili con la data partita.',
        );
        return;
      }
      final raw = _numbers[p['player_id']]!.text.trim();
      final number = int.tryParse(raw);
      if (raw.isNotEmpty && (number == null || number < 1 || number > 999)) {
        setState(
          () => _error =
              'Numero maglia non valido per ${p['name']}: usa 1–999 o lascia vuoto.',
        );
        return;
      }
      if (number != null && !used.add(number)) {
        setState(
          () => _error = 'Il numero $number è assegnato a più convocati.',
        );
        return;
      }
      players.add({'player_id': p['player_id'], 'shirt_number': number});
    }
    if (_meetingTime != null && _meetingDate == null) {
      setState(() => _error = 'Indica anche la data del ritrovo.');
      return;
    }
    if (!await _confirm(
      'Salvare la bozza?',
      'Convocati selezionati: ${players.length}. La bozza rimane visibile soltanto allo staff; non verranno inviate notifiche.',
    )) {
      return;
    }
    if (!mounted) {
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
        'match_callups_save',
        params: {
          'p_match_id': widget.matchId,
          'p_expected_revision': _revision,
          'p_players': players,
          'p_meeting_date': _meetingDate == null
              ? null
              : matchDateValue(_meetingDate!),
          'p_meeting_time': _meetingTime == null
              ? null
              : '${_meetingTime!.hour.toString().padLeft(2, '0')}:${_meetingTime!.minute.toString().padLeft(2, '0')}:00',
          'p_meeting_location': _location.text.trim(),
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
      debugPrint('Salvataggio distinta: $e');
      if (mounted) {
        setState(
          () => _error = e.code == 'PT409'
              ? 'Distinta modificata da un altro operatore. Ricarica prima di riprovare.'
              : e.code == '22023'
              ? e.message
              : 'Salvataggio non confermato. Controlla permessi e connessione.',
        );
      }
    } catch (e) {
      debugPrint('Salvataggio distinta: $e');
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

  @override
  Widget build(BuildContext context) {
    final visible = _items
        .where(
          (p) =>
              (!_selectedOnly || p['selected'] == true) &&
              p['name'].toString().toLowerCase().contains(_query),
        )
        .toList();
    final count = _items.where((p) => p['selected'] == true).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 16),
        Text(
          'Convocazioni e distinta — bozza staff',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (!_loading && _canManage)
              FilledButton.icon(
                onPressed: _busy || !_dirty ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(_busy ? 'Salvataggio…' : 'Salva distinta'),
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
          Text('Selezionati: $count · Giocatori elencati: ${_items.length}'),
          if (!_canManage)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Sola lettura: servono i permessi di gestione e una partita senza dati di gara.',
              ),
            ),
          if (_dirty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Modifiche non salvate. Salva prima di cambiare partita, pannello o pagina.',
              ),
            ),
          const SizedBox(height: 12),
          Text('Ritrovo', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: !_canManage || _busy
                    ? null
                    : () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate: _meetingDate ?? DateTime.now(),
                          firstDate: DateTime(1900),
                          lastDate: DateTime(2200),
                        );
                        if (d != null && mounted) {
                          setState(() {
                            _meetingDate = d;
                            _dirty = true;
                          });
                        }
                      },
                child: Text(
                  _meetingDate == null
                      ? 'Data ritrovo'
                      : matchDateLabel(matchDateValue(_meetingDate!)),
                ),
              ),
              OutlinedButton(
                onPressed: !_canManage || _busy
                    ? null
                    : () async {
                        final t = await showTimePicker(
                          context: context,
                          initialTime:
                              _meetingTime ??
                              const TimeOfDay(hour: 14, minute: 0),
                        );
                        if (t != null && mounted) {
                          setState(() {
                            _meetingTime = t;
                            _dirty = true;
                          });
                        }
                      },
                child: Text(_meetingTime?.format(context) ?? 'Ora ritrovo'),
              ),
              if (_canManage)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _meetingDate = null;
                          _meetingTime = null;
                          _location.clear();
                          _dirty = true;
                        }),
                  child: const Text('Rimuovi ritrovo'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _location,
            enabled: _canManage && !_busy,
            maxLength: 250,
            decoration: const InputDecoration(labelText: 'Luogo del ritrovo'),
            onChanged: (_) => _markDirty(),
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Cerca giocatore',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          ),
          SwitchListTile(
            dense: true,
            visualDensity: VisualDensity.compact,
            contentPadding: EdgeInsets.zero,
            title: const Text('Mostra solo selezionati'),
            value: _selectedOnly,
            onChanged: (v) => setState(() => _selectedOnly = v),
          ),
          if (_items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Nessun giocatore compatibile con la rosa e le appartenenze alla data partita.',
              ),
            ),
          if (visible.isEmpty && _items.isNotEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Nessun giocatore corrisponde ai filtri.'),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: Text(
              'N° = numero maglia della partita (facoltativo)',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          ...visible.map((p) {
            final selected = p['selected'] == true;
            final canEdit =
                _canManage && !_busy && !(p['eligible'] != true && !selected);
            return Column(
              key: ValueKey(p['player_id']),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Checkbox(
                      value: selected,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onChanged: canEdit
                          ? (v) => setState(() {
                              p['selected'] = v == true;
                              _dirty = true;
                            })
                          : null,
                    ),
                    Expanded(
                      child: Text(
                        '${p['name']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      p['primary_role_code']?.toString() ?? '—',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(width: 8),
                    if (selected)
                      SizedBox(
                        width: 56,
                        child: TextField(
                          controller: _numbers[p['player_id']],
                          enabled: _canManage && !_busy,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          decoration: const InputDecoration(
                            isDense: true,
                            hintText: 'N°',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 6,
                            ),
                          ),
                          onChanged: (_) => _markDirty(),
                        ),
                      )
                    else
                      const SizedBox(width: 56),
                  ],
                ),
                if (p['eligible'] != true)
                  Padding(
                    padding: const EdgeInsets.only(left: 40, bottom: 4),
                    child: Text(
                      'Non più compatibile con la data partita: rimuovilo o verifica la rosa.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const Divider(height: 1),
              ],
            );
          }),
          if (_history.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Ultimi salvataggi',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            ..._history.map(
              (h) => Text(
                '${matchDateTimeLabel(h['changed_at'])} · ${h['selected_count']} convocati',
              ),
            ),
          ],
        ],

        const SizedBox(height: 12),
        const Text(
          'Bozza interna: non è un referto ufficiale né una notifica al giocatore. Convocato non significa presenza in gara. I numeri valgono solo per questa partita.',
        ),
      ],
    );
  }
}
