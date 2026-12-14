import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum DynamicIslandDisplayMode { alwaysVisible, whileTimerRuns }

class AppThemeController extends ChangeNotifier {
  AppThemeController._();

  static final AppThemeController instance = AppThemeController._();

  static const _modeKey = 'app_theme_mode';
  static const _familyKey = 'app_theme_family';
  static const _shadeKey = 'app_theme_shade';

  static const _dynamicIslandKey = 'advanced_dynamic_island_enabled';
  static const _dynamicIslandDisplayModeKey =
      'advanced_dynamic_island_display_mode';

  static const _componentColorPrefix = 'advanced_component_color_';

  static const Set<String> customizableComponents = {
    'background',
    'card',
    'text',
    'button',
    'icon',
    'fab',
    'progress',
    'dynamicIslandBackground',
    'dynamicIslandText',
    'dynamicIslandIcon',
    'dynamicIslandBorder',
    'dynamicIslandGlow',
  };

  ThemeMode _themeMode = ThemeMode.dark;
  String _colorFamily = 'espresso';
  int _colorShade = 600;

  // Advanced theme settings.
  bool _dynamicIslandEnabled = true;

  // Always Visible is the default display mode.
  DynamicIslandDisplayMode _dynamicIslandDisplayMode =
      DynamicIslandDisplayMode.alwaysVisible;

  final Map<String, Color> _customColors = {};

  ThemeMode get themeMode => _themeMode;
  String get colorFamily => _colorFamily;
  int get colorShade => _colorShade;

  bool get dynamicIslandEnabled => _dynamicIslandEnabled;

  DynamicIslandDisplayMode get dynamicIslandDisplayMode =>
      _dynamicIslandDisplayMode;

  bool get isDynamicIslandAlwaysVisible =>
      _dynamicIslandDisplayMode == DynamicIslandDisplayMode.alwaysVisible;

  bool get isDynamicIslandTimerOnly =>
      _dynamicIslandDisplayMode == DynamicIslandDisplayMode.whileTimerRuns;

  Color? componentColor(String component) {
    if (!customizableComponents.contains(component)) return null;
    return _customColors[component];
  }

  bool hasCustomColor(String component) {
    return _customColors.containsKey(component);
  }

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();

    final savedMode = preferences.getString(_modeKey);
    final savedFamily = preferences.getString(_familyKey);
    final savedShade = preferences.getInt(_shadeKey);

