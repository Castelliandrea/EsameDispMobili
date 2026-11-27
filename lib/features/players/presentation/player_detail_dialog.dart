import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'player_photos_panel.dart';
import 'player_roles_dialog.dart';

Future<bool?> showPlayerDetailDialog(
  BuildContext context,
  String seasonPlayerId,
) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _DetailDialog(id: seasonPlayerId),
  );
}

class _DetailDialog extends StatefulWidget {
  const _DetailDialog({required this.id});
  final String id;
  @override
  State<_DetailDialog> createState() => _DetailDialogState();
}

class _DetailDialogState extends State<_DetailDialog> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController(),
      _last = TextEditingController(),
      _number = TextEditingController();
  Map<String, dynamic>? _data;
  bool _loading = true, _saving = false;
  String? _error, _foot;
  DateTime? _birth;
  bool get _editable => _data?['can_edit'] == true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _number.dispose();
    super.dispose();
  }

  Future<void> _openRoles() async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Aprire i ruoli del giocatore?'),
        content: const Text(
          'Alla chiusura dei ruoli la scheda verrà ricaricata. '
          'Le eventuali modifiche anagrafiche non salvate andranno perse. '
          'Se vuoi conservarle, annulla e salva prima la scheda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Continua'),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) {
      return;
    }
    await showPlayerRolesDialog(context, widget.id);
    if (mounted) {
      await _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await Supabase.instance.client.rpc(
        'roster_detail',
        params: {'p_season_player_id': widget.id},
      );
      if (!mounted) {
        return;
      }
      final data = Map<String, dynamic>.from(raw as Map);
      setState(() {
        _data = data;
        _first.text = data['first_name'];
        _last.text = data['last_name'];
        _number.text = data['shirt_number']?.toString() ?? '';
        _foot = data['preferred_foot'];
        _birth = DateTime.tryParse(data['birth_date']?.toString() ?? '');
      });
    } catch (e) {
      debugPrint('Scheda: $e');
      if (mounted) {
        setState(
          () => _error = 'Impossibile caricare la scheda. Verifica connessione e autorizzazioni.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _save() async {
    if (_saving || !_editable || !_form.currentState!.validate()) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.rpc(
        'roster_update',
        params: {
          'p_season_player_id': widget.id,
          'p_first_name': _first.text.trim(),
          'p_last_name': _last.text.trim(),
          'p_birth_date': _birth?.toIso8601String().substring(0, 10),
          'p_preferred_foot': _foot,
          'p_shirt_number': int.tryParse(_number.text.trim()),
          'p_person_version': _data!['person_version'],
          'p_player_version': _data!['player_version'],
          'p_roster_version': _data!['roster_version'],
        },
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } on PostgrestException catch (e) {
      debugPrint('Modifica: $e');
      if (mounted) {
        setState(
          () => _error = e.code == 'PT409'
              ? 'Scheda aggiornata da un altro operatore. Chiudi e riapri prima di modificare.'
              : 'Salvataggio non confermato. Verifica permessi e connessione; poi chiudi e riapri la scheda.',
        );
      }
    } catch (e) {
      debugPrint('Modifica: $e');
      if (mounted) {
        setState(
          () => _error = 'Salvataggio non confermato. Chiudi e riapri per verificare i dati.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: const Text('Scheda giocatore'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 520,
          child: _loading
              ? const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                )
              : _data == null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error ?? 'Scheda non disponibile'),
                    TextButton(onPressed: _load, child: const Text('Riprova')),
                  ],
                )
              : Form(
                  key: _form,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _editable
                            ? 'Anagrafica e piede sono condivisi dalle rose della stessa società. Il numero maglia riguarda solo questa rosa.'
                            : 'Consultazione: scheda storica o permessi di sola lettura.',
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _first,
                        readOnly: !_editable || _saving,
                        maxLength: 100,
                        decoration: const InputDecoration(labelText: 'Nome'),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Campo obbligatorio'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _last,
                        readOnly: !_editable || _saving,
                        maxLength: 100,
                        decoration: const InputDecoration(labelText: 'Cognome'),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Campo obbligatorio'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: !_editable || _saving
                            ? null
                            : () async {
                                final selected = await showDatePicker(
                                  context: context,
                                  initialDate: _birth ?? DateTime(2008),
                                  firstDate: DateTime(1900),
                                  lastDate: DateTime.now(),
                                );
                                if (selected != null && mounted) {
                                  setState(() => _birth = selected);
                                }
                              },
                        child: Text(
                          _birth == null
                              ? 'Data di nascita non indicata'
                              : _birth!.toIso8601String().substring(0, 10),
                        ),
                      ),
                      if (_editable && _birth != null)
                        TextButton(
                          onPressed: _saving
                              ? null
                              : () => setState(() => _birth = null),
                          child: const Text('Rimuovi data di nascita'),
                        ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue:
                            const ['right', 'left', 'both'].contains(_foot)
                            ? _foot
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Piede preferito',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'right',
                            child: Text('Destro'),
                          ),
                          DropdownMenuItem(
                            value: 'left',
                            child: Text('Sinistro'),
                          ),
                          DropdownMenuItem(
                            value: 'both',
                            child: Text('Ambidestro'),
                          ),
                        ],
                        onChanged: !_editable || _saving
                            ? null
                            : (v) => _foot = v,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _number,
                        readOnly: !_editable || _saving,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Numero maglia nella rosa',
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return null;
                          }
                          final n = int.tryParse(v.trim());
                          return n == null || n < 1 || n > 999
                              ? 'Numero da 1 a 999'
                              : null;
                        },
                      ),
                      const SizedBox(height: 16),
                      Text('Appartenenza dal ${_data!['valid_from']}'),
                      if (_data!['valid_to'] != null)
                        Text(
                          'Fine appartenenza (esclusa): ${_data!['valid_to']}',
                        ),
                      Text('Stato rosa: ${_data!['status']}'),
                      const Divider(height: 28),

                      OutlinedButton.icon(
                        onPressed: _saving || _loading ? null : _openRoles,
                        icon: const Icon(Icons.assignment_outlined),
                        label: const Text('Ruoli e istruzioni'),
                      ),

                      const SizedBox(height: 12),
                      PlayerPhotosPanel(
                        seasonPlayerId: widget.id,
                        canEdit: _editable,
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
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Chiudi'),
        ),
        if (_data != null && _editable)
          FilledButton(
            onPressed: _saving || _loading ? null : _save,
            child: Text(_saving ? 'Salvataggio…' : 'Salva modifiche'),
          ),
      ],
    ),
  );
}
