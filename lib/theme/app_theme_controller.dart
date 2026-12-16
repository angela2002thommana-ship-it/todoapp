import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  static const MethodChannel _dynamicIslandChannel = MethodChannel(
    'com.example.todoapp/dynamic_island',
  );

  static const Set<String> customizableComponents = {
    'appBar',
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

  bool _dynamicIslandEnabled = true;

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
    if (!customizableComponents.contains(component)) {
      return null;
    }

    return _customColors[component];
  }

  bool hasCustomColor(String component) {
    return _customColors.containsKey(component);
  }

  // --------------------------------------------------
  // LOAD SAVED SETTINGS
  // --------------------------------------------------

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

    await _syncDynamicIslandTheme();
  }

  // --------------------------------------------------
  // DYNAMIC ISLAND THEME SYNCHRONISATION
  // --------------------------------------------------

  Future<void> _syncDynamicIslandTheme() async {
    try {
      if (!_dynamicIslandEnabled) {
        await _dynamicIslandChannel.invokeMethod('hideOverlay');
        return;
      }

      final primary = AppPalette.primary(this);

      final brightness = _themeMode == ThemeMode.system
          ? WidgetsBinding.instance.platformDispatcher.platformBrightness
          : _themeMode == ThemeMode.dark
          ? Brightness.dark
          : Brightness.light;

      final isDark = brightness == Brightness.dark;

      final defaultBackground = isDark
          ? (_colorFamily == 'espresso'
                ? const Color(0xFF21140F)
                : const Color(0xFF1C1C23))
          : Colors.white;

      final defaultText = isDark
          ? const Color(0xFFF5E6D3)
          : const Color(0xFF242424);

      final background =
          componentColor('dynamicIslandBackground') ?? defaultBackground;

      final text = componentColor('dynamicIslandText') ?? defaultText;

      final icon = componentColor('dynamicIslandIcon') ?? primary;

      final border =
          componentColor('dynamicIslandBorder') ??
          primary.withValues(alpha: 0.75);

      final glow =
          componentColor('dynamicIslandGlow') ??
          primary.withValues(alpha: 0.40);

      await _dynamicIslandChannel.invokeMethod('updateOverlayTheme', {
        'backgroundColor': background.toARGB32(),
        'textColor': text.toARGB32(),
        'accentColor': icon.toARGB32(),
        'borderColor': border.toARGB32(),
        'glowColor': glow.toARGB32(),
      });
    } catch (error) {
      debugPrint('Dynamic Island theme sync: $error');
    }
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
    await _syncDynamicIslandTheme();
  }

  Future<void> setColorFamily(String family) async {
    if (!AppPalette.colorFamilies.containsKey(family)) {
      return;
    }

    _colorFamily = family;

    final preferences = await SharedPreferences.getInstance();

    await preferences.setString(_familyKey, family);

    notifyListeners();
    await _syncDynamicIslandTheme();
  }

  Future<void> setColorShade(int shade) async {
    if (!AppPalette.colorFamilies[_colorFamily]!.containsKey(shade)) {
      return;
    }

    _colorShade = shade;

    final preferences = await SharedPreferences.getInstance();

    await preferences.setInt(_shadeKey, shade);

    notifyListeners();
    await _syncDynamicIslandTheme();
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
    await _syncDynamicIslandTheme();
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
    await _syncDynamicIslandTheme();
  }

  Future<void> clearComponentColor(String component) async {
    if (!customizableComponents.contains(component)) return;

    _customColors.remove(component);

    final preferences = await SharedPreferences.getInstance();

    await preferences.remove('$_componentColorPrefix$component');

    notifyListeners();
    await _syncDynamicIslandTheme();
  }

  Future<void> clearAllComponentColors() async {
    final preferences = await SharedPreferences.getInstance();

    for (final component in customizableComponents) {
      await preferences.remove('$_componentColorPrefix$component');
    }

    _customColors.clear();

    notifyListeners();
    await _syncDynamicIslandTheme();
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
    await _syncDynamicIslandTheme();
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
    await _syncDynamicIslandTheme();
  }
}

// ======================================================
// APP PALETTE
// ======================================================