    _themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == savedMode,
      orElse: () => ThemeMode.dark,
    );

    _colorFamily = AppPalette.colorFamilies.containsKey(savedFamily)
        ? savedFamily!
        : 'espresso';

    _colorShade =
        AppPalette.colorFamilies[_colorFamily]!.containsKey(savedShade)
        ? savedShade!
        : 600;

    _dynamicIslandEnabled = preferences.getBool(_dynamicIslandKey) ?? true;

    final savedDisplayMode = preferences.getString(
      _dynamicIslandDisplayModeKey,
    );

    _dynamicIslandDisplayMode = DynamicIslandDisplayMode.values.firstWhere(
      (mode) => mode.name == savedDisplayMode,
      orElse: () => DynamicIslandDisplayMode.alwaysVisible,
    );

    _customColors.clear();

    for (final component in customizableComponents) {
      final savedColor = preferences.getInt('$_componentColorPrefix$component');

      if (savedColor != null) {
        _customColors[component] = Color(savedColor);
      }
    }

    notifyListeners();
  }

  // --------------------------------------------------
  // GLOBAL THEME SETTINGS
  // --------------------------------------------------

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;

    _themeMode = mode;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_modeKey, mode.name);

    notifyListeners();
  }

  Future<void> setColorFamily(String family) async {
    if (!AppPalette.colorFamilies.containsKey(family)) return;

    _colorFamily = family;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_familyKey, family);

    notifyListeners();
  }

  Future<void> setColorShade(int shade) async {
    if (!AppPalette.colorFamilies[_colorFamily]!.containsKey(shade)) {
      return;
    }

    _colorShade = shade;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_shadeKey, shade);

    notifyListeners();
  }

  // --------------------------------------------------
  // DYNAMIC ISLAND SETTINGS
  // --------------------------------------------------

  Future<void> setDynamicIslandEnabled(bool enabled) async {
    if (_dynamicIslandEnabled == enabled) return;

    _dynamicIslandEnabled = enabled;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_dynamicIslandKey, enabled);

    notifyListeners();
  }

  Future<void> setDynamicIslandDisplayMode(
    DynamicIslandDisplayMode mode,
  ) async {
    if (_dynamicIslandDisplayMode == mode) return;

    _dynamicIslandDisplayMode = mode;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_dynamicIslandDisplayModeKey, mode.name);

    notifyListeners();
  }

  // --------------------------------------------------
  // ADVANCED COMPONENT COLOURS
  // --------------------------------------------------

  Future<void> setComponentColor(String component, Color color) async {
    if (!customizableComponents.contains(component)) return;

    _customColors[component] = color;

    final preferences = await SharedPreferences.getInstance();

    await preferences.setInt(
      '$_componentColorPrefix$component',
      color.toARGB32(),
    );

    notifyListeners();
  }

  Future<void> clearComponentColor(String component) async {
    if (!customizableComponents.contains(component)) return;

    _customColors.remove(component);

    final preferences = await SharedPreferences.getInstance();

    await preferences.remove('$_componentColorPrefix$component');

    notifyListeners();
  }

  Future<void> clearAllComponentColors() async {
    final preferences = await SharedPreferences.getInstance();

    for (final component in customizableComponents) {
      await preferences.remove('$_componentColorPrefix$component');
    }

    _customColors.clear();

    notifyListeners();
  }

  // --------------------------------------------------
  // RESET ADVANCED THEMING
  // --------------------------------------------------

  Future<void> resetAdvancedTheme() async {
    final preferences = await SharedPreferences.getInstance();

    for (final component in customizableComponents) {
      await preferences.remove('$_componentColorPrefix$component');
    }

    _customColors.clear();

    _dynamicIslandEnabled = true;
    _dynamicIslandDisplayMode = DynamicIslandDisplayMode.alwaysVisible;

    await preferences.setBool(_dynamicIslandKey, true);
    await preferences.setString(
      _dynamicIslandDisplayModeKey,
      DynamicIslandDisplayMode.alwaysVisible.name,
    );

    notifyListeners();
  }

  // --------------------------------------------------
  // RESET ALL THEME SETTINGS
  // --------------------------------------------------

  Future<void> resetAllThemes() async {
    final preferences = await SharedPreferences.getInstance();

    _themeMode = ThemeMode.dark;
    _colorFamily = 'espresso';
    _colorShade = 600;

    _dynamicIslandEnabled = true;
    _dynamicIslandDisplayMode = DynamicIslandDisplayMode.alwaysVisible;

    _customColors.clear();

    await preferences.remove(_modeKey);
    await preferences.remove(_familyKey);
    await preferences.remove(_shadeKey);

    for (final component in customizableComponents) {
      await preferences.remove('$_componentColorPrefix$component');
    }

    await preferences.setBool(_dynamicIslandKey, true);
    await preferences.setString(
      _dynamicIslandDisplayModeKey,
      DynamicIslandDisplayMode.alwaysVisible.name,
    );

    notifyListeners();
  }
}

