// The app language. It starts from the saved choice (English if nothing is saved)
// and every change is saved in the Hive settings box, so it is remembered after a restart.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../repositories/settings_repository.dart';

/// main() opens the box and supplies it here (tests supply a temporary box).
final settingsBoxProvider = Provider<Box<String>>(
  (ref) => throw UnimplementedError('settingsBoxProvider must be overridden'),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(settingsBoxProvider)),
);

class LanguageNotifier extends StateNotifier<Locale> {
  final SettingsRepository _repository;

  LanguageNotifier(SettingsRepository repository)
      : _repository = repository,
        super(_localeFor(repository.language));

  static Locale _localeFor(String? code) =>
      code == 'ur' ? const Locale('ur') : const Locale('en');

  /// Switches the language at once and saves the choice ("en" or "ur").
  Future<void> setLanguage(String code) async {
    final locale = _localeFor(code);
    state = locale;
    await _repository.saveLanguage(locale.languageCode);
  }
}

final languageProvider = StateNotifierProvider<LanguageNotifier, Locale>(
  (ref) => LanguageNotifier(ref.watch(settingsRepositoryProvider)),
);
