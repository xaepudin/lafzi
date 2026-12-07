import 'package:shared_preferences/shared_preferences.dart';

/// Persists a small list of recent search queries in `SharedPreferences`.
class RecentSearchesStore {
  static const _key = 'recent_searches_v1';
  static const int maxItems = 6;

  Future<List<String>> load() async {
    final preferences = await SharedPreferences.getInstance();
    return List<String>.from(preferences.getStringList(_key) ?? const []);
  }

  Future<List<String>> add(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return load();
    }
    final current = await load();
    final normalized = trimmed.toLowerCase();
    current.removeWhere((item) => item.toLowerCase() == normalized);
    current.insert(0, trimmed);
    if (current.length > maxItems) {
      current.removeRange(maxItems, current.length);
    }
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(_key, current);
    return current;
  }

  Future<List<String>> remove(String query) async {
    final current = await load();
    current.remove(query);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(_key, current);
    return current;
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_key);
  }
}
