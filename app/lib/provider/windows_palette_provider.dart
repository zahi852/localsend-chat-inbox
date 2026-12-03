import 'package:localsend_app/provider/persistence_provider.dart';
import 'package:localsend_app/windows_palette.dart';
import 'package:refena_flutter/refena_flutter.dart';

final windowsPaletteProvider = NotifierProvider<WindowsPaletteService, WindowsPalette>((ref) {
  return WindowsPaletteService(ref.read(persistenceProvider));
});

class WindowsPaletteService extends PureNotifier<WindowsPalette> {
  WindowsPaletteService(this._persistence);

  final PersistenceService _persistence;

  @override
  WindowsPalette init() => WindowsPalette.fromId(_persistence.getWindowsPaletteId());

  Future<void> select(WindowsPalette palette) async {
    if (state == palette) return;
    state = palette;
    await _persistence.setWindowsPaletteId(palette.id);
  }
}
