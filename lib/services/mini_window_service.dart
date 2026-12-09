import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:window_manager/window_manager.dart';

import '../core/constants.dart';
import '../core/platform_capabilities.dart';

/// Desktop-only always-on-top mini window.
///
/// `home_widget` covers Android and iOS only, so on desktop the "widget"
/// experience is a small always-on-top window showing the same briefing.
///
/// `window_manager` 0.7 exposes a synchronous API backed by nativeapi, so no
/// initialization step or `await` is required.
class MiniWindowService {
  MiniWindowService(this.capabilities);

  final PlatformCapabilities capabilities;

  bool _mini = false;

  bool get isSupported => capabilities.supportsMiniWindow;
  bool get isMini => _mini;

  /// Notifies the UI when the window mode changes.
  final ValueNotifier<bool> miniMode = ValueNotifier<bool>(false);

  Window? get _window {
    if (!isSupported) return null;
    try {
      return WindowManager.instance.getCurrent();
    } catch (e) {
      debugPrint('get window failed: $e');
      return null;
    }
  }

  /// Apply the initial window configuration.
  void initialize() {
    final window = _window;
    if (window == null) return;
    try {
      window.title = kAppName;
      window.setSize(const Size(1080, 720).toNative(), false);
      window.minimumSize = const Size(360, 480).toNative();
      window.center();
      window.show();
    } catch (e) {
      debugPrint('window init failed: $e');
    }
  }

  /// Toggle between the full window and the compact always-on-top card.
  void setMini(bool value) {
    final window = _window;
    if (window == null) return;
    _mini = value;
    miniMode.value = value;
    try {
      if (value) {
        window.isResizable = false;
        window.minimumSize = const Size(320, 420).toNative();
        window.setSize(const Size(400, 520).toNative(), true);
        window.isAlwaysOnTop = true;
        window.titleBarStyle = TitleBarStyle.hidden;
      } else {
        window.titleBarStyle = TitleBarStyle.normal;
        window.isAlwaysOnTop = false;
        window.isResizable = true;
        window.minimumSize = const Size(360, 480).toNative();
        window.setSize(const Size(1080, 720).toNative(), true);
        window.center();
      }
    } catch (e) {
      debugPrint('mini window toggle failed: $e');
    }
  }

  void dispose() {
    miniMode.dispose();
  }
}
