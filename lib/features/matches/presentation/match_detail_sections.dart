import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;

import '../data/matches_repository.dart';
import 'match_editor.dart';
import 'match_edit_guard.dart';
import 'match_callups_panel.dart';
import 'match_lineup_panel.dart';
import 'match_tactical_plan_panel.dart';
import 'match_goals_panel.dart';
import 'match_cards_panel.dart';
import 'match_substitutions_panel.dart';
import 'match_timeline_order_panel.dart';
import 'match_starting_lineup_correction_panel.dart';
import 'match_presence_panel.dart';
import 'match_result_panel.dart';

enum _Section {
  information('Informazioni'),
  callups('Convocati'),
  lineup('Formazione'),
  tactical('Capitano e piazzati'),
  goals('Gol'),
  cards('Cartellini'),
  substitutions('Sostituzioni'),
  timeline('Ordine eventi'),
  presence('Presenze e minuti'),
  result('Risultato');

  const _Section(this.label);
  final String label;
}

const _groupNames = ['Informazioni', 'Preparazione', 'Eventi', 'Verifiche'];

const _groups = <List<_Section>>[
  [_Section.information],
  [_Section.callups, _Section.lineup, _Section.tactical],
  [_Section.goals, _Section.cards, _Section.substitutions],
  [_Section.timeline, _Section.presence, _Section.result],
];

class SectionedMatchDetail extends StatefulWidget {
  const SectionedMatchDetail({
    super.key,
    required this.id,
    required this.onChanged,
  });

  final String id;
  final Future<void> Function() onChanged;

  @override
  State<SectionedMatchDetail> createState() => _SectionedMatchDetailState();
}

class _SectionedMatchDetailState extends State<SectionedMatchDetail> {
  final _repo = MatchesRepository();
  final _editGuard = MatchEditController();
  final _subIndices = <int>[0, 0, 0, 0];
  final _offsets = <_Section, double>{};

  Map<String, dynamic>? _item;
  Map<String, dynamic>? _score;
  List<Map<String, dynamic>> _competitions = [];

  bool _loading = false;
  bool _switching = false;
  bool _canManage = false;
  String? _error;

  int _request = 0;
  int _group = 0;

  _Section get _section => _groups[_group][_subIndices[_group]];

  @override
  void initState() {
    super.initState();
    MatchEditRegistry.controllers.add(_editGuard);
    _load();
  }

  @override
  void dispose() {
    _request++;
    _editGuard.dispose();
    super.dispose();
  }

