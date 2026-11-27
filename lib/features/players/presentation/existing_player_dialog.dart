import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<bool?> showExistingPlayerDialog(BuildContext context, String seasonId) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ExistingPlayerDialog(seasonId: seasonId),
  );
}

class _ExistingPlayerDialog extends StatefulWidget {
  const _ExistingPlayerDialog({required this.seasonId});
  final String seasonId;
  @override
  State<_ExistingPlayerDialog> createState() => _ExistingPlayerDialogState();
}

class _ExistingPlayerDialogState extends State<_ExistingPlayerDialog> {
  final _search = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _busy = false, _searched = false;
  String? _error;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    if (_busy) {
      return;
    }
    final query = _search.text.trim();
    if (query.length < 2) {
      setState(() => _error = 'Inserisci almeno due caratteri.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _items = [];
      _searched = false;
    });
    try {
      final data = await Supabase.instance.client.rpc(
        'roster_search_existing',
        params: {'p_season_id': widget.seasonId, 'p_query': query},
      );
      if (mounted) {
        setState(() {
          _items = (data as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          _searched = true;
        });
      }
    } catch (e) {
      debugPrint('Ricerca giocatore: $e');
      if (mounted) {
        setState(
          () => _error =
              'Ricerca non disponibile. Verifica permessi e connessione.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _attach(Map<String, dynamic> item) async {
    if (_busy) {
      return;
    }
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Aggiungere alla rosa?'),
        content: Text(
          '${item['last_name']} ${item['first_name']}\nIl giocatore resterà anche nelle altre rose.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Aggiungi'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.rpc(
        'roster_attach_existing',
        params: {
          'p_season_id': widget.seasonId,
          'p_player_id': item['player_id'],
        },
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      debugPrint('Associazione giocatore: $e');
      if (mounted) {
        setState(
          () => _error = 'Associazione non confermata. Puoi verificare la rosa e riprovare: non verrà duplicata l’appartenenza.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      title: const Text('Giocatore già presente nella società'),
      content: SizedBox(
        width: 520,
        height: MediaQuery.sizeOf(context).height * 0.55,
        child: Column(
          children: [
            const Text(
              'Cerca una persona già registrata. I giocatori già nella rosa selezionata sono esclusi.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _search,
              maxLength: 100,
              enabled: !_busy,
              decoration: const InputDecoration(labelText: 'Nome o cognome'),
              onSubmitted: (_) => _find(),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: _busy ? null : _find,
                child: const Text('Cerca'),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Expanded(
              child: _busy
                  ? const Center(child: CircularProgressIndicator())
                  : _items.isEmpty
                  ? Center(
                      child: Text(
                        _searched
                            ? 'Nessun giocatore disponibile per questa ricerca.'
                            : 'Scrivi almeno due caratteri e premi Cerca.',
                      ),
                    )
                  : ListView.builder(
                      itemCount: _items.length,
                      itemBuilder: (context, i) {
                        final p = _items[i];
                        return ListTile(
                          title: Text('${p['last_name']} ${p['first_name']}'),
                          subtitle: Text(
                            'Nascita: ${p['birth_date'] ?? 'non indicata'}',
                          ),
                          trailing: const Icon(Icons.person_add_alt),
                          onTap: () => _attach(p),
                        );
                      },
                    ),
            ),
            if (_items.length == 50)
              const Text(
                'Mostrati i primi 50 risultati: restringi la ricerca.',
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Chiudi'),
        ),
      ],
    ),
  );
}
