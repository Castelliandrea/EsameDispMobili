import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'existing_player_dialog.dart';
import 'player_detail_dialog.dart';
import 'roster_desktop_table.dart';
import 'roster_filters.dart';
import 'roster_role_groups.dart';

class RosterPage extends StatefulWidget {
  const RosterPage({super.key, required this.seasonId});

  final String seasonId;

  @override
  State<RosterPage> createState() => _RosterPageState();
}

class _RosterPageState extends State<RosterPage> {
  bool _loading = true;
  String? _error;

  List<Map<String, dynamic>> _players = [];

  String _query = '';
  String _roleFilter = '';
  String _statusFilter = '';
  int _loadId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant RosterPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.seasonId != widget.seasonId) {
      _load();
    }
  }

  Future<void> _load() async {
    final ticket = ++_loadId;

    setState(() {
      _loading = true;
      _error = null;
      _players = [];
    });

    try {
      final data = await Supabase.instance.client.rpc(
        'roster_list_with_roles',
        params: {'p_season_id': widget.seasonId},
      );

      if (!mounted || ticket != _loadId) {
        return;
      }

      final players = (data as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();

      setState(() {
        _players = players;
      });
    } catch (error) {
      debugPrint('Caricamento rosa: $error');

      if (mounted && ticket == _loadId) {
        setState(() {
          _error =
              'Rosa non disponibile. '
              'Controlla la connessione, il tuo incarico '
              'e riprova tra qualche istante.';
        });
      }
    } finally {
      if (mounted && ticket == _loadId) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _add() async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return _PlayerDialog(seasonId: widget.seasonId);
      },
    );

    if (saved == true && mounted) {
      await _load();
    }
  }

  Future<void> _addExisting() async {
    final saved = await showExistingPlayerDialog(context, widget.seasonId);

    if (saved == true && mounted) {
      await _load();
    }
  }

  Future<void> _openDetail(Map<String, dynamic> player) async {
    await showPlayerDetailDialog(context, player['season_player_id'] as String);

    if (mounted) {
      await _load();
    }
  }

  String _value(dynamic value) {
    return value?.toString() ?? '—';
  }

  String _rating(dynamic value) {
    if (value is num) {
      return value.toStringAsFixed(2);
    }

    return '—';
  }

  String _percentage(dynamic value) {
    if (value is num) {
      return '${value.toStringAsFixed(1)}%';
    }

    return '—';
  }

  String _foot(dynamic value) {
    return switch (value) {
      'right' => 'Destro',
      'left' => 'Sinistro',
      'both' => 'Ambidestro',
      _ => '—',
    };
  }

  String _status(dynamic value) {
    return switch (value) {
      'active' => 'Attivo',
      'left' => 'Uscito',
      'injured' => 'Infortunato',
      'suspended' => 'Squalificato',
      'loan' => 'Prestito',
      _ => _value(value),
    };
  }

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');

    if (date == null) {
      return '—';
    }

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Widget _statChip({required String label, required String value}) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: $value',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }

  Widget _mobileCard(Map<String, dynamic> player) {
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _openDetail(player),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  RosterRoleBadge(player: player),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${player['last_name']} ${player['first_name']}',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 12),
              Text('Nascita: ${_date(player['birth_date'])}'),
              const SizedBox(height: 4),
              Text(
                'Piede: ${_foot(player['preferred_foot'])}'
                ' · ${_status(player['status'])}',
              ),
              const SizedBox(height: 8),

              PlayerRolesSummary(player: player),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _statChip(
                    label: 'Presenze',
                    value: _value(player['appearances']),
                  ),
                  _statChip(label: 'Gol', value: _value(player['goals'])),
                  _statChip(label: 'Assist', value: _value(player['assists'])),
                  _statChip(
                    label: 'Ammonizioni',
                    value: _value(player['yellow_cards']),
                  ),
                  _statChip(
                    label: 'Espulsioni',
                    value: _value(player['red_cards']),
                  ),
                  _statChip(
                    label: 'Media voto',
                    value: _rating(player['average_rating']),
                  ),
                  Tooltip(
                    message:
                        'Partecipazione agli allenamenti consuntivati.\n'
                        'Presenti: '
                        '${_value(player['training_present'])}\n'
                        'Registrati: '
                        '${_value(player['training_recorded'])}\n'
                        'Previsti: '
                        '${_value(player['training_eligible'])}',
                    child: _statChip(
                      label: 'Allenamenti',
                      value: _percentage(player['training_attendance_pct']),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(List<Map<String, dynamic>> visible) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (_loading) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text(
                'Caricamento rosa…',
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Recupero dei giocatori della stagione selezionata.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline, size: 48, color: colors.error),
                    const SizedBox(height: 16),
                    Text(
                      'Rosa non disponibile',
                      style: theme.textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Riprova'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (visible.isEmpty) {
      final rosterIsEmpty = _players.isEmpty;

      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: colors.primaryContainer,
                      foregroundColor: colors.onPrimaryContainer,
                      child: Icon(
                        rosterIsEmpty
                            ? Icons.groups_outlined
                            : Icons.search_off_outlined,
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      rosterIsEmpty
                          ? 'La rosa è ancora vuota'
                          : 'Nessun giocatore trovato',
                      style: theme.textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      rosterIsEmpty
                          ? 'Usa “Nuovo giocatore” per creare una persona '
                                'non ancora presente nella società, oppure '
                                'il pulsante in alto per aggiungere '
                                'un giocatore esistente.'
                          : 'Prova a modificare il nome cercato oppure '
                                'ad azzerare i filtri di ruolo e stato.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (!rosterIsEmpty &&
                        (_roleFilter.isNotEmpty ||
                            _statusFilter.isNotEmpty)) ...[
                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            _roleFilter = '';
                            _statusFilter = '';
                          });
                        },
                        icon: const Icon(Icons.filter_alt_off_outlined),
                        label: const Text('Azzera ruolo e stato'),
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

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 1100) {
          return RosterGroupedMobileList(
            players: visible,
            itemBuilder: (player) {
              return _mobileCard(player);
            },
          );
        }

        return RosterDesktopTable(
          players: visible,
          onOpen: (player) {
            _openDetail(player);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = filterRosterPlayers(
      players: _players,
      query: _query,
      roleFilter: _roleFilter,
      statusFilter: _statusFilter,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rosa'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _addExisting,
            tooltip: 'Aggiungi giocatore esistente',
            icon: const Icon(Icons.person_add_alt),
          ),
          IconButton(
            onPressed: _loading ? null : _load,
            tooltip: 'Ricarica',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : _add,
        icon: const Icon(Icons.person_add),
        label: const Text('Nuovo giocatore'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Cerca per nome o cognome',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) {
                  setState(() {
                    _query = value.trim().toLowerCase();
                  });
                },
              ),
              const SizedBox(height: 12),

              RosterFilters(
                players: _players,
                roleFilter: _roleFilter,
                statusFilter: _statusFilter,
                onRoleChanged: (value) {
                  setState(() {
                    _roleFilter = value;
                  });
                },
                onStatusChanged: (value) {
                  setState(() {
                    _statusFilter = value;
                  });
                },
                onReset: () {
                  setState(() {
                    _roleFilter = '';
                    _statusFilter = '';
                  });
                },
              ),

              const SizedBox(height: 12),

              Text(
                'Statistiche della stagione selezionata'
                ' · — = dato non disponibile'
                ' · Tocca un giocatore per aprire la scheda.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (!_loading && _error == null) ...[
                Text(
                  'Visualizzati: ${visible.length} su ${_players.length}',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 12),
              ],
              Expanded(child: _buildContent(visible)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayerDialog extends StatefulWidget {
  const _PlayerDialog({required this.seasonId});

  final String seasonId;

  @override
  State<_PlayerDialog> createState() => _PlayerDialogState();
}

class _PlayerDialogState extends State<_PlayerDialog> {
  final _form = GlobalKey<FormState>();

  final _first = TextEditingController();
  final _last = TextEditingController();
  final _number = TextEditingController();

  String? _foot;
  String? _error;

  DateTime? _birth;
  bool _saving = false;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _number.dispose();
    super.dispose();
  }

  String _formattedBirthDate() {
    final date = _birth;

    if (date == null) {
      return 'Data di nascita (facoltativa)';
    }

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Future<void> _chooseBirthDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _birth ?? DateTime(2008),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (date != null && mounted) {
      setState(() {
        _birth = date;
      });
    }
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await Supabase.instance.client.rpc(
        'roster_create',
        params: {
          'p_season_id': widget.seasonId,
          'p_first_name': _first.text.trim(),
          'p_last_name': _last.text.trim(),
          'p_birth_date': _birth?.toIso8601String().substring(0, 10),
          'p_preferred_foot': _foot,
          'p_shirt_number': int.tryParse(_number.text.trim()),
        },
      );

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      debugPrint('Inserimento rosa: $error');

      if (mounted) {
        setState(() {
          _error =
              'Salvataggio non confermato. '
              'Verifica permessi e connessione. '
              'Prima di riprovare, controlla la rosa '
              'per evitare duplicati.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: const Text('Nuovo giocatore'),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 440,
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Usa questa funzione solo per una persona '
                    'non ancora presente nella società.',
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _first,
                    enabled: !_saving,
                    maxLength: 100,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nome'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Campo obbligatorio';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _last,
                    enabled: !_saving,
                    maxLength: 100,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Cognome'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Campo obbligatorio';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _chooseBirthDate,
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(_formattedBirthDate()),
                  ),
                  if (_birth != null)
                    TextButton(
                      onPressed: _saving
                          ? null
                          : () {
                              setState(() {
                                _birth = null;
                              });
                            },
                      child: const Text('Rimuovi data di nascita'),
                    ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Piede preferito (facoltativo)',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'right', child: Text('Destro')),
                      DropdownMenuItem(value: 'left', child: Text('Sinistro')),
                      DropdownMenuItem(
                        value: 'both',
                        child: Text('Ambidestro'),
                      ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) {
                            _foot = value;
                          },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _number,
                    enabled: !_saving,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Numero maglia (facoltativo)',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return null;
                      }

                      final number = int.tryParse(value.trim());

                      if (number == null || number < 1 || number > 999) {
                        return 'Inserisci un numero da 1 a 999';
                      }

                      return null;
                    },
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving
                ? null
                : () {
                    Navigator.of(context).pop(false);
                  },
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Salvataggio…' : 'Salva'),
          ),
        ],
      ),
    );
  }
}