  Future<void> _load({bool notifyList = false}) async {
    if (_loading) {
      return;
    }

    final request = ++_request;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _repo.detail(widget.id);
      final score = await _repo.score(widget.id);

      if (!mounted || request != _request) {
        return;
      }

      final item = Map<String, dynamic>.from(data['item'] as Map);

      final competitions = (data['competitions'] as List)
          .map((value) => Map<String, dynamic>.from(value as Map))
          .toList();

      setState(() {
        _item = item;
        _score = score;
        _competitions = competitions;
        _canManage = data['can_manage'] == true;
      });

      if (notifyList && mounted) {
        await widget.onChanged();
      }
    } catch (error) {
      debugPrint('Aggiornamento dettaglio a schede: $error');

      if (mounted && request == _request) {
        setState(() {
          _error = _item == null
              ? 'Dettaglio non disponibile. '
                    'Controlla la connessione e riprova.'
              : 'Aggiornamento del dettaglio non riuscito. '
                    'Un salvataggio già eseguito può essere riuscito: '
                    'ricarica per verificare prima di ripetere operazioni.';
        });
      }
    } finally {
      if (mounted && request == _request) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _panelChanged() async {
    if (!mounted) {
      return;
    }
    await _load(notifyList: true);
  }

  Future<void> _retry() async {
    if (_loading || !await matchMayLeave(context)) {
      return;
    }
    if (!mounted) {
      return;
    }
    await _load();
  }

  Future<void> _edit() async {
    if (_loading || !await matchMayLeave(context)) {
      return;
    }
    if (!mounted) {
      return;
    }

    final item = _item;
    if (item == null) {
      return;
    }

    final saved = await showMatchEditor(
      context,
      seasonId: item['season_id'] as String,
      competitions: _competitions,
      initial: item,
    );

    if (saved == true && mounted) {
      await _load(notifyList: true);
    }
  }

  Future<void> _select(int group, int subIndex) async {
    if (_switching ||
        _loading ||
        (group == _group && subIndex == _subIndices[_group])) {
      return;
    }

    setState(() => _switching = true);

    try {
      final allowed = await matchMayLeave(context);

      if (!mounted || !allowed) {
        return;
      }

      FocusManager.instance.primaryFocus?.unfocus();

      setState(() {
        _group = group;
        _subIndices[group] = subIndex;
      });
    } catch (error) {
      debugPrint('Cambio sottoscheda: $error');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cambio scheda non riuscito. Riprova.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _switching = false);
      }
    }
  }

  Widget _field(String label, Object? value) {
    final text = value?.toString().trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          SelectableText(text == null || text.isEmpty ? '—' : text),
        ],
      ),
    );
  }

  Widget _information(Map<String, dynamic> item) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Informazioni partita',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        if (_canManage) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: _loading ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Modifica partita'),
            ),
          ),
          const SizedBox(height: 16),
        ],
        _field('Avversario', item['opponent_name']),
        _field(
          'Data e ora',
          '${matchDateLabel(item['match_date'])} · '
              '${matchTimeLabel(item['kickoff_time'])}',
        ),
        _field('Campo', item['is_home'] == true ? 'Casa' : 'Trasferta'),
        _field('Luogo', item['location']),
        _field('Competizione', item['competition_name']),
        _field('Stato', matchStatusLabel(item['status'])),
        _field('Durata tempi', '${item['half_duration_minutes']} min ciascuno'),
        _field(
          'Recuperi',
          'Primo: ${item['extra_time_1']} min · '
              'Secondo: ${item['extra_time_2']} min',
        ),
        _field('Note interne staff', item['notes']),
      ],
    );
  }

  Widget _panel(Map<String, dynamic> item, _Section section) {
    final id = item['id'] as String;

    switch (section) {
      case _Section.information:
        return _information(item);

      case _Section.callups:
        return MatchCallupsPanel(
          key: ValueKey('callups:$id'),
          matchId: id,
          onChanged: _panelChanged,
        );

      case _Section.lineup:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MatchLineupPanel(
              key: ValueKey('lineup:$id'),
              matchId: id,
              onChanged: _panelChanged,
            ),
            const SizedBox(height: 16),
            MatchStartingLineupCorrectionPanel(
              key: ValueKey('initial-correction:$id'),
              matchId: id,
              onChanged: _panelChanged,
            ),
          ],
        );

      case _Section.tactical:
        return MatchTacticalPlanPanel(
          key: ValueKey('tactical:$id'),
          matchId: id,
          onChanged: _panelChanged,
        );

      case _Section.goals:
        return MatchGoalsPanel(
          key: ValueKey('goals:$id'),
          matchId: id,
          onChanged: _panelChanged,
        );

      case _Section.cards:
        return MatchCardsPanel(
          key: ValueKey('cards:$id'),
          matchId: id,
          onChanged: _panelChanged,
        );

      case _Section.substitutions:
        return MatchSubstitutionsPanel(
          key: ValueKey('substitutions:$id'),
          matchId: id,
          onChanged: _panelChanged,
        );

      case _Section.timeline:
        return MatchTimelineOrderPanel(
          key: ValueKey('timeline:$id'),
          matchId: id,
          onChanged: _panelChanged,
        );

      case _Section.presence:
        return MatchPresencePanel(
          key: ValueKey('presence:$id'),
          matchId: id,
          onChanged: _panelChanged,
        );

      case _Section.result:
        return MatchResultPanel(
          key: ValueKey('result:$id'),
          matchId: id,
          onChanged: _panelChanged,
        );
    }
  }

  Widget _choices({required bool main}) {
    final labels = main
        ? _groupNames
        : _groups[_group].map((section) => section.label).toList();

    return SizedBox(
      height: 36,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: List.generate(
            labels.length,
            (index) => Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(
                  labels[index],
                  style: const TextStyle(fontSize: 13),
                ),
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                selected: index == (main ? _group : _subIndices[_group]),
                onSelected: _loading || _switching
                    ? null
                    : (_) async {
                        await _select(
                          main ? index : _group,
                          main ? _subIndices[index] : index,
                        );
                      },
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;

    if (item == null) {
      if (_loading) {
        return const Center(child: CircularProgressIndicator());
      }

      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error ?? 'Partita non disponibile.'),
              TextButton(onPressed: _retry, child: const Text('Riprova')),
            ],
          ),
        ),
      );
    }

    return MatchEditScope(
      controller: _editGuard,
      child: AnimatedBuilder(
        animation: _editGuard,
        builder: (context, _) => PopScope<Object?>(
          canPop: !_editGuard.hasPending && _editGuard.busyOwner == null,
          onPopInvokedWithResult: (didPop, result) async {
            if (!didPop && mounted) {
              await matchMayLeave(context);
            }
          },
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact =
                  constraints.maxHeight < 440 ||
                  MediaQuery.viewInsetsOf(context).bottom > 0;
              final section = _section;
              final resultLabel = matchResultLabel(item['status'], _score);

              return AbsorbPointer(
                absorbing: _loading || _switching,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 2, 8, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Contro ${item['opponent_name']}',
                              maxLines: compact ? 1 : 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          if (resultLabel != null)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Text(
                                resultLabel,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: item['status'] == 'scheduled'
                                          ? Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant
                                          : Theme.of(context)
                                                .colorScheme
                                                .primary,
                                    ),
                              ),
                            ),
                          if (_editGuard.hasPending)
                            const Tooltip(
                              message:
                                  'Modifiche non salvate: salva '
                                  'o usa Ricarica nel pannello '
                                  'prima di cambiare scheda.',
                              child: Padding(
                                padding: EdgeInsets.all(8),
                                child: Icon(Icons.edit_note),
                              ),
                            ),
                          if (_canManage)
                            IconButton(
                              tooltip: 'Modifica informazioni partita',
                              onPressed: _loading ? null : _edit,
                              icon: const Icon(Icons.edit_outlined),
                            ),
                        ],
                      ),
                    ),
                    if (!compact)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          '${matchDateLabel(item['match_date'])} · '
                          '${matchTimeLabel(item['kickoff_time'])} · '
                          '${item['is_home'] == true ? 'Casa' : 'Trasferta'} · '
                          '${matchStatusLabel(item['status'])}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    SizedBox(
                      height: 3,
                      child: _loading ? const LinearProgressIndicator() : null,
                    ),
                    _choices(main: true),
                    if (_groups[_group].length > 1) _choices(main: false),
                    const Divider(height: 1),
                    Expanded(
                      child: _SectionScroll(
                        key: ValueKey('${widget.id}:${section.name}'),
                        section: section,
                        offsets: _offsets,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_error != null) ...[
                              Text(
                                _error!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton(
                                  onPressed: _retry,
                                  child: const Text('Riprova aggiornamento'),
                                ),
                              ),
                            ],
                            _panel(item, section),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SectionScroll extends StatefulWidget {
  const _SectionScroll({
    super.key,
    required this.section,
    required this.offsets,
    required this.child,
  });

  final _Section section;
  final Map<_Section, double> offsets;
  final Widget child;

  @override
  State<_SectionScroll> createState() => _SectionScrollState();
}

class _SectionScrollState extends State<_SectionScroll> {
  final _scroll = ScrollController(keepScrollOffset: false);
  bool _userScrolling = false;
  bool _restoreScheduled = false;

  @override
  void initState() {
    super.initState();
    _scheduleRestore();
  }

  void _scheduleRestore() {
    if (_restoreScheduled) {
      return;
    }

    _restoreScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _restoreScheduled = false;

      if (!mounted || !_scroll.hasClients || _userScrolling) {
        return;
      }

      final position = _scroll.position;
      if (!position.hasContentDimensions) {
        return;
      }

      final desired = widget.offsets[widget.section] ?? 0;
      final target = desired.clamp(0.0, position.maxScrollExtent).toDouble();

      if ((position.pixels - target).abs() > 1) {
        _scroll.jumpTo(target);
      }
    });
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) {
      return false;
    }

    if (notification is UserScrollNotification) {
      _userScrolling = notification.direction != ScrollDirection.idle;
    }

    if (_userScrolling && notification is ScrollUpdateNotification) {
      widget.offsets[widget.section] = notification.metrics.pixels
          .clamp(0.0, notification.metrics.maxScrollExtent)
          .toDouble();
    }

    return false;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (notification) {
          if (notification.depth == 0) {
            _scheduleRestore();
          }
          return false;
        },
        child: Scrollbar(
          controller: _scroll,
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 80),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
