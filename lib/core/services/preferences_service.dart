import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService extends ChangeNotifier {
  ThemeMode themeMode = ThemeMode.system;
  Locale locale = const Locale('en');
  bool scanQualityAlerts = true;
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == prefs.getString('settings.theme'),
      orElse: () => ThemeMode.system,
    );
    locale = Locale(prefs.getString('settings.language') == 'ur' ? 'ur' : 'en');
    scanQualityAlerts = prefs.getBool('settings.qualityAlerts') ?? true;
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode value) async {
    themeMode = value;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString(
      'settings.theme',
      value.name,
    );
  }

  Future<void> setLanguage(String code) async {
    locale = Locale(code == 'ur' ? 'ur' : 'en');
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString(
      'settings.language',
      locale.languageCode,
    );
  }

  Future<void> setQualityAlerts(bool value) async {
    scanQualityAlerts = value;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setBool(
      'settings.qualityAlerts',
      value,
    );
  }
}

final appPreferences = PreferencesService();
