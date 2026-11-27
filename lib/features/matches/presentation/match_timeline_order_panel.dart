import 'match_edit_guard.dart';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MatchTimelineOrderPanel extends StatefulWidget {
  const MatchTimelineOrderPanel({
    super.key,
    required this.matchId,
    required this.onChanged,
  });
  final String matchId;
  final Future<void> Function() onChanged;
  @override
  State<MatchTimelineOrderPanel> createState() => _TimelineOrderState();
}

class _TimelineOrderState extends State<MatchTimelineOrderPanel>
    with MatchEditTracking<MatchTimelineOrderPanel> {
  @override
  bool get hasUnsavedMatchEdits => _dirty;
  @override
  String get matchEditLabel => 'Ordine degli eventi';
  bool _hasLoaded = false,
      _syncing = false,
      _syncPending = false,
      _draftConflict = false;
  @override
  Future<void> onMatchDataChanged(String function) async {
    if (_busy) {
      _syncPending = true;
      return;
    }
    await _load(preserveDraft: true);
  }

  Future<void> _drainSync() async {
    if (!mounted || !_syncPending) {
      return;
    }
    _syncPending = false;
    await _load(preserveDraft: true);
  }

  final _client = Supabase.instance.client;
  bool _loading = true,
      _busy = false,
      _canManage = false,
      _initialized = false,
      _confirmed = false,
      _stale = false,
      _dirty = false;
  int _revision = 0, _half = 45, _ticket = 0;
  String? _error;
  List<Map<String, dynamic>> _groups = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant MatchTimelineOrderPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.matchId != widget.matchId) {
      _load();
    }
  }

  Future<void> _load({bool preserveDraft = false}) async {
    final ticket = ++_ticket;
    setState(() {
      _loading = !_hasLoaded;
      _syncing = true;
      _error = null;
    });
    try {
      final raw = await matchGuardedRpc(
        _client,
        context,
        this,
        'match_timeline_order_get',
        params: {'p_match_id': widget.matchId},
      );
      if (!mounted || ticket != _ticket) {
        return;
      }
      final d = Map<String, dynamic>.from(raw as Map);
      final fresh = (d['groups'] as List).map((x) {
        final g = Map<String, dynamic>.from(x as Map);
        g['events'] = (g['events'] as List)
            .map((v) => Map<String, dynamic>.from(v as Map))
            .toList();
        return g;
      }).toList();
      final keep = preserveDraft && _dirty;
      var conflict = false;
      if (keep) {
        for (final old in _groups) {
          final matches = fresh.where((g) => g['key'] == old['key']).toList();
          if (matches.length != 1) {
            conflict = true;
            break;
          }
          final oldEvents = (old['events'] as List)
              .cast<Map<String, dynamic>>();
          final newEvents = (matches.single['events'] as List)
              .cast<Map<String, dynamic>>();
          final refs = oldEvents.map((e) => e['ref']).toList();
          if (refs.length != newEvents.length ||
              !newEvents.every((e) => refs.contains(e['ref']))) {
            conflict = true;
            break;
          }
          newEvents.sort(
            (a, b) => refs.indexOf(a['ref']).compareTo(refs.indexOf(b['ref'])),
          );
          matches.single['events'] = newEvents;
        }
      }
      setState(() {
        _revision = (d['game_revision'] as num).toInt();
        _half = (d['half_minutes'] as num).toInt();
        _initialized = d['initialized'] == true;
        _canManage = d['can_manage'] == true;
        _confirmed = d['confirmed'] == true;
        _stale = d['stale'] == true;
        if (!conflict) {
          _groups = fresh;
        }
        _draftConflict = conflict;
        _dirty = keep;
        _hasLoaded = true;
      });
    } catch (e) {
      debugPrint('Ordine eventi: $e');
      if (mounted && ticket == _ticket) {
        setState(() {
          _canManage = false;
          _error = 'Aggiornamento dell’ordine non riuscito. La bozza locale è conservata.';
        });
      }
    } finally {
      if (mounted && ticket == _ticket) {
        setState(() {
          _loading = false;
          _syncing = false;
        });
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
          'Scartare modifiche locali?',
          'Le frecce modificano l’ordine locale finché non premi Conferma ordine.',
        )) {
      return;
    }
    if (mounted) {
      await _load();
    }
  }

  Future<void> _save() async {
    if (_busy || _syncing || _draftConflict) {
      return;
    }
    setState(() => _busy = true);
    try {
      if (!await _confirm(
        'Confermare l’ordine degli eventi?',
        'Sarà salvato l’ordine mostrato per tutti i gruppi. Non conferma il risultato né le statistiche.',
      )) {
        return;
      }
      final orders = <String, dynamic>{
        for (final g in _groups)
          g['key'] as String: (g['events'] as List)
              .map((e) => (e as Map)['ref'])
              .toList(),
      };
      if (!mounted) {
        return;
      }
      await matchGuardedRpc(
        _client,
        context,
        this,
        'match_timeline_order_save',
        params: {
          'p_match_id': widget.matchId,
          'p_expected_game_revision': _revision,
          'p_orders': orders,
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
      debugPrint('Ordine eventi034: $e');
      if (mounted) {
        setState(
          () => _error = e.code == 'PT409'
              ? 'Consuntivo cambiato. Ricarica e ricontrolla tutti i gruppi.'
              : e.code == '22023'
              ? e.message
              : 'Operazione non confermata. Verifica permessi e connessione.',
        );
      }
    } catch (e) {
      debugPrint('Ordine eventi034: $e');
      if (mounted) {
        setState(
          () => _error = 'Risposta non confermata. Ricarica per verificare prima di riprovare.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        await _drainSync();
      }
    }
  }

  String _time(Map<String, dynamic> g) {
    final period = (g['period'] as num).toInt(),
        local = (g['period_minute'] as num).toInt(),
        extra = (g['extra_minute'] as num).toInt();
    if (period == 2 && local == 0 && extra == 0) {
      return 'Intervallo';
    }
    return '${period}T · ${(period - 1) * _half + local}${extra > 0 ? '+$extra' : ''}′';
  }

  void _move(List<Map<String, dynamic>> events, int from, int to) {
    setState(() {
      final e = events.removeAt(from);
      events.insert(to, e);
      _dirty = true;
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Divider(height: 32),
      Text(
        'Ordine eventi nello stesso minuto',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (!_loading && _canManage && _groups.isNotEmpty)
            FilledButton.icon(
              onPressed:
                  _busy ||
                      _syncing ||
                      _draftConflict ||
                      (_confirmed && !_dirty) ||
                      _groups.any((g) => g['stable_refs'] != true)
                  ? null
                  : _save,
              icon: const Icon(Icons.checklist),
              label: const Text('Conferma ordine'),
            ),
          TextButton.icon(
            onPressed: _loading || _busy || _syncing ? null : _reload,
            icon: const Icon(Icons.refresh),
            label: const Text('Ricarica'),
          ),
        ],
      ),
      if (_syncing && !_loading) const LinearProgressIndicator(),
      if (_loading)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        )
      else ...[
        if (_draftConflict)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Gli eventi del gruppo sono cambiati. La vecchia bozza non è stata cancellata, ma non può essere salvata. Premi Ricarica e conferma lo scarto per riordinare gli eventi attuali.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (!_initialized) const Text('Avvia prima il consuntivo.'),
        if (_initialized && _groups.isEmpty)
          const Text('Non ci sono eventi nello stesso minuto da ordinare.'),
        if (_groups.isNotEmpty) ...[
          Text(
            _dirty
                ? 'Modifiche non salvate.'
                : _confirmed
                ? 'Ordine confermato per la revisione attuale.'
                : _stale
                ? 'Consuntivo modificato: ricontrolla e conferma di nuovo.'
                : 'Controlla le sequenze e conferma l’ordine, anche se è già corretto.',
          ),
          const SizedBox(height: 8),
          const Text(
            'Gli eventi sono in ordine dall’alto verso il basso: quello in alto è avvenuto per primo. Usa le frecce per riordinarli.',
          ),
          ..._groups.map((g) {
            final events = g['events'] as List<Map<String, dynamic>>;
            return Card(
              child: ExpansionTile(
                key: ValueKey(g['key']),
                initiallyExpanded: true,
                title: Text(_time(g)),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  if (g['stable_refs'] != true)
                    const Text(
                      'Alcuni cambi sono stati registrati con una versione precedente dell’app. Apri Modifica su ciascuno, salvalo senza cambiare i dati e poi ricarica questo pannello.',
                    ),
                  ...events.asMap().entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('${entry.key + 1}. ${entry.value['label']}'),
                          if (_canManage)
                            Wrap(
                              children: [
                                IconButton(
                                  tooltip: 'Prima',
                                  onPressed: _busy || entry.key == 0
                                      ? null
                                      : () => _move(
                                          events,
                                          entry.key,
                                          entry.key - 1,
                                        ),
                                  icon: const Icon(Icons.arrow_upward),
                                ),
                                IconButton(
                                  tooltip: 'Dopo',
                                  onPressed:
                                      _busy || entry.key == events.length - 1
                                      ? null
                                      : () => _move(
                                          events,
                                          entry.key,
                                          entry.key + 1,
                                        ),
                                  icon: const Icon(Icons.arrow_downward),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          const Text(
            'Puoi confermare l’ordine anche prima del risultato: le bozze del punteggio vengono conservate. Dopo la conferma, premi Ricalcola anteprima nel pannello Presenze.',
          ),
        ],
      ],
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      const SizedBox(height: 12),
      const Text(
        'Confermare una sequenza non rende valido un evento impossibile: l’anteprima verifica comunque presenza, entrate, uscite ed espulsioni.',
      ),
    ],
  );
}
