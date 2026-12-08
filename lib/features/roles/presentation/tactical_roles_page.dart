import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _groups = {
  'goalkeeper': 'Portieri',
  'defender': 'Difensori',
  'midfielder': 'Centrocampisti',
  'forward': 'Attaccanti',
};
const _phases = {
  'possession': 'In possesso',
  'out_of_possession': 'Non possesso',
  'transition': 'Transizioni',
  'set_piece': 'Palle inattive',
};

class TacticalRolesPage extends StatefulWidget {
  const TacticalRolesPage({super.key, required this.seasonId});
  final String seasonId;
  @override
  State<TacticalRolesPage> createState() => _TacticalRolesPageState();
}

class _TacticalRolesPageState extends State<TacticalRolesPage> {
  bool _loading = true, _canCreate = false;
  String? _error;
  String _search = '';
  List<Map<String, dynamic>> _roles = [];
  int _request = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant TacticalRolesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seasonId != widget.seasonId) {
      _load();
    }
  }

  Future<void> _load() async {
    final ticket = ++_request;
    setState(() {
      _loading = true;
      _error = null;
      _canCreate = false;
      _roles = [];
    });
    try {
      final raw = await Supabase.instance.client.rpc(
        'tactical_roles_list',
        params: {'p_season_id': widget.seasonId},
      );
      if (!mounted || ticket != _request) {
        return;
      }
      final data = Map<String, dynamic>.from(raw as Map);
      setState(() {
        _canCreate = data['can_create'] == true;
        _roles = (data['roles'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      });
    } catch (e) {
      debugPrint('Catalogo ruoli: $e');
      if (mounted && ticket == _request) {
        setState(
          () => _error = 'Catalogo non disponibile. Verifica la connessione e l’incarico, poi riprova.',
        );
      }
    } finally {
      if (mounted && ticket == _request) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _create() async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RoleDialog(seasonId: widget.seasonId),
    );
    if (saved == true && mounted) {
      await _load();
    }
  }

  Widget _card(Map<String, dynamic> r) => Card(
    child: ExpansionTile(
      title: Text('${r['code']} · ${r['name']}'),
      subtitle: Text(
        '${_groups[r['position_group']] ?? r['position_group']} · ${r['is_system'] == true ? 'Predefinito' : 'Della società'}',
      ),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if ((r['description']?.toString() ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(r['description'] as String),
          ),
        if ((r['instructions'] as List).isEmpty)
          const Text('Nessuna istruzione specifica.'),
        ...(r['instructions'] as List).map((raw) {
          final i = Map<String, dynamic>.from(raw as Map);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _phases[i['phase']] ?? i['phase'],
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(i['instruction']),
              ],
            ),
          );
        }),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    final visible = _roles
        .where(
          (r) => '${r['name']} ${r['code']}'.toLowerCase().contains(_search),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ruoli tattici'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            tooltip: 'Ricarica',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: _canCreate
          ? FloatingActionButton.extended(
              onPressed: _create,
              icon: const Icon(Icons.add),
              label: const Text('Nuovo ruolo'),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Catalogo condiviso della società e ruoli predefiniti. I ruoli si assegnano ai giocatori dalla scheda in Rosa.',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Cerca ruolo o codice',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) =>
                        setState(() => _search = v.trim().toLowerCase()),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : _error != null
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_error!),
                                TextButton(
                                  onPressed: _load,
                                  child: const Text('Riprova'),
                                ),
                              ],
                            ),
                          )
                        : visible.isEmpty
                        ? const Center(child: Text('Nessun ruolo trovato.'))
                        : ListView.builder(
                            padding: const EdgeInsets.only(bottom: 100),
                            itemCount: visible.length,
                            itemBuilder: (_, i) => _card(visible[i]),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleDialog extends StatefulWidget {
  const _RoleDialog({required this.seasonId});
  final String seasonId;
  @override
  State<_RoleDialog> createState() => _RoleDialogState();
}

class _RoleDialogState extends State<_RoleDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _code = TextEditingController(),
      _description = TextEditingController();
  final _instructions = {
    for (final key in _phases.keys) key: TextEditingController(),
  };
  String _group = 'midfielder';
  String? _error;
  bool _saving = false;
  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _description.dispose();
    for (final c in _instructions.values) {
      c.dispose();
    }
    super.dispose();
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
        'tactical_role_create',
        params: {
          'p_season_id': widget.seasonId,
          'p_name': _name.text.trim(),
          'p_code': _code.text.trim().toUpperCase(),
          'p_group': _group,
          'p_description': _description.text.trim(),
          'p_instructions': _instructions.entries
              .where((e) => e.value.text.trim().isNotEmpty)
              .map((e) => {'phase': e.key, 'instruction': e.value.text.trim()})
              .toList(),
        },
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } on PostgrestException catch (e) {
      debugPrint('Creazione ruolo: $e');
      if (mounted) {
        setState(
          () => _error = e.message.contains('Codice già usato')
              ? 'Codice già presente. Usa un codice diverso.'
              : 'Salvataggio non confermato. Chiudi e ricarica il catalogo prima di riprovare.',
        );
      }
    } catch (e) {
      debugPrint('Creazione ruolo: $e');
      if (mounted) {
        setState(
          () => _error = 'Connessione non disponibile. Verifica il catalogo prima di riprovare.',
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
      title: const Text('Nuovo ruolo tattico'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 560,
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Il ruolo sarà condiviso nel catalogo della società, non soltanto nel gruppo selezionato.',
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _name,
                  enabled: !_saving,
                  maxLength: 80,
                  decoration: const InputDecoration(
                    labelText: 'Nome del ruolo',
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Campo obbligatorio'
                      : null,
                ),
                TextFormField(
                  controller: _code,
                  enabled: !_saving,
                  maxLength: 20,
                  decoration: const InputDecoration(
                    labelText: 'Codice, es. REG_BASSO',
                  ),
                  validator: (v) =>
                      !RegExp(r'^[A-Z0-9_]{2,20}$')
                          .hasMatch((v ?? '').trim().toUpperCase())
                      ? 'Da 2 a 20 lettere, numeri o underscore'
                      : null,
                ),
                DropdownButtonFormField<String>(
                  initialValue: _group,
                  decoration: const InputDecoration(labelText: 'Reparto'),
                  items: _groups.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        ),
                      )
                      .toList(),
                  onChanged: _saving
                      ? null
                      : (v) {
                          if (v != null) {
                            _group = v;
                          }
                        },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _description,
                  enabled: !_saving,
                  maxLength: 2000,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Descrizione generale',
                  ),
                ),
                ..._instructions.entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: TextFormField(
                      controller: e.value,
                      enabled: !_saving,
                      maxLength: 2000,
                      minLines: 2,
                      maxLines: 4,
                      decoration: InputDecoration(labelText: _phases[e.key]),
                    ),
                  ),
                ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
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
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Salvataggio…' : 'Crea ruolo'),
        ),
      ],
    ),
  );
}
