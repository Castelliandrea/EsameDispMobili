import 'match_edit_guard.dart';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MatchResultPanel extends StatefulWidget {
  const MatchResultPanel({
    super.key,
    required this.matchId,
    required this.onChanged,
  });
  final String matchId;
  final Future<void> Function() onChanged;
  @override
  State<MatchResultPanel> createState() => _ResultState();
}

class _ResultState extends State<MatchResultPanel>
    with MatchEditTracking<MatchResultPanel> {
  @override
  bool get hasUnsavedMatchEdits => _dirty || _complete;
  @override
  String get matchEditLabel => 'Risultato';
  bool _hasLoaded = false,
      _syncing = false,
      _syncPending = false,
      _pendingGoalReset = false;
  @override
  Future<void> onMatchDataChanged(String function) async {
    final reset = function.startsWith('match_goal_');
    if (_busy) {
      _syncPending = true;
      _pendingGoalReset = _pendingGoalReset || reset;
      return;
    }
    await _load(preserveDraft: true, resetGoalAck: reset);
  }

  Future<void> _drainSync() async {
    if (!mounted || !_syncPending) {
      return;
    }
    final reset = _pendingGoalReset;
    _syncPending = false;
    _pendingGoalReset = false;
    await _load(preserveDraft: true, resetGoalAck: reset);
  }

  final _client = Supabase.instance.client;
  final _form = GlobalKey<FormState>();
  final _own = TextEditingController(), _opp = TextEditingController();
  bool _loading = true,
      _busy = false,
      _canManage = false,
      _initialized = false,
      _confirmed = false,
      _stale = false,
      _complete = false,
      _dirty = false,
      _finalized = false;
  int _revision = 0, _registeredOwn = 0, _registeredOpp = 0, _ticket = 0;
  String? _error;
  List<String> _issues = [], _warnings = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant MatchResultPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.matchId != widget.matchId) {
      _load();
    }
  }

  @override
  void dispose() {
    _own.dispose();
    _opp.dispose();
    super.dispose();
  }

  Future<void> _load({
    bool preserveDraft = false,
    bool resetGoalAck = false,
  }) async {
    final ticket = ++_ticket;
    setState(() {
      _loading = !_hasLoaded;
      _syncing = true;
      _error = null;
      if (!_hasLoaded) {
        _canManage = false;
      }
    });
    try {
      final raw = await matchGuardedRpc(
        _client,
        context,
        this,
        'match_result_get',
        params: {'p_match_id': widget.matchId},
      );
      if (!mounted || ticket != _ticket) {
        return;
      }
      final d = Map<String, dynamic>.from(raw as Map);
      // Valuta la bozza al ritorno della richiesta: conserva anche digitazioni durante il refresh.
      final keep = preserveDraft && (_dirty || _complete);
      setState(() {
        _initialized = d['initialized'] == true;
        _canManage = d['can_manage'] == true;
        _confirmed = d['confirmed'] == true;
        _stale = d['stale'] == true;
        _finalized = d['statistics_finalized'] == true;
        _revision = (d['game_revision'] as num).toInt();
        _registeredOwn = (d['own_goals_registered'] as num).toInt();
        _registeredOpp = (d['opponent_goals_registered'] as num).toInt();
        if (!keep) {
          final own = d['last_own_goals']?.toString() ?? '',
              opp = d['last_opponent_goals']?.toString() ?? '';
          if (_own.text != own) {
            _own.text = own;
          }
          if (_opp.text != opp) {
            _opp.text = opp;
          }
          _complete = false;
          _dirty = false;
        }
        if (resetGoalAck) {
          _complete = false;
        }
        _issues = (d['issues'] as List).map((x) => x.toString()).toList();
        _warnings = (d['warnings'] as List).map((x) => x.toString()).toList();
        _hasLoaded = true;
      });
    } catch (e) {
      debugPrint('Risultato: $e');
      if (mounted && ticket == _ticket) {
        setState(() {
          _canManage = false;
          _error = 'Aggiornamento del risultato non riuscito. I campi locali sono conservati.';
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
    if ((_dirty || _complete) &&
        !await _confirm(
          'Scartare i dati non salvati?',
          'I punteggi inseriti e la dichiarazione di completezza saranno ricaricati dal database.',
        )) {
      return;
    }
    if (mounted) {
      await _load();
    }
  }

  String? _score(String? v) {
    final n = int.tryParse(v?.trim() ?? '');
    return n == null || n < 0 || n > 99 ? 'Inserisci da 0 a 99' : null;
  }

  Future<void> _save() async {
    if (_busy || _syncing || !_form.currentState!.validate()) {
      return;
    }
    if (!_complete) {
      setState(
        () => _error = 'Conferma prima che tutti i gol siano stati registrati.',
      );
      return;
    }
    final own = int.parse(_own.text.trim()), opp = int.parse(_opp.text.trim());
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!await _confirm(
        'Confermare il risultato $own — $opp?',
        'Ordine: nostra squadra — avversari. Confermi il punteggio e che tutti i gol siano stati registrati. Il risultato deve coincidere con il tabellino.',
      )) {
        return;
      }
      if (!mounted) {
        return;
      }
      await matchGuardedRpc(
        _client,
        context,
        this,
        'match_result_confirm',
        params: {
          'p_match_id': widget.matchId,
          'p_expected_game_revision': _revision,
          'p_own_goals': own,
          'p_opponent_goals': opp,
          'p_goal_log_complete': true,
        },
      );
      if (mounted) {
        setState(() {
          _dirty = false;
          _complete = false;
        });
        await widget.onChanged();
        if (mounted) {
          await _load();
        }
      }
    } on PostgrestException catch (e) {
      debugPrint('Risultato035: $e');
      if (mounted) {
        setState(
          () => _error = e.code == 'PT409'
              ? 'Consuntivo cambiato. Ricarica e verifica il punteggio.'
              : e.code == '22023'
              ? e.message
              : 'Operazione non confermata. Verifica incarico e connessione.',
        );
      }
    } catch (e) {
      debugPrint('Risultato035: $e');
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

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Divider(height: 32),
      Text('Conferma risultato', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (!_loading && _canManage)
            FilledButton.icon(
              onPressed: _busy || _syncing || (_confirmed && !_dirty)
                  ? null
                  : _save,
              icon: const Icon(Icons.fact_check_outlined),
              label: const Text('Conferma risultato'),
            ),
          TextButton.icon(
            onPressed: _busy || _loading || _syncing ? null : _reload,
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
      else if (!_initialized)
        const Text('Avvia prima il consuntivo.')
      else ...[
        Text(
          'Gol registrati: $_registeredOwn — $_registeredOpp',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const Text(
          'Ordine sempre nostra squadra — avversari, anche in trasferta. Puoi compilare il punteggio e poi confermare l’ordine senza perdere i campi locali.',
        ),
        const SizedBox(height: 12),
        Text(
          _confirmed
              ? 'Punteggio confermato per la revisione attuale.'
              : _stale
              ? 'Consuntivo modificato: il risultato richiede nuova conferma.'
              : 'Risultato non ancora confermato.',
        ),
        const SizedBox(height: 12),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _own,
                enabled: _canManage && !_busy,
                keyboardType: TextInputType.number,
                validator: _score,
                decoration: const InputDecoration(
                  labelText: 'Gol della nostra squadra',
                ),
                onChanged: (_) => setState(() => _dirty = true),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _opp,
                enabled: _canManage && !_busy,
                keyboardType: TextInputType.number,
                validator: _score,
                decoration: const InputDecoration(
                  labelText: 'Gol degli avversari',
                ),
                onChanged: (_) => setState(() => _dirty = true),
              ),
            ],
          ),
        ),
        if (_canManage)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _complete,
            onChanged: _busy
                ? null
                : (v) => setState(() => _complete = v == true),
            title: const Text(
              'Confermo che tutti i gol sono stati registrati.',
            ),
            subtitle: const Text(
              'Per uno 0–0, confermo esplicitamente che la partita è terminata senza reti.',
            ),
          ),
        if (_issues.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Controlli del tabellino',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          ..._issues.map(
            (s) => Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '• $s',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
          const Text(
            'Puoi confermare il solo punteggio se coincide con il tabellino. Queste anomalie non vengono risolte dalla conferma.',
          ),
        ],
        if (_warnings.isNotEmpty) ...[
          const SizedBox(height: 12),
          ..._warnings.map((s) => Text('Avvertenza: $s')),
        ],
        const SizedBox(height: 12),
        Text(
          _finalized ? 'Statistiche già finalizzate.' : 'Statistiche non ancora finalizzate: presenze, minuti e rendimento non vengono aggiornati da questa operazione.',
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
    ],
  );
}
