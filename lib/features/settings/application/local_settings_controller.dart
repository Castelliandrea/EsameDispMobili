import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AccentColor {
  club('Colori societari'),
  green('Verde'),
  blue('Blu'),
  purple('Viola'),
  red('Rosso'),
  orange('Arancione');

  const AccentColor(this.label);
  final String label;
}

@immutable
class LocalSettingsState {
  const LocalSettingsState({
    this.themeMode = ThemeMode.system,
    this.accentColor = AccentColor.club,
    this.saving = false,
    this.error,
  });

  final ThemeMode themeMode;
  final AccentColor accentColor;
  final bool saving;
  final String? error;
}

class LocalSettingsStore {
  static const _themeKey = 'gestionale_calcio.settings.theme.v1';
  static const _accentKey = 'gestionale_calcio.settings.accent.v1';

  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  Future<LocalSettingsState> load() async {
    try {
      final themeValue = await _preferences.getString(_themeKey);
      final accentValue = await _preferences.getString(_accentKey);

      final themeMode = switch (themeValue) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

      final accentColor = switch (accentValue) {
        'green' => AccentColor.green,
        'blue' => AccentColor.blue,
        'purple' => AccentColor.purple,
        'red' => AccentColor.red,
        'orange' => AccentColor.orange,
        _ => AccentColor.club,
      };

      return LocalSettingsState(themeMode: themeMode, accentColor: accentColor);
    } catch (error) {
      debugPrint('Lettura preferenze locali: $error');

      return const LocalSettingsState(
        error:
            'Non è stato possibile leggere le preferenze locali. '
            'Sono attivi il tema del sistema e i colori societari. '
            'Puoi riprovare scegliendo un’opzione.',
      );
    }
  }

  Future<void> saveTheme(ThemeMode mode) =>
      _preferences.setString(_themeKey, mode.name);

  Future<void> saveAccent(AccentColor color) =>
      _preferences.setString(_accentKey, color.name);
}

final localSettingsStoreProvider = Provider<LocalSettingsStore>(
  (ref) => LocalSettingsStore(),
);

final initialLocalSettingsProvider = Provider<LocalSettingsState>(
  (ref) => const LocalSettingsState(),
);

final localSettingsProvider =
    NotifierProvider<LocalSettingsController, LocalSettingsState>(
      LocalSettingsController.new,
    );

class LocalSettingsController extends Notifier<LocalSettingsState> {
  @override
  LocalSettingsState build() => ref.read(initialLocalSettingsProvider);

  Future<bool> setTheme(ThemeMode mode) async {
    if (state.saving) {
      return false;
    }

    if (state.themeMode == mode && state.error == null) {
      return true;
    }

    final previous = state.themeMode;
    final store = ref.read(localSettingsStoreProvider);

    state = LocalSettingsState(
      themeMode: previous,
      accentColor: state.accentColor,
      saving: true,
    );

    try {
      await store.saveTheme(mode);

      if (!ref.mounted) {
        return false;
      }

      state = LocalSettingsState(
        themeMode: mode,
        accentColor: state.accentColor,
      );
      return true;
    } catch (error) {
      debugPrint('Salvataggio preferenze locali: $error');

      if (ref.mounted) {
        state = LocalSettingsState(
          themeMode: previous,
          accentColor: state.accentColor,
          error:
              'Impossibile salvare il tema. La modifica non è stata '
              'applicata. Riprova selezionando una delle opzioni.',
        );
      }
      return false;
    }
  }

  Future<bool> setAccent(AccentColor color) async {
    if (state.saving) {
      return false;
    }

    if (state.accentColor == color && state.error == null) {
      return true;
    }

    final previous = state.accentColor;
    final store = ref.read(localSettingsStoreProvider);

    state = LocalSettingsState(
      themeMode: state.themeMode,
      accentColor: previous,
      saving: true,
    );

    try {
      await store.saveAccent(color);

      if (!ref.mounted) {
        return false;
      }

      state = LocalSettingsState(
        themeMode: state.themeMode,
        accentColor: color,
      );
      return true;
    } catch (error) {
      debugPrint('Salvataggio colore: $error');

      if (ref.mounted) {
        state = LocalSettingsState(
          themeMode: state.themeMode,
          accentColor: previous,
          error:
              'Impossibile salvare il colore. La modifica non è stata '
              'applicata. Riprova selezionando una delle opzioni.',
        );
      }
      return false;
    }
  }
}
