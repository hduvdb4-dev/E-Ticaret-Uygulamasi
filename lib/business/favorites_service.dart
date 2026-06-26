import 'package:shared_preferences/shared_preferences.dart';

class FavoritesService {
  static String _key(String? userEmail) => 'favorites_${userEmail ?? 'guest'}';

  static Future<List<String>> getFavorites(String? userEmail) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key(userEmail)) ?? <String>[];
  }

  static Future<bool> isFavorite(String? userEmail, String productId) async {
    final favorites = await getFavorites(userEmail);
    return favorites.contains(productId);
  }

  static Future<void> addFavorite(String? userEmail, String productId) async {
    final prefs = await SharedPreferences.getInstance();
    final favorites = await getFavorites(userEmail);
    if (!favorites.contains(productId)) {
      favorites.add(productId);
      await prefs.setStringList(_key(userEmail), favorites);
    }
  }

  static Future<void> removeFavorite(String? userEmail, String productId) async {
    final prefs = await SharedPreferences.getInstance();
    final favorites = await getFavorites(userEmail);
    favorites.remove(productId);
    await prefs.setStringList(_key(userEmail), favorites);
  }
  static Future<void> migrateUserFavorites(
    String oldEmail,
    String newEmail,
  ) async {
    final sourceEmail = oldEmail.trim();
    final targetEmail = newEmail.trim();
    if (sourceEmail.isEmpty ||
        targetEmail.isEmpty ||
        sourceEmail == targetEmail) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final oldKey = _key(sourceEmail);
    final newKey = _key(targetEmail);
    final oldFavorites = prefs.getStringList(oldKey);
    if (oldFavorites == null) return;

    final mergedFavorites = <String>{
      ...?prefs.getStringList(newKey),
      ...oldFavorites,
    }.toList();
    await prefs.setStringList(newKey, mergedFavorites);
    await prefs.remove(oldKey);
  }
}
