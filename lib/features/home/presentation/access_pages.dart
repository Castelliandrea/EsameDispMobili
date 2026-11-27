import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../auth/application/access_controller.dart';

class AccessLoadingPage extends StatelessWidget {
  const AccessLoadingPage({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class ContextSelectionPage extends StatelessWidget {
  const ContextSelectionPage({super.key, required this.access});
  final AccessController access;

  Widget selector(
    String label,
    List<Map<String, dynamic>> options,
    String? value,
    ValueChanged<String?> onChanged,
  ) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          hint: Text('Seleziona $label'),
          items: options
              .map(
                (r) => DropdownMenuItem<String>(
                  value: r['id'] as String,
                  child: Text(
                    r['name'] as String,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: options.isEmpty ? null : onChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: access,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: const Text('Seleziona contesto'),
        actions: [
          IconButton(
            tooltip: 'Esci',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              try {
                await access.logout();
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Uscita non riuscita. Riprova.'),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Benvenuto, ${access.profile?['full_name'] ?? ''}',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 24),
                  if (access.error != null) ...[
                    Text(access.error!),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: access.reload,
                      child: const Text('Riprova'),
                    ),
                  ] else ...[
                    selector(
                      'Società',
                      access.teams,
                      access.teamId,
                      access.selectTeam,
                    ),
                    const SizedBox(height: 16),
                    selector(
                      'Gruppo',
                      access.availableSquads,
                      access.squadId,
                      access.selectSquad,
                    ),
                    const SizedBox(height: 16),
                    selector(
                      'Stagione',
                      access.availableSeasons,
                      access.seasonId,
                      access.selectSeason,
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: access.hasContext
                          ? () => context.go(access.homePath)
                          : null,
                      child: const Text('Entra nel gestionale'),
                    ),
                    const SizedBox(height: 16),
                    if (access.memberships.isEmpty)
                      const Text(
                        'Nessuna appartenenza attiva. Contatta il responsabile della società.',
                      ),
                    if (access.teamId != null && access.availableSquads.isEmpty)
                      const Text(
                        'Nessun gruppo disponibile con gli incarichi attuali.',
                      ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: access.reload,
                      child: const Text('Ricarica profilo e incarichi'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class RoleHomePage extends StatelessWidget {
  const RoleHomePage({super.key, required this.access, required this.coach});

  final AccessController access;
  final bool coach;

  @override
  Widget build(BuildContext context) {
    final team =
        AccessController.find(access.teams, 'id', access.teamId)?['name'] ?? '';
    final squad =
        AccessController.find(access.squads, 'id', access.squadId)?['name'] ??
        '';
    final season =
        AccessController.find(access.seasons, 'id', access.seasonId)?['name'] ??
        '';

    final navigationCards = coach
        ? [
            const _NavigationCard(
              title: 'Rosa',
              description: 'Consulta e gestisci i giocatori della stagione.',
              icon: Icons.people_outline,
              route: '/rosa',
            ),
            const _NavigationCard(
              title: 'Ruoli tattici',
              description: 'Gestisci ruoli e caratteristiche dei giocatori.',
              icon: Icons.assignment_outlined,
              route: '/ruoli',
            ),
            const _NavigationCard(
              title: 'Allenamenti',
              description: 'Organizza sessioni ed esercitazioni.',
              icon: Icons.fitness_center_outlined,
              route: '/allenamenti',
            ),
            const _NavigationCard(
              title: 'Partite',
              description: 'Distinta, convocazioni, formazione e consuntivo.',
              icon: Icons.sports_soccer_outlined,
              route: '/partite',
            ),
            const _NavigationCard(
              title: 'Moduli tattici',
              description: 'Gestisci i moduli disponibili per la squadra.',
              icon: Icons.grid_view_outlined,
              route: '/moduli',
            ),
            const _NavigationCard(
              title: 'Il mio profilo',
              description: 'Visualizza il tuo profilo e gestisci l’accesso.',
              icon: Icons.person_outline,
              route: '/profilo',
            ),
          ]
        : [
            const _NavigationCard(
              title: 'Il mio profilo',
              description: 'Visualizza il tuo profilo e gestisci l’accesso.',
              icon: Icons.person_outline,
              route: '/profilo',
            ),
          ];

    return Scaffold(
      appBar: AppBar(
        title: Text(coach ? 'Home staff' : 'Home giocatore'),
        actions: [
          IconButton(
            tooltip: 'Impostazioni',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/impostazioni'),
          ),
          IconButton(
            tooltip: 'Cambia gruppo',
            icon: const Icon(Icons.swap_horiz),
            onPressed: () => context.go('/contesto'),
          ),
          IconButton(
            tooltip: 'Esci',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              try {
                await access.logout();
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Uscita non riuscita. Riprova.'),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '$team · $squad · $season',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    coach ? 'Accedi rapidamente alle sezioni disponibili.' : 'Consulta le informazioni disponibili per la tua squadra.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 1000
                          ? 3
                          : constraints.maxWidth >= 600
                          ? 2
                          : 1;

                      final cardWidth =
                          (constraints.maxWidth - (16 * (columns - 1))) /
                          columns;

                      return Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: navigationCards
                            .map(
                              (card) => SizedBox(
                                width: columns == 1
                                    ? double.infinity
                                    : cardWidth,
                                child: card,
                              ),
                            )
                            .toList(),
                      );
                    },
                  ),
                  if (!coach)
                    const Padding(
                      padding: EdgeInsets.only(top: 24),
                      child: Text(
                        'Questa home non espone dati personali: il collegamento '
                        'account-giocatore e le relative policy saranno '
                        'implementati prima dei moduli individuali.',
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

class _NavigationCard extends StatelessWidget {
  const _NavigationCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.route,
  });

  final String title;
  final String description;
  final IconData icon;
  final String route;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(route),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                size: 32,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(description),
            ],
          ),
        ),
      ),
    );
  }
}
