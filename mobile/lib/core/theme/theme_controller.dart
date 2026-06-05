import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_color_palette.dart';

final themePaletteProvider =
    AsyncNotifierProvider<ThemePaletteNotifier, ThemePaletteId>(ThemePaletteNotifier.new);

final appPaletteProvider = Provider<AppColorPalette>((ref) {
  final id = ref.watch(themePaletteProvider).valueOrNull ?? ThemePaletteId.pink;
  return AppColorPalettes.byId(id);
});

class ThemePaletteNotifier extends AsyncNotifier<ThemePaletteId> {
  static const _prefKey = 'theme_palette';

  @override
  Future<ThemePaletteId> build() async {
    final prefs = await SharedPreferences.getInstance();
    return ThemePaletteId.fromStorageKey(prefs.getString(_prefKey));
  }

  Future<void> setPalette(ThemePaletteId id) async {
    state = AsyncData(id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, id.storageKey);
  }
}
