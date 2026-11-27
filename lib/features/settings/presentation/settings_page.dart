import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/local_settings_controller.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(localSettingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Impostazioni')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Aspetto',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Personalizza questa installazione dell’app. '
                      'Le preferenze vengono salvate su questo dispositivo '
                      'o browser, non sul tuo account.',
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Modalità',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: Column(
                        children: [
                          _ThemeChoice(
                            mode: ThemeMode.system,
                            title: 'Segui il sistema',
                            subtitle: 'Usa la modalità chiara o scura del dispositivo.',
                            icon: Icons.brightness_auto,
                            settings: settings,
                          ),
                          const Divider(height: 1),
                          _ThemeChoice(
                            mode: ThemeMode.light,
                            title: 'Chiaro',
                            subtitle: 'Usa sempre il tema chiaro.',
                            icon: Icons.light_mode_outlined,
                            settings: settings,
                          ),
                          const Divider(height: 1),
                          _ThemeChoice(
                            mode: ThemeMode.dark,
                            title: 'Scuro',
                            subtitle: 'Usa sempre il tema scuro.',
                            icon: Icons.dark_mode_outlined,
                            settings: settings,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Colore principale',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '“Colori societari” è il valore predefinito. '
                      'I colori della società saranno collegati ai dati '
                      'della società in una fase successiva.',
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Column(
                        children: [
                          for (final color in AccentColor.values) ...[
                            if (color != AccentColor.values.first)
                              const Divider(height: 1),
                            _AccentChoice(color: color, settings: settings),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Anteprima',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Preparazione',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ChoiceChip(
                                  label: const Text('Formazione'),
                                  selected: true,
                                  onSelected: (_) {},
                                ),
                                const ChoiceChip(
                                  label: Text('Eventi'),
                                  selected: false,
                                ),
                                const ChoiceChip(
                                  label: Text('Verifiche'),
                                  selected: false,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () {},
                              icon: const Icon(Icons.save_outlined),
                              label: const Text('Salva formazione'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (settings.saving) ...[
                      const SizedBox(height: 16),
                      const LinearProgressIndicator(),
                      const SizedBox(height: 8),
                      const Text('Salvataggio della preferenza…'),
                    ],
                    if (settings.error != null) ...[
                      const SizedBox(height: 16),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          settings.error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeChoice extends ConsumerWidget {
  const _ThemeChoice({
    required this.mode,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.settings,
  });

  final ThemeMode mode;
  final String title;
  final String subtitle;
  final IconData icon;
  final LocalSettingsState settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = settings.themeMode == mode;

    return ListTile(
      enabled: !settings.saving,
      selected: selected,
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: Icon(selected ? Icons.check_circle : Icons.circle_outlined),
      onTap: settings.saving
          ? null
          : () async {
              await ref.read(localSettingsProvider.notifier).setTheme(mode);
            },
    );
  }
}

class _AccentChoice extends ConsumerWidget {
  const _AccentChoice({required this.color, required this.settings});

  final AccentColor color;
  final LocalSettingsState settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = settings.accentColor == color;

    return ListTile(
      enabled: !settings.saving,
      selected: selected,
      leading: Icon(
        color == AccentColor.club ? Icons.shield_outlined : Icons.colorize,
      ),
      title: Text(color.label),
      subtitle: color == AccentColor.club
          ? const Text(
              'Predefinito dell’app, finché i colori societari '
              'non saranno configurati.',
            )
          : null,
      trailing: Icon(selected ? Icons.check_circle : Icons.circle_outlined),
      onTap: settings.saving
          ? null
          : () async {
              await ref.read(localSettingsProvider.notifier).setAccent(color);
            },
    );
  }
}