class AppPalette {
  static const Map<String, Map<int, Color>> colorFamilies = {
    'espresso': {
      50: Color(0xFFFFF3E8),
      100: Color(0xFFFFE0C2),
      200: Color(0xFFFFC18F),
      300: Color(0xFFF5A15E),
      400: Color(0xFFE7833D),
      500: Color(0xFFD96D2D),
      600: Color(0xFFC96828),
      700: Color(0xFF9E481F),
      800: Color(0xFF713018),
      900: Color(0xFF3D1C11),
    },
    'purple': {
      50: Color(0xFFF3E5F5),
      100: Color(0xFFE1BEE7),
      200: Color(0xFFCE93D8),
      300: Color(0xFFBA68C8),
      400: Color(0xFFAB47BC),
      500: Color(0xFF9C27B0),
      600: Color(0xFF8E24AA),
      700: Color(0xFF7B1FA2),
      800: Color(0xFF6A1B9A),
      900: Color(0xFF4A148C),
    },
    'pink': {
      50: Color(0xFFFCE4EC),
      100: Color(0xFFF8BBD0),
      200: Color(0xFFF48FB1),
      300: Color(0xFFF06292),
      400: Color(0xFFEC407A),
      500: Color(0xFFE91E63),
      600: Color(0xFFD81B60),
      700: Color(0xFFC2185B),
      800: Color(0xFFAD1457),
      900: Color(0xFF880E4F),
    },
    'violet': {
      50: Color(0xFFEDE7F6),
      100: Color(0xFFD1C4E9),
      200: Color(0xFFB39DDB),
      300: Color(0xFF9575CD),
      400: Color(0xFF7E57C2),
      500: Color(0xFF673AB7),
      600: Color(0xFF5E35B1),
      700: Color(0xFF512DA8),
      800: Color(0xFF4527A0),
      900: Color(0xFF311B92),
    },
    'yellow': {
      50: Color(0xFFFFFDE7),
      100: Color(0xFFFFF9C4),
      200: Color(0xFFFFF59D),
      300: Color(0xFFFFF176),
      400: Color(0xFFFFEE58),
      500: Color(0xFFFFEB3B),
      600: Color(0xFFFDD835),
      700: Color(0xFFFBC02D),
      800: Color(0xFFF9A825),
      900: Color(0xFFF57F17),
    },
    'blue': {
      50: Color(0xFFE3F2FD),
      100: Color(0xFFBBDEFB),
      200: Color(0xFF90CAF9),
      300: Color(0xFF64B5F6),
      400: Color(0xFF42A5F5),
      500: Color(0xFF2196F3),
      600: Color(0xFF1E88E5),
      700: Color(0xFF1976D2),
      800: Color(0xFF1565C0),
      900: Color(0xFF0D47A1),
    },
    'green': {
      50: Color(0xFFE8F5E9),
      100: Color(0xFFC8E6C9),
      200: Color(0xFFA5D6A7),
      300: Color(0xFF81C784),
      400: Color(0xFF66BB6A),
      500: Color(0xFF4CAF50),
      600: Color(0xFF43A047),
      700: Color(0xFF388E3C),
      800: Color(0xFF2E7D32),
      900: Color(0xFF1B5E20),
    },
    'red': {
      50: Color(0xFFFFEBEE),
      100: Color(0xFFFFCDD2),
      200: Color(0xFFEF9A9A),
      300: Color(0xFFE57373),
      400: Color(0xFFEF5350),
      500: Color(0xFFF44336),
      600: Color(0xFFE53935),
      700: Color(0xFFD32F2F),
      800: Color(0xFFC62828),
      900: Color(0xFFB71C1C),
    },

    'cyan': {
      50: Color(0xFFE0F7FA),
      100: Color(0xFFB2EBF2),
      200: Color(0xFF80DEEA),
      300: Color(0xFF4DD0E1),
      400: Color(0xFF26C6DA),
      500: Color(0xFF00BCD4),
      600: Color(0xFF00ACC1),
      700: Color(0xFF0097A7),
      800: Color(0xFF00838F),
      900: Color(0xFF006064),
    },
    'indigo': {
      50: Color(0xFFE8EAF6),
      100: Color(0xFFC5CAE9),
      200: Color(0xFF9FA8DA),
      300: Color(0xFF7986CB),
      400: Color(0xFF5C6BC0),
      500: Color(0xFF3F51B5),
      600: Color(0xFF3949AB),
      700: Color(0xFF303F9F),
      800: Color(0xFF283593),
      900: Color(0xFF1A237E),
    },
    'deepOrange': {
      50: Color(0xFFFBE9E7),
      100: Color(0xFFFFCCBC),
      200: Color(0xFFFFAB91),
      300: Color(0xFFFF8A65),
      400: Color(0xFFFF7043),
      500: Color(0xFFFF5722),
      600: Color(0xFFF4511E),
      700: Color(0xFFE64A19),
      800: Color(0xFFD84315),
      900: Color(0xFFBF360C),
    },
    'lime': {
      50: Color(0xFFF9FBE7),
      100: Color(0xFFF0F4C3),
      200: Color(0xFFE6EE9C),
      300: Color(0xFFDCE775),
      400: Color(0xFFD4E157),
      500: Color(0xFFCDDC39),
      600: Color(0xFFC0CA33),
      700: Color(0xFFAFB42B),
      800: Color(0xFF9E9D24),
      900: Color(0xFF827717),
    },
    'amber': {
      50: Color(0xFFFFF8E1),
      100: Color(0xFFFFECB3),
      200: Color(0xFFFFE082),
      300: Color(0xFFFFD54F),
      400: Color(0xFFFFCA28),
      500: Color(0xFFFFC107),
      600: Color(0xFFFFB300),
      700: Color(0xFFFFA000),
      800: Color(0xFFFF8F00),
      900: Color(0xFFFF6F00),
    },
    'brown': {
      50: Color(0xFFEFEBE9),
      100: Color(0xFFD7CCC8),
      200: Color(0xFFBCAAA4),
      300: Color(0xFFA1887F),
      400: Color(0xFF8D6E63),
      500: Color(0xFF795548),
      600: Color(0xFF6D4C41),
      700: Color(0xFF5D4037),
      800: Color(0xFF4E342E),
      900: Color(0xFF3E2723),
    },
    'blueGrey': {
      50: Color(0xFFECEFF1),
      100: Color(0xFFCFD8DC),
      200: Color(0xFFB0BEC5),
      300: Color(0xFF90A4AE),
      400: Color(0xFF78909C),
      500: Color(0xFF607D8B),
      600: Color(0xFF546E7A),
      700: Color(0xFF455A64),
      800: Color(0xFF37474F),
      900: Color(0xFF263238),
    },
    'magenta': {
      50: Color(0xFFFCE4EC),
      100: Color(0xFFF8BBD0),
      200: Color(0xFFF48FB1),
      300: Color(0xFFEC407A),
      400: Color(0xFFD81B60),
      500: Color(0xFFC2185B),
      600: Color(0xFFAD1457),
      700: Color(0xFF880E4F),
      800: Color(0xFF6A1B4D),
      900: Color(0xFF4A1035),
    },
    'mint': {
      50: Color(0xFFE8F5E9),
      100: Color(0xFFC8E6C9),
      200: Color(0xFFA5D6A7),
      300: Color(0xFF81C784),
      400: Color(0xFF66BB6A),
      500: Color(0xFF4CAF50),
      600: Color(0xFF43A047),
      700: Color(0xFF388E3C),
      800: Color(0xFF2E7D32),
      900: Color(0xFF1B5E20),
    },

    'teal': {
      50: Color(0xFFE0F2F1),
      100: Color(0xFFB2DFDB),
      200: Color(0xFF80CBC4),
      300: Color(0xFF4DB6AC),
      400: Color(0xFF26A69A),
      500: Color(0xFF009688),
      600: Color(0xFF00897B),
      700: Color(0xFF00796B),
      800: Color(0xFF00695C),
      900: Color(0xFF004D40),
    },
  };

