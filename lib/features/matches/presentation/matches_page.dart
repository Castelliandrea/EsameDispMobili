import 'match_detail_sections.dart';
import 'match_edit_guard.dart';

import 'package:flutter/material.dart';

import '../data/matches_repository.dart';
import 'match_editor.dart';

class MatchesPage extends StatefulWidget {
  const MatchesPage({super.key, required this.seasonId});

  final String seasonId;

  @override
  State<MatchesPage> createState() => _MatchesPageState();
}

class _MatchesPageState extends State<MatchesPage> {
  final _repo = MatchesRepository();

  late DateTime _from;
  late DateTime _to;

  bool _loading = true;
  bool _canManage = false;
  bool _hasMore = false;

  String? _error;
  String? _selected;

  String _status = '';
  String _competition = '';

  int _filterReset = 0;

  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _competitions = [];
  Map<String, Map<String, dynamic>> _scores = {};

  int _ticket = 0;

  @override
  void initState() {
    super.initState();

    final today = DateUtils.dateOnly(DateTime.now());
    _from = today.subtract(const Duration(days: 30));
    _to = today.add(const Duration(days: 90));

    _load();
  }

  @override
  void didUpdateWidget(covariant MatchesPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.seasonId != widget.seasonId) {
      _selected = null;
      _competition = '';
      _load();
    }
  }

  Future<void> _load() async {
    if (!await matchMayLeave(context)) {
      return;
    }

    if (!mounted) {
      return;
    }

    final ticket = ++_ticket;

    setState(() {
      _loading = true;
      _error = null;
      _canManage = false;
    });

    try {
      final data = await _repo.list(widget.seasonId, _from, _to);
      final scores = await _loadScores();

      if (mounted && ticket == _ticket) {
        setState(() {
          _items = (data['items'] as List)
              .map((value) => Map<String, dynamic>.from(value as Map))
              .toList();

          _competitions = (data['competitions'] as List)
              .map((value) => Map<String, dynamic>.from(value as Map))
              .toList();

          _canManage = data['can_manage'] == true;
          _hasMore = data['has_more'] == true;
          _scores = scores;

          if (!_items.any((item) => item['id'] == _selected)) {
            _selected = null;
          }
        });
      }
    } catch (error) {
      debugPrint('Elenco partite: $error');

      if (mounted && ticket == _ticket) {
        setState(
          () => _error = 'Partite non disponibili. Verifica la connessione e l’incarico, poi riprova.',
        );
      }
    } finally {
      if (mounted && ticket == _ticket) {
        setState(() => _loading = false);
      }
    }
  }

  Future<Map<String, Map<String, dynamic>>> _loadScores() {
    return _repo.scores(widget.seasonId, _from, _to);
  }

  /// Aggiorna l'elenco dopo un salvataggio nel dettaglio, senza smontare
  /// il dettaglio né azzerare la sottoscheda selezionata.
  Future<void> _refreshListAfterDetailChange() async {
    if (_loading) {
      return;
    }

    final ticket = ++_ticket;

    try {
      final data = await _repo.list(widget.seasonId, _from, _to);
      final scores = await _loadScores();

      if (!mounted || ticket != _ticket) {
        return;
      }

      final updatedItems = (data['items'] as List)
          .map((value) => Map<String, dynamic>.from(value as Map))
          .toList();

      final updatedCompetitions = (data['competitions'] as List)
          .map((value) => Map<String, dynamic>.from(value as Map))
          .toList();

      setState(() {
        _items = updatedItems;
        _competitions = updatedCompetitions;
        _canManage = data['can_manage'] == true;
        _hasMore = data['has_more'] == true;
        _scores = scores;

        if (!_items.any((item) => item['id'] == _selected)) {
          _selected = null;
        }
      });
    } catch (error) {
      debugPrint('Aggiornamento elenco dopo salvataggio: $error');

      if (mounted && ticket == _ticket) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Elenco non aggiornato. Il salvataggio può essere riuscito: '
              'usa Ricarica per verificare, senza ripeterlo.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _create() async {
    if (!await matchMayLeave(context)) {
      return;
    }

    if (!mounted) {
      return;
    }

    final saved = await showMatchEditor(
      context,
      seasonId: widget.seasonId,
      competitions: _competitions,
    );

    if (saved == true && mounted) {
      await _load();
    }
  }

  Future<void> _newCompetition() async {
    if (!await matchMayLeave(context)) {
      return;
    }

    if (!mounted) {
      return;
    }

    final saved = await showCompetitionEditor(context, widget.seasonId);

    if (saved == true && mounted) {
      await _load();
    }
  }

  Future<void> _period() async {
    if (!await matchMayLeave(context)) {
      return;
    }

    if (!mounted) {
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
        const SnackBar(content: Text('Massimo 367 giorni inclusi.')),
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

  Future<void> _open(Map<String, dynamic> match, bool wide) async {
    if (wide && _selected == match['id']) {
      return;
    }

    if (!await matchMayLeave(context) || !mounted) {
      return;
    }

    if (wide) {
      setState(() => _selected = match['id'] as String);
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Dettaglio partita')),
          body: SafeArea(
            child: SectionedMatchDetail(
              key: ValueKey(match['id']),
              id: match['id'] as String,
              onChanged: _refreshListAfterDetailChange,
            ),
          ),
        ),
      ),
    );

    if (mounted) {
      await _load();
    }
  }

  Widget _matchMessage({
    required IconData icon,
    required String title,
    required String message,
    bool loading = false,
    bool isError = false,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 96),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (loading)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(),
                    )
                  else
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: isError
                          ? colors.errorContainer
                          : colors.primaryContainer,
                      foregroundColor: isError
                          ? colors.onErrorContainer
                          : colors.onPrimaryContainer,
                      child: Icon(icon, size: 32),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: onAction,
                      icon: const Icon(Icons.refresh),
                      label: Text(actionLabel),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _matchCard(Map<String, dynamic> match, bool wide) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selected = wide && match['id'] == _selected;
    final isHome = match['is_home'] == true;

    final opponent = match['opponent_name']?.toString().trim() ?? '';
    final competition = match['competition_name']?.toString().trim() ?? '';
    final resultLabel = matchResultLabel(match['status'], _scores[match['id']]);

    final statusIcon = switch (match['status']) {
      'scheduled' => Icons.schedule_outlined,
      'played' => Icons.check_circle_outline,
      'postponed' => Icons.update_outlined,
      'cancelled' => Icons.cancel_outlined,
      _ => Icons.info_outline,
    };

    Widget badge(IconData icon, String label) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? colors.surface : colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: colors.onSurfaceVariant),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: selected ? colors.primaryContainer : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? colors.primary : colors.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(match, wide),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      opponent.isEmpty
                          ? 'Avversario non disponibile'
                          : opponent,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? colors.onPrimaryContainer
                            : colors.onSurface,
                      ),
                    ),
                  ),
                  if (resultLabel != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      resultLabel,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: match['status'] == 'scheduled'
                            ? colors.onSurfaceVariant
                            : (selected
                                  ? colors.onPrimaryContainer
                                  : colors.primary),
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Icon(
                    selected ? Icons.check_circle : Icons.chevron_right,
                    color: selected
                        ? colors.onPrimaryContainer
                        : colors.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '${matchDateLabel(match['match_date'])} · '
                '${matchTimeLabel(match['kickoff_time'])}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: selected
                      ? colors.onPrimaryContainer
                      : colors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                competition.isEmpty ? 'Senza competizione' : competition,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: selected
                      ? colors.onPrimaryContainer
                      : colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  badge(
                    isHome
                        ? Icons.home_outlined
                        : Icons.directions_bus_outlined,
                    isHome ? 'Casa' : 'Trasferta',
                  ),
                  badge(statusIcon, matchStatusLabel(match['status'])),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _resetFilters() async {
    if (_loading || (_status.isEmpty && _competition.isEmpty)) {
      return;
    }

    if (!await matchMayLeave(context) || !mounted) {
      return;
    }

    setState(() {
      _status = '';
      _competition = '';
      _filterReset++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final visible = _items
        .where(
          (match) =>
              (_status.isEmpty || match['status'] == _status) &&
              (_competition.isEmpty || match['competition_id'] == _competition),
        )
        .toList();

    final selectedVisible = visible.any((match) => match['id'] == _selected);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Partite'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            tooltip: 'Ricarica',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: _canManage && !_loading
          ? FloatingActionButton.extended(
              onPressed: _create,
              icon: const Icon(Icons.add),
              label: const Text('Nuova partita'),
            )
          : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: _loading ? null : _period,
                    icon: const Icon(Icons.date_range, size: 18),
                    label: Text(
                      '${matchDateLabel(matchDateValue(_from))} — '
                      '${matchDateLabel(matchDateValue(_to))}',
                    ),
                  ),
                  SizedBox(
                    width: 140,
                    child: DropdownButtonFormField<String>(
                      key: ValueKey<String>('status_${_status}_$_filterReset'),
                      initialValue: _status,
                      isExpanded: true,
                      isDense: true,
                      decoration: const InputDecoration(
                        labelText: 'Stato',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(value: '', child: Text('Tutti')),
                        DropdownMenuItem(
                          value: 'scheduled',
                          child: Text('Programmate'),
                        ),
                        DropdownMenuItem(
                          value: 'played',
                          child: Text('Giocate'),
                        ),
                        DropdownMenuItem(
                          value: 'postponed',
                          child: Text('Rinviate'),
                        ),
                        DropdownMenuItem(
                          value: 'cancelled',
                          child: Text('Annullate'),
                        ),
                      ],
                      onChanged: (value) async {
                        if (await matchMayLeave(context) && mounted) {
                          setState(() => _status = value ?? '');
                        } else if (mounted) {
                          setState(() => _filterReset++);
                        }
                      },
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: DropdownButtonFormField<String>(
                      key: ValueKey<String>(
                        'competition_${_competition}_'
                        '${_competitions.length}_$_filterReset',
                      ),
                      initialValue: _competition,
                      isExpanded: true,
                      isDense: true,
                      decoration: const InputDecoration(
                        labelText: 'Competizione',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(value: '', child: Text('Tutte')),
                        ..._competitions.map(
                          (competition) => DropdownMenuItem(
                            value: competition['id'] as String,
                            child: Text(
                              competition['name'],
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (value) async {
                        if (await matchMayLeave(context) && mounted) {
                          setState(() => _competition = value ?? '');
                        } else if (mounted) {
                          setState(() => _filterReset++);
                        }
                      },
                    ),
                  ),
                  if (_canManage && !_loading)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: _newCompetition,
                      icon: const Icon(Icons.emoji_events_outlined, size: 18),
                      label: const Text('Nuova competizione'),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (_hasMore)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Prime 200 partite del periodo: restringi le date. '
                    'I filtri agiscono sui risultati caricati.',
                  ),
                ),
              if (!_loading && _error == null) ...[
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Visualizzate: ${visible.length} '
                      'su ${_items.length} caricate',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    if (_status.isNotEmpty || _competition.isNotEmpty)
                      TextButton.icon(
                        onPressed: _resetFilters,
                        icon: const Icon(Icons.filter_alt_off_outlined),
                        label: const Text('Azzera filtri'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              Expanded(
                child: _loading
                    ? _matchMessage(
                        icon: Icons.sports_soccer_outlined,
                        title: 'Caricamento partite…',
                        message:
                            'Recupero delle partite del periodo selezionato.',
                        loading: true,
                      )
                    : _error != null
                    ? _matchMessage(
                        icon: Icons.error_outline,
                        title: 'Partite non disponibili',
                        message: _error!,
                        isError: true,
                        actionLabel: 'Riprova',
                        onAction: _load,
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth >= 1000;

                          final list = visible.isEmpty
                              ? _matchMessage(
                                  icon: Icons.event_busy_outlined,
                                  title: 'Nessuna partita trovata',
                                  message: _items.isEmpty
                                      ? 'Non ci sono partite nel periodo selezionato. '
                                            'Prova a cambiare le date usando il pulsante in alto.'
                                      : 'Nessuna delle partite caricate corrisponde ai filtri. '
                                            'Prova a selezionare “Tutti” nello stato '
                                            'e “Tutte” nella competizione.',
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.only(bottom: 100),
                                  itemCount: visible.length,
                                  itemBuilder: (context, index) {
                                    final match = visible[index];
                                    return _matchCard(match, wide);
                                  },
                                );

                          if (!wide) {
                            return list;
                          }

                          return Row(
                            children: [
                              SizedBox(width: 300, child: list),
                              const SizedBox(width: 12),
                              Expanded(
                                child: selectedVisible
                                    ? SectionedMatchDetail(
                                        key: ValueKey(_selected),
                                        id: _selected!,
                                        onChanged:
                                            _refreshListAfterDetailChange,
                                      )
                                    : _matchMessage(
                                        icon: Icons.touch_app_outlined,
                                        title: 'Seleziona una partita',
                                        message:
                                            'Apri una partita dall’elenco a sinistra '
                                            'per consultarne le sezioni disponibili.',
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
