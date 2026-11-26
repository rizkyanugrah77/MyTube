import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  bool _isAmoled = false;

  bool get isAmoled => _isAmoled;
  ThemeMode get themeMode => ThemeMode.dark;

  ThemeProvider() {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isAmoled = prefs.getBool('isAmoled') ?? false;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> toggleAmoled() async {
    _isAmoled = !_isAmoled;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isAmoled', _isAmoled);
    } catch (_) {}
  }
}