class AppPalette {
  static const List<int> shades = [
    50,
    100,
    200,
    300,
    400,
    500,
    600,
    700,
    800,
    900,
  ];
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
  // Base colours for all 18 colour families.
  static const Map<String, Color> _baseColors = {
    'espresso': Color(0xFFC96828),
    'purple': Color(0xFF9C27B0),
    'pink': Color(0xFFE91E63),
    'violet': Color(0xFF673AB7),
    'yellow': Color(0xFFFFC107),
    'blue': Color(0xFF2196F3),
    'green': Color(0xFF4CAF50),
    'red': Color(0xFFF44336),
    'cyan': Color(0xFF00BCD4),
    'indigo': Color(0xFF3F51B5),
    'deepOrange': Color(0xFFFF5722),
    'lime': Color(0xFF8BC34A),
    'amber': Color(0xFFFFC107),
    'brown': Color(0xFF795548),
    'blueGrey': Color(0xFF607D8B),
    'magenta': Color(0xFFD81B60),
    'mint': Color(0xFF3EB489),
    'teal': Color(0xFF009688),
  };

  // Creates the 10 shades for each family.
  static Map<int, Color> _createShades(Color base) {
    final Map<int, Color> result = {};

    for (final shade in shades) {
      final Color color;

      if (shade < 500) {
        final amount = (500 - shade) / 500;
        color = Color.lerp(Colors.white, base, 1 - amount)!;
      } else if (shade == 500) {
        color = base;
      } else {
        final amount = (shade - 500) / 500;
        color = Color.lerp(base, Colors.black, amount * 0.75)!;
      }

      result[shade] = color;
    }

    return result;
  }

  // All colour families and their shades.
  static final Map<String, Map<int, Color>> colorFamilies = {
    for (final entry in _baseColors.entries)
      entry.key: _createShades(entry.value),
  };

  // Returns the currently selected primary colour.
  static Color primary(AppThemeController controller) {
    return colorFamilies[controller.colorFamily]![controller.colorShade] ??
        colorFamilies['espresso']![600]!;
  }

  // --------------------------------------------------
  // LIGHT THEME
  // --------------------------------------------------

  static ThemeData lightTheme(AppThemeController controller) {
    final primaryColor = primary(controller);

    const background = Color(0xFFF8F5F2);
    const surface = Colors.white;
    const textColor = Color(0xFF242424);

    final customBackground =
        controller.componentColor('background') ?? background;

    final customCard = controller.componentColor('card') ?? surface;

    final customText = controller.componentColor('text') ?? textColor;

    final customAppBar = controller.componentColor('appBar') ?? primaryColor;

    final customButton = controller.componentColor('button') ?? primaryColor;

    final customIcon = controller.componentColor('icon') ?? primaryColor;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: Brightness.light,
        primary: primaryColor,
        surface: surface,
      ),
      scaffoldBackgroundColor: customBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: customAppBar,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: customCard,
        elevation: 2,
        margin: const EdgeInsets.all(8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      textTheme: ThemeData.light().textTheme.apply(
        bodyColor: customText,
        displayColor: customText,
      ),
      iconTheme: IconThemeData(color: customIcon),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: customButton,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: controller.componentColor('fab') ?? primaryColor,
        foregroundColor: Colors.white,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: controller.componentColor('progress') ?? primaryColor,
      ),
    );
  }

  // --------------------------------------------------
  // DARK THEME
  // --------------------------------------------------

  static ThemeData darkTheme(AppThemeController controller) {
    final primaryColor = primary(controller);

    final isEspresso = controller.colorFamily == 'espresso';

    final background = isEspresso
        ? const Color(0xFF120B08)
        : const Color(0xFF121218);

    final surface = isEspresso
        ? const Color(0xFF21140F)
        : const Color(0xFF1E1E27);

    const textColor = Color(0xFFF5E6D3);

    final customBackground =
        controller.componentColor('background') ?? background;

    final customCard = controller.componentColor('card') ?? surface;

    final customText = controller.componentColor('text') ?? textColor;

    final customAppBar = controller.componentColor('appBar') ?? surface;

    final customButton = controller.componentColor('button') ?? primaryColor;

    final customIcon = controller.componentColor('icon') ?? primaryColor;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: Brightness.dark,
        primary: primaryColor,
        surface: surface,
      ),
      scaffoldBackgroundColor: customBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: customAppBar,
        foregroundColor: textColor,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: customCard,
        elevation: 3,
        margin: const EdgeInsets.all(8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      textTheme: ThemeData.dark().textTheme.apply(
        bodyColor: customText,
        displayColor: customText,
      ),
      iconTheme: IconThemeData(color: customIcon),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: customButton,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: controller.componentColor('fab') ?? primaryColor,
        foregroundColor: Colors.white,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: controller.componentColor('progress') ?? primaryColor,
      ),
    );
  }
}