  static const Map<int, String> shadeLabels = {
    50: '50',
    100: '100',
    200: '200',
    300: '300',
    400: '400',
    500: '500',
    600: '600',
    700: '700',
    800: '800',
    900: '900',
  };

  static Color primary(AppThemeController controller) {
    return colorFamilies[controller.colorFamily]![controller.colorShade]!;
  }

  static ThemeData lightTheme(AppThemeController controller) {
    final seed = primary(controller);

    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
    ).copyWith(primary: seed, surface: Colors.white);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.white,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF242424),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFFF8F8F8),
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: seed,
        foregroundColor: Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF5F5F5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  static ThemeData darkTheme(AppThemeController controller) {
    final seed = primary(controller);
    final isEspresso = controller.colorFamily == 'espresso';

    final background = isEspresso
        ? const Color(0xFF120B08)
        : const Color(0xFF101014);

    final surface = isEspresso
        ? const Color(0xFF21140F)
        : const Color(0xFF1C1C23);

    final elevated = isEspresso
        ? const Color(0xFF2C1A12)
        : const Color(0xFF282832);

    final foreground = isEspresso
        ? const Color(0xFFF5E6D3)
        : const Color(0xFFF2F0F7);

    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    ).copyWith(primary: seed, surface: surface, onSurface: foreground);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: seed,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: foreground,
          fontSize: 20,
          fontWeight: FontWeight.w900,
        ),
      ),
      iconTheme: IconThemeData(color: seed),
      textTheme: ThemeData.dark().textTheme.apply(
        bodyColor: foreground,
        displayColor: foreground,
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: seed,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: seed,
        foregroundColor: Colors.white,
        elevation: 8,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: elevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
      dividerTheme: DividerThemeData(color: seed.withValues(alpha: 0.25)),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: elevated,
        surfaceTintColor: Colors.transparent,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: seed),
    );
  }
}
