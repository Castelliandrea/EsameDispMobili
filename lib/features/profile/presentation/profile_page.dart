import 'package:flutter/material.dart';

import '../../auth/application/access_controller.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.access});

  final AccessController access;

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Uscire dall’account?'),
        content: const Text(
          'Per usare nuovamente il gestionale dovrai effettuare '
          'l’accesso e selezionare il contesto.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Esci'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    try {
      await access.logout();
    } catch (_) {
      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Uscita non riuscita. Riprova.')),
      );
    }
  }

  Future<void> _confirmReload(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ricaricare profilo e incarichi?'),
        content: const Text(
          'Verranno aggiornati i dati di accesso. '
          'Al termine dovrai selezionare nuovamente '
          'società, gruppo e stagione.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ricarica'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    await access.reload();
  }

  @override
  Widget build(BuildContext context) {
    final profile = access.profile;
    final fullName = profile?['full_name'] as String? ?? 'Utente';
    final isActive = profile?['is_active'] == true;

    final team = AccessController.find(
      access.teams,
      'id',
      access.teamId,
    )?['name'];

    final squad = AccessController.find(
      access.squads,
      'id',
      access.squadId,
    )?['name'];

    final season = AccessController.find(
      access.seasons,
      'id',
      access.seasonId,
    )?['name'];

    return Scaffold(
      appBar: AppBar(title: const Text('Il mio profilo')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 36,
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            foregroundColor: Theme.of(context)
                                .colorScheme
                                .onPrimaryContainer,
                            child: Text(
                              fullName.isEmpty
                                  ? '?'
                                  : fullName[0].toUpperCase(),
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            fullName,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Chip(
                            avatar: Icon(
                              isActive
                                  ? Icons.check_circle_outline
                                  : Icons.remove_circle_outline,
                              size: 18,
                            ),
                            label: Text(
                              isActive
                                  ? 'Account attivo'
                                  : 'Account non attivo',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Contesto attivo',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          _InfoRow(
                            label: 'Società',
                            value: team ?? 'Non selezionata',
                          ),
                          _InfoRow(
                            label: 'Gruppo',
                            value: squad ?? 'Non selezionato',
                          ),
                          _InfoRow(
                            label: 'Stagione',
                            value: season ?? 'Non selezionata',
                          ),
                          _InfoRow(
                            label: 'Ruolo',
                            value: access.isCoach ? 'Staff' : 'Giocatore',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (access.error != null) ...[
                    Text(
                      access.error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton.icon(
                    onPressed: () => _confirmReload(context),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Ricarica profilo e incarichi'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'La ricarica richiede di selezionare nuovamente il contesto.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _confirmLogout(context),
                    icon: const Icon(Icons.logout),
                    label: const Text('Esci'),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}
