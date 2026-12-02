import 'dart:async';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import 'theming/vscode_color_map.dart';
import 'workbench_theme.dart';

/// An entry in a [WorkbenchThemeController]'s theme list.
///
/// Carries a user-facing [label], the bundled asset [filename] that
/// backs the theme, and the [brightness] of that theme. `filename`
/// is the stable identifier used for persistence and selection;
/// `brightness` is the pairing key the controller uses in
/// [ThemeMode.system] mode (§spec:platform-brightness-sync).
@immutable
class WorkbenchThemeEntry {
  final String label;
  final String filename;
  final Brightness brightness;

  const WorkbenchThemeEntry({
    required this.label,
    required this.filename,
    required this.brightness,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WorkbenchThemeEntry &&
          label == other.label &&
          filename == other.filename &&
          brightness == other.brightness;

  @override
  int get hashCode => Object.hash(label, filename, brightness);
}

/// Owns active workbench theme state and exposes a theme-list / pick API.
///
/// The controller loads VS Code color theme JSON from the bundled
/// assets shipped with `workbench_shell`, builds a [WorkbenchTheme]
/// via [WorkbenchTheme.fromVscodeColorMap], and publishes it through
/// [ChangeNotifier]. Host apps mount the controller near the widget
/// tree root and read [theme] to install the extension on
/// [ThemeData].
///
/// The host app is responsible for persistence — the controller
/// accepts initial values for [themeMode], [preferredLight], and
/// [preferredDark], emits changes through `notifyListeners`, but does
/// not talk to any preferences store.
///
/// In [ThemeMode.system] the controller subscribes to
/// [PlatformDispatcher.onPlatformBrightnessChanged] and keeps the
/// active theme paired with the OS appearance via [preferredLight] /
/// [preferredDark]. In [ThemeMode.light] / [ThemeMode.dark] the
/// platform signal is ignored and the active theme is the preferred
/// slot of the named brightness. See SPEC §spec:platform-brightness-sync.
///
/// The controller also carries a [highContrast] flag, read from
/// [AccessibilityFeatures.highContrast] and kept in step through
/// [PlatformDispatcher.onAccessibilityFeaturesChanged]. While the theme
/// mode is [ThemeMode.system], [autoDetectHighContrast] is on and the flag
/// is set, the active theme is [preferredHighContrastDark] or
/// [preferredHighContrastLight] for the OS brightness, as VS Code's
/// `window.autoDetectHighContrast` picks it. A host whose embedder reports
/// no high-contrast signal sets [highContrast] itself. See SPEC
/// §spec:high-contrast.
class WorkbenchThemeController extends ChangeNotifier {
  /// Default bundled themes shipped with `workbench_shell`.
  static const List<WorkbenchThemeEntry> defaultAvailableThemes = [
    WorkbenchThemeEntry(
      label: 'Dark 2026',
      filename: '2026_dark.json',
      brightness: Brightness.dark,
    ),
    WorkbenchThemeEntry(
      label: 'Light 2026',
      filename: '2026_light.json',
      brightness: Brightness.light,
    ),
    WorkbenchThemeEntry(
      label: 'Dark Modern',
      filename: 'dark_modern.json',
      brightness: Brightness.dark,
    ),
    WorkbenchThemeEntry(
      label: 'Light Modern',
      filename: 'light_modern.json',
      brightness: Brightness.light,
    ),
    WorkbenchThemeEntry(
      label: 'Dark+ (Visual Studio)',
      filename: 'dark_plus.json',
      brightness: Brightness.dark,
    ),
    WorkbenchThemeEntry(
      label: 'Light+ (Visual Studio)',
      filename: 'light_plus.json',
      brightness: Brightness.light,
    ),
    WorkbenchThemeEntry(
      label: 'Monokai',
      filename: 'monokai.json',
      brightness: Brightness.dark,
    ),
    WorkbenchThemeEntry(
      label: 'Solarized Dark',
      filename: 'solarized_dark.json',
      brightness: Brightness.dark,
    ),
    WorkbenchThemeEntry(
      label: 'Solarized Light',
      filename: 'solarized_light.json',
      brightness: Brightness.light,
    ),
    WorkbenchThemeEntry(
      label: 'Dark High Contrast',
      filename: _defaultHighContrastDark,
      brightness: Brightness.dark,
    ),
    WorkbenchThemeEntry(
      label: 'Light High Contrast',
      filename: _defaultHighContrastLight,
      brightness: Brightness.light,
    ),
  ];

  // workbenchThemeService.ts: ThemeSettingDefaults.COLOR_THEME_HC_DARK and
  // COLOR_THEME_HC_LIGHT, the defaults of
  // `workbench.preferredHighContrastColorTheme` and
  // `workbench.preferredHighContrastLightColorTheme`.
  static const String _defaultHighContrastDark = 'hc_black.json';
  static const String _defaultHighContrastLight = 'hc_light.json';

  /// Shared brightness subscriptions, keyed by dispatcher, so multiple
  /// controllers can observe one [PlatformDispatcher] and unsubscribe in
  /// any order. See [_BrightnessHub].
  static final Map<PlatformDispatcher, _DispatcherHub> _brightnessHubs = {};

  /// Shared accessibility-feature subscriptions, keyed by dispatcher, for
  /// the same reason as [_brightnessHubs].
  static final Map<PlatformDispatcher, _DispatcherHub> _accessibilityHubs =
      {};

  final VscodeColorThemeLoader _loader;
  final List<WorkbenchThemeEntry> _availableThemes;
  final Map<String, WorkbenchTheme> _cache = {};
  final String? _chromeFontFamily;
  final String? _editorFontFamily;
  final double? _editorFontSize;
  final PlatformDispatcher _platformDispatcher;

  WorkbenchTheme _theme;
  String _selectedFilename;
  ThemeMode _themeMode;
  String _preferredLight;
  String _preferredDark;
  String _preferredHighContrastDark;
  String _preferredHighContrastLight;
  bool _highContrast;
  bool _platformHighContrast;
  bool _autoDetectHighContrast;
  Future<void> _pendingResolution = Future.value();
  bool _disposed = false;

  WorkbenchThemeController._({
    required WorkbenchTheme initialTheme,
    required String initialFilename,
    required List<WorkbenchThemeEntry> availableThemes,
    required this._loader,
    required this._chromeFontFamily,
    required this._editorFontFamily,
    required this._editorFontSize,
    required this._themeMode,
    required this._preferredLight,
    required this._preferredDark,
    required this._preferredHighContrastDark,
    required this._preferredHighContrastLight,
    required bool? highContrast,
    required this._autoDetectHighContrast,
    required this._platformDispatcher,
  }) : _theme = initialTheme,
       _selectedFilename = initialFilename,
       _availableThemes = List.unmodifiable(availableThemes),
       _platformHighContrast =
           _platformDispatcher.accessibilityFeatures.highContrast,
       _highContrast =
           highContrast ??
           _platformDispatcher.accessibilityFeatures.highContrast {
    _installPlatformListeners();
    _pendingResolution = _resolveActiveTheme();
  }
  // Intentionally not caching [initialTheme] under [initialFilename].
  // The initial theme is a synchronous placeholder (usually built from
  // an empty VscodeColorMap) for the first frame — not the real bundled
  // theme. Caching it here poisons [selectTheme] forever:
  // `selectTheme(initialFilename)` would hit the already-selected
  // short-circuit (or the cache-hit branch after a detour through
  // another theme) and never actually load the real asset.

  /// Create a controller seeded with a synchronous fallback theme.
  ///
  /// The host app typically passes a theme derived from an empty
  /// [VscodeColorMap] so the first frame has usable chrome. After
  /// mount, the controller resolves the real bundle for the active
  /// brightness slot asynchronously; await [pendingResolution] in
  /// tests if you need the resolved theme before asserting.
  ///
  /// [themeMode] selects how the active theme is chosen:
  /// - [ThemeMode.system]: paired with [PlatformDispatcher.platformBrightness]
  ///   via [preferredLight] / [preferredDark].
  /// - [ThemeMode.light] / [ThemeMode.dark]: pinned to the named slot
  ///   regardless of OS brightness.
  ///
  /// [highContrast] seeds the high-contrast flag; when null the controller
  /// reads [AccessibilityFeatures.highContrast] from the dispatcher.
  /// [autoDetectHighContrast] mirrors VS Code's
  /// `window.autoDetectHighContrast` and defaults to on.
  factory WorkbenchThemeController({
    required WorkbenchTheme initialTheme,
    String initialFilename = 'dark_modern.json',
    List<WorkbenchThemeEntry> availableThemes = defaultAvailableThemes,
    VscodeColorThemeLoader loader = const VscodeColorThemeLoader(),
    String? chromeFontFamily,
    String? editorFontFamily,
    double? editorFontSize,
    ThemeMode themeMode = ThemeMode.system,
    String preferredLight = 'light_modern.json',
    String preferredDark = 'dark_modern.json',
    String preferredHighContrastDark = _defaultHighContrastDark,
    String preferredHighContrastLight = _defaultHighContrastLight,
    bool? highContrast,
    bool autoDetectHighContrast = true,
    PlatformDispatcher? platformDispatcher,
  }) {
    return WorkbenchThemeController._(
      initialTheme: initialTheme,
      initialFilename: initialFilename,
      availableThemes: availableThemes,
      loader: loader,
      chromeFontFamily: chromeFontFamily,
      editorFontFamily: editorFontFamily,
      editorFontSize: editorFontSize,
      themeMode: themeMode,
      preferredLight: preferredLight,
      preferredDark: preferredDark,
      preferredHighContrastDark: preferredHighContrastDark,
      preferredHighContrastLight: preferredHighContrastLight,
      highContrast: highContrast,
      autoDetectHighContrast: autoDetectHighContrast,
      platformDispatcher:
          platformDispatcher ?? WidgetsBinding.instance.platformDispatcher,
    );
  }

  /// Active [WorkbenchTheme]. Install on `ThemeData.extensions`.
  WorkbenchTheme get theme => _theme;

  /// Filename of the active theme (e.g. `dark_modern.json`).
  String get selectedFilename => _selectedFilename;

  /// Themes the user can pick from.
  List<WorkbenchThemeEntry> get availableThemes => _availableThemes;

  /// Current theme mode. [ThemeMode.system] tracks the OS brightness;
  /// [ThemeMode.light] / [ThemeMode.dark] pin the active theme to the
  /// matching preferred slot.
  ThemeMode get themeMode => _themeMode;

  /// Filename of the preferred light theme. Active in [ThemeMode.light]
  /// and in [ThemeMode.system] when the OS is in light mode.
  String get preferredLight => _preferredLight;

  /// Filename of the preferred dark theme. Active in [ThemeMode.dark]
  /// and in [ThemeMode.system] when the OS is in dark mode.
  String get preferredDark => _preferredDark;

  /// Filename of the preferred high-contrast dark theme. Active in
  /// [ThemeMode.system] when the OS is dark and high contrast is in force.
  /// VS Code `workbench.preferredHighContrastColorTheme`.
  String get preferredHighContrastDark => _preferredHighContrastDark;

  /// Filename of the preferred high-contrast light theme. Active in
  /// [ThemeMode.system] when the OS is light and high contrast is in force.
  /// VS Code `workbench.preferredHighContrastLightColorTheme`.
  String get preferredHighContrastLight => _preferredHighContrastLight;

  /// Whether the OS asks for high contrast. Follows
  /// [AccessibilityFeatures.highContrast], which Flutter's Windows and Linux
  /// embedders report and the macOS embedder does not. A host that reads
  /// the signal itself, such as macOS **Increase contrast**, sets it here.
  /// The dispatcher's reading overwrites it only when that reading changes,
  /// so an unrelated accessibility-feature change leaves a host's value in
  /// place.
  bool get highContrast => _highContrast;

  /// Whether [highContrast] switches the active theme in
  /// [ThemeMode.system]. VS Code `window.autoDetectHighContrast`, which
  /// defaults to on.
  bool get autoDetectHighContrast => _autoDetectHighContrast;

  /// Effective brightness of the active theme.
  ///
  /// Reads the entry's declared [WorkbenchThemeEntry.brightness] when
  /// the active filename matches a known entry. Hosts wire this to
  /// platform-native window-chrome APIs (§spec:platform-brightness-sync).
  Brightness get brightness => _brightnessFor(_selectedFilename);

  /// A future that completes when any in-flight theme resolution
  /// finishes. Tests await this after triggering a mode/preferred
  /// change to observe the resolved state.
  Future<void> get pendingResolution => _pendingResolution;

  /// Resolve the active theme from the current [themeMode] /
  /// [preferredLight] / [preferredDark] / OS brightness combination.
  ///
  /// Loads the underlying asset if necessary. Hosts and tests rarely
  /// call this directly — the controller calls it on construction and
  /// when state mutates — but exposing it lets tests await the first
  /// resolution synchronously after construction.
  Future<void> resolveActiveTheme() {
    _pendingResolution = _resolveActiveTheme();
    return _pendingResolution;
  }

  set themeMode(ThemeMode value) {
    if (_disposed || _themeMode == value) return;
    _themeMode = value;
    notifyListeners();
    _pendingResolution = _resolveActiveTheme();
  }

  set preferredLight(String filename) {
    if (_disposed || _preferredLight == filename) return;
    _preferredLight = filename;
    notifyListeners();
    if (!_highContrastActive && _activeBrightness() == Brightness.light) {
      _pendingResolution = _resolveActiveTheme();
    }
  }

  set preferredDark(String filename) {
    if (_disposed || _preferredDark == filename) return;
    _preferredDark = filename;
    notifyListeners();
    if (!_highContrastActive && _activeBrightness() == Brightness.dark) {
      _pendingResolution = _resolveActiveTheme();
    }
  }

  set preferredHighContrastDark(String filename) {
    if (_disposed || _preferredHighContrastDark == filename) return;
    _preferredHighContrastDark = filename;
    notifyListeners();
    if (_highContrastActive && _activeBrightness() == Brightness.dark) {
      _pendingResolution = _resolveActiveTheme();
    }
  }

  set preferredHighContrastLight(String filename) {
    if (_disposed || _preferredHighContrastLight == filename) return;
    _preferredHighContrastLight = filename;
    notifyListeners();
    if (_highContrastActive && _activeBrightness() == Brightness.light) {
      _pendingResolution = _resolveActiveTheme();
    }
  }

  set highContrast(bool value) {
    if (_disposed || _highContrast == value) return;
    _highContrast = value;
    notifyListeners();
    _pendingResolution = _resolveActiveTheme();
  }

  set autoDetectHighContrast(bool value) {
    if (_disposed || _autoDetectHighContrast == value) return;
    _autoDetectHighContrast = value;
    notifyListeners();
    _pendingResolution = _resolveActiveTheme();
  }

  /// Load and activate [filename].
  ///
  /// Updates the matching [preferredLight] / [preferredDark] slot
  /// based on the picked theme's brightness. Picking a theme of the
  /// brightness opposite the current OS in [ThemeMode.system] flips
  /// `themeMode` to [ThemeMode.light] / [ThemeMode.dark] to match
  /// (§spec:platform-brightness-sync observable behaviour). While high
  /// contrast is in force, a pick of the OS brightness lands in
  /// [preferredHighContrastDark] / [preferredHighContrastLight] instead, as
  /// VS Code writes the preferred high-contrast setting then.
  ///
  /// No-op if the theme is already active. Results are cached so
  /// re-selecting a theme is synchronous on subsequent calls. If the
  /// asset fails to load, the current theme is retained.
  Future<void> selectTheme(String filename) async {
    if (_disposed) return;

    final pickedBrightness = _brightnessFor(filename);

    if (_highContrastActive &&
        pickedBrightness == _platformDispatcher.platformBrightness) {
      if (pickedBrightness == Brightness.light) {
        _preferredHighContrastLight = filename;
      } else {
        _preferredHighContrastDark = filename;
      }
      await _loadAndActivate(filename);
      return;
    }

    // Update preferred slot for the picked brightness so the next
    // OS-appearance flip lands on the user's choice.
    if (pickedBrightness == Brightness.light) {
      _preferredLight = filename;
    } else {
      _preferredDark = filename;
    }

    // In system mode, picking a theme of the opposite brightness
    // flips the mode to match — the user has expressed intent for a
    // specific brightness right now, overriding the OS signal.
    if (_themeMode == ThemeMode.system) {
      final osBrightness = _platformDispatcher.platformBrightness;
      if (pickedBrightness != osBrightness) {
        _themeMode = pickedBrightness == Brightness.light
            ? ThemeMode.light
            : ThemeMode.dark;
      }
    }

    await _loadAndActivate(filename);
  }

  Future<void> _resolveActiveTheme() async {
    if (_disposed) return;
    final target = _resolveTargetFilename();
    await _loadAndActivate(target);
  }

  String _resolveTargetFilename() {
    switch (_themeMode) {
      case ThemeMode.light:
        return _preferredLight;
      case ThemeMode.dark:
        return _preferredDark;
      case ThemeMode.system:
        final dark = _platformDispatcher.platformBrightness == Brightness.dark;
        if (_highContrastActive) {
          return dark
              ? _preferredHighContrastDark
              : _preferredHighContrastLight;
        }
        return dark ? _preferredDark : _preferredLight;
    }
  }

  /// Whether the preferred high-contrast slots are in force: the mode
  /// follows the system, auto-detection is on and the flag is set
  /// (themeConfiguration.ts `getPreferredColorScheme`).
  bool get _highContrastActive =>
      _themeMode == ThemeMode.system && _autoDetectHighContrast && _highContrast;

  Brightness _activeBrightness() {
    switch (_themeMode) {
      case ThemeMode.light:
        return Brightness.light;
      case ThemeMode.dark:
        return Brightness.dark;
      case ThemeMode.system:
        return _platformDispatcher.platformBrightness;
    }
  }

  Brightness _brightnessFor(String filename) {
    for (final entry in _availableThemes) {
      if (entry.filename == filename) return entry.brightness;
    }
    // Unknown filename — treat as dark by default. Hosts that pass
    // bespoke filenames should declare an entry with the right
    // brightness; the conservative fallback is dark since most
    // bundled / community themes lean dark.
    return Brightness.dark;
  }

  Future<void> _loadAndActivate(String filename) async {
    if (_disposed) return;

    final cached = _cache[filename];
    if (cached != null) {
      if (_selectedFilename == filename && identical(_theme, cached)) {
        return;
      }
      _selectedFilename = filename;
      _theme = cached;
      notifyListeners();
      return;
    }

    final map = await _loader.loadAsset(filename);
    if (_disposed) return;
    final resolved = WorkbenchTheme.fromVscodeColorMap(
      map,
      chromeFontFamily: _chromeFontFamily,
      editorFontFamily: _editorFontFamily,
      editorFontSize: _editorFontSize,
    );
    _cache[filename] = resolved;
    _selectedFilename = filename;
    _theme = resolved;
    notifyListeners();
  }

  void _installPlatformListeners() {
    _brightnessHubs
        .putIfAbsent(
          _platformDispatcher,
          () => _DispatcherHub(
            read: () => _platformDispatcher.onPlatformBrightnessChanged,
            write: (handler) =>
                _platformDispatcher.onPlatformBrightnessChanged = handler,
          ),
        )
        .add(_handlePlatformBrightnessChanged);
    _accessibilityHubs
        .putIfAbsent(
          _platformDispatcher,
          () => _DispatcherHub(
            read: () => _platformDispatcher.onAccessibilityFeaturesChanged,
            write: (handler) =>
                _platformDispatcher.onAccessibilityFeaturesChanged = handler,
          ),
        )
        .add(_handleAccessibilityFeaturesChanged);
  }

  void _removePlatformListeners() {
    _unsubscribe(_brightnessHubs, _handlePlatformBrightnessChanged);
    _unsubscribe(_accessibilityHubs, _handleAccessibilityFeaturesChanged);
  }

  void _unsubscribe(
    Map<PlatformDispatcher, _DispatcherHub> hubs,
    VoidCallback handler,
  ) {
    final hub = hubs[_platformDispatcher];
    if (hub == null) return;
    hub.remove(handler);
    if (hub.isEmpty) {
      hub.restore();
      hubs.remove(_platformDispatcher);
    }
  }

  void _handleAccessibilityFeaturesChanged() {
    if (_disposed) return;
    final reported = _platformDispatcher.accessibilityFeatures.highContrast;
    if (reported == _platformHighContrast) return;
    _platformHighContrast = reported;
    highContrast = reported;
  }

  void _handlePlatformBrightnessChanged() {
    if (_disposed) return;
    if (_themeMode != ThemeMode.system) return;
    _pendingResolution = _resolveActiveTheme();
  }

  @override
  void dispose() {
    _disposed = true;
    _removePlatformListeners();
    super.dispose();
  }
}

/// Fans one single-handler [PlatformDispatcher] slot, such as
/// [PlatformDispatcher.onPlatformBrightnessChanged] or
/// [PlatformDispatcher.onAccessibilityFeaturesChanged], out to any number
/// of [WorkbenchThemeController]s sharing that dispatcher.
///
/// The dispatcher stores a single handler per slot. Chaining controllers through
/// it directly cannot be unwound for out-of-order disposal: a controller
/// restoring its captured "previous" handler resurrects an already-
/// disposed controller's callback. The hub keeps an order-independent
/// subscriber list and restores the original handler only once the last
/// subscriber leaves.
class _DispatcherHub {
  _DispatcherHub({
    required VoidCallback? Function() read,
    required this._write,
  }) : _previous = read() {
    _write(_dispatch);
  }

  final void Function(VoidCallback?) _write;
  final VoidCallback? _previous;
  final List<VoidCallback> _handlers = [];

  bool get isEmpty => _handlers.isEmpty;

  void add(VoidCallback handler) => _handlers.add(handler);

  void remove(VoidCallback handler) => _handlers.remove(handler);

  void restore() => _write(_previous);

  void _dispatch() {
    _previous?.call();
    // Copy first: a handler may dispose its controller mid-dispatch,
    // mutating _handlers.
    for (final handler in List.of(_handlers)) {
      handler();
    }
  }
}
