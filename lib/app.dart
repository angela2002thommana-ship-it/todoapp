import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/todo_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/todo_screen.dart';
import 'services/auth_service.dart';

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  static const Color _background = Color(0xFF120B08);
  static const Color _surface = Color(0xFF21140F);
  static const Color _elevatedSurface = Color(0xFF2C1A12);
  static const Color _deepOrange = Color(0xFF9E481F);
  static const Color _orange = Color(0xFFC96828);
  static const Color _lightOrange = Color(0xFFE6A15A);
  static const Color _cream = Color(0xFFF5E6D3);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'My Todo List',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _background,
        colorScheme: const ColorScheme.dark(
          primary: _orange,
          onPrimary: _background,
          secondary: _lightOrange,
          onSecondary: _background,
          surface: _surface,
          onSurface: _cream,
          error: Colors.redAccent,
          onError: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: _background,
          foregroundColor: _lightOrange,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleTextStyle: TextStyle(
            color: _cream,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        iconTheme: const IconThemeData(color: _lightOrange),
        textTheme: ThemeData.dark().textTheme.apply(
          bodyColor: _cream,
          displayColor: _cream,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: _orange,
            foregroundColor: _background,
            disabledBackgroundColor: Colors.grey,
            disabledForegroundColor: Colors.white54,
            textStyle: const TextStyle(fontWeight: FontWeight.w900),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: _lightOrange,
            side: const BorderSide(color: _orange),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: _lightOrange),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: _orange,
          foregroundColor: _background,
          elevation: 8,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _elevatedSurface,
          labelStyle: const TextStyle(color: _lightOrange),
          hintStyle: const TextStyle(color: Colors.white54),
          prefixIconColor: _lightOrange,
          suffixIconColor: _lightOrange,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: _orange.withValues(alpha: 0.35)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _lightOrange, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.redAccent),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
          ),
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return _orange;
            }
            return _elevatedSurface;
          }),
          checkColor: const WidgetStatePropertyAll(_background),
          side: const BorderSide(color: _lightOrange),
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return _lightOrange;
            }
            return Colors.white70;
          }),
          trackColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return _orange.withValues(alpha: 0.5);
            }
            return Colors.white12;
          }),
        ),
        sliderTheme: const SliderThemeData(
          activeTrackColor: _orange,
          inactiveTrackColor: Color(0xFF57301D),
          thumbColor: _lightOrange,
          overlayColor: Color(0x33C96828),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: _lightOrange,
          linearTrackColor: Color(0xFF57301D),
          circularTrackColor: Color(0xFF57301D),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0x55C96828),
          thickness: 1,
        ),
        chipTheme: ChipThemeData(
          backgroundColor: _elevatedSurface,
          selectedColor: _lightOrange,
          disabledColor: Color(0xFF35251D),
          labelStyle: const TextStyle(
            color: _cream,
            fontWeight: FontWeight.w600,
          ),
          secondaryLabelStyle: const TextStyle(
            color: _background,
            fontWeight: FontWeight.w800,
          ),
          side: BorderSide(color: _orange.withValues(alpha: 0.4)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: _surface,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: const TextStyle(
            color: _lightOrange,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
          contentTextStyle: const TextStyle(color: _cream),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: _orange.withValues(alpha: 0.4)),
          ),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: _background,
          surfaceTintColor: Colors.transparent,
          modalBackgroundColor: _background,
          showDragHandle: true,
          dragHandleColor: _lightOrange,
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: _elevatedSurface,
          contentTextStyle: const TextStyle(
            color: _cream,
            fontWeight: FontWeight.w600,
          ),
          actionTextColor: _lightOrange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        popupMenuTheme: PopupMenuThemeData(
          color: _elevatedSurface,
          surfaceTintColor: Colors.transparent,
          textStyle: const TextStyle(color: _cream),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: _orange.withValues(alpha: 0.4)),
          ),
        ),
        listTileTheme: const ListTileThemeData(
          iconColor: _lightOrange,
          textColor: _cream,
        ),
        datePickerTheme: const DatePickerThemeData(
          backgroundColor: _surface,
          headerBackgroundColor: _deepOrange,
          headerForegroundColor: _cream,
          weekdayStyle: TextStyle(
            color: _lightOrange,
            fontWeight: FontWeight.w800,
          ),
          dayForegroundColor: WidgetStatePropertyAll(_cream),
          todayForegroundColor: WidgetStatePropertyAll(_lightOrange),
          todayBorder: BorderSide(color: _orange, width: 1.5),
          yearForegroundColor: WidgetStatePropertyAll(_cream),
          surfaceTintColor: Colors.transparent,
        ),
        timePickerTheme: const TimePickerThemeData(
          backgroundColor: _surface,
          hourMinuteTextColor: _cream,
          hourMinuteColor: _elevatedSurface,
          dialHandColor: _orange,
          dialBackgroundColor: Color(0xFF352016),
          dialTextColor: _cream,
          entryModeIconColor: _lightOrange,
          dayPeriodTextColor: _cream,
          dayPeriodColor: _elevatedSurface,
        ),
      ),
      home: StreamBuilder<User?>(
        stream: AuthService.instance.authStateChanges,
        initialData: AuthService.instance.currentUser,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(color: _lightOrange),
              ),
            );
          }

          final user = snapshot.data;

          if (user == null) {
            return const AuthScreen();
          }

          return AuthenticatedApp(user: user);
        },
      ),
    );
  }
}

class AuthenticatedApp extends StatefulWidget {
  final User user;

  const AuthenticatedApp({super.key, required this.user});

  @override
  State<AuthenticatedApp> createState() => _AuthenticatedAppState();
}

class _AuthenticatedAppState extends State<AuthenticatedApp> {
  bool _showOnboarding = true;

  void _finishOnboarding() {
    setState(() {
      _showOnboarding = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      key: ValueKey(widget.user.uid),
      create: (_) => TodoProvider(userId: widget.user.uid)..loadTodos(),
      child: _showOnboarding
          ? OnboardingScreen(onFinished: _finishOnboarding)
          : const TodoScreen(),
    );
  }
}
