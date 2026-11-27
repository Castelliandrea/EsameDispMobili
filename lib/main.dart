import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'features/settings/application/local_settings_controller.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

import 'package:flutter_localizations/flutter_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  final url = dotenv.env['SUPABASE_URL']?.trim();
  final key = dotenv.env['SUPABASE_ANON_KEY']?.trim();
  if (url == null || url.isEmpty || key == null || key.isEmpty) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('Configurazione dell’app mancante. Contatta l’amministratore.'),
          ),
        ),
      ),
    );
    return;
  }
  try {
    await Supabase.initialize(url: url, publishableKey: key);
    final settingsStore = LocalSettingsStore();
    final initialSettings = await settingsStore.load();
    runApp(
      ProviderScope(
        overrides: [
          localSettingsStoreProvider.overrideWithValue(settingsStore),
          initialLocalSettingsProvider.overrideWithValue(initialSettings),
        ],
        child: const GestionaleCalcioApp(),
      ),
    );
  } catch (e) {
    debugPrint('Avvio Supabase: $e');
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              'Impossibile avviare l’app. Controlla la connessione e riprova.',
            ),
          ),
        ),
      ),
    );
  }
}

class GestionaleCalcioApp extends ConsumerWidget {
  const GestionaleCalcioApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Gestionale Calcistico',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(
        ref.watch(
          localSettingsProvider.select((settings) => settings.accentColor),
        ),
      ),
      darkTheme: AppTheme.dark(
        ref.watch(
          localSettingsProvider.select((settings) => settings.accentColor),
        ),
      ),
      themeMode: ref.watch(
        localSettingsProvider.select((settings) => settings.themeMode),
      ),

      // Lingua italiana per i componenti standard Flutter.
      locale: const Locale('it', 'IT'),
      supportedLocales: const [Locale('it', 'IT')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,

      // Formato a 24 ore per tutta l’app.
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },

      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
