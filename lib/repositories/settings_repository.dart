// App settings saved in a Hive box (key "language" = "en" or "ur").
// Only the language provider calls this class.
import 'package:hive/hive.dart';

class SettingsRepository {
  final Box<String> box;

  const SettingsRepository(this.box);

  String? get language => box.get('language');

  Future<void> saveLanguage(String code) => box.put('language', code);
}
