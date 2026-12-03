import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/todo_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/todo_screen.dart';
import 'services/auth_service.dart';

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  static const Color _background = Color(0xFF050505);
  static const Color _surface = Color(0xFF101010);
  static const Color _deepOrange = Color(0xFFFF4500);
  static const Color _orange = Color(0xFFFF6A00);
  static const Color _lightOrange = Color(0xFFFFB347);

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
          onPrimary: Colors.black,
          secondary: _lightOrange,
          onSecondary: Colors.black,
          surface: _surface,
          onSurface: Colors.white,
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
            color: _lightOrange,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        iconTheme: const IconThemeData(color: _orange),
        textTheme: ThemeData.dark().textTheme.apply(
          bodyColor: Colors.white,
          displayColor: Colors.white,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: _orange,
            foregroundColor: Colors.black,
            disabledBackgroundColor: Colors.grey.shade800,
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
          foregroundColor: Colors.black,
          elevation: 8,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _surface,
          labelStyle: const TextStyle(color: _lightOrange),
          hintStyle: const TextStyle(color: Colors.white54),
          prefixIconColor: _orange,
          suffixIconColor: _lightOrange,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: _orange.withValues(alpha: 0.4)),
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
            return _surface;
          }),
          checkColor: const WidgetStatePropertyAll(Colors.black),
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
          inactiveTrackColor: Color(0xFF51270F),
          thumbColor: _lightOrange,
          overlayColor: Color(0x33FF6A00),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: _orange,
          linearTrackColor: Color(0xFF51270F),
          circularTrackColor: Color(0xFF51270F),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0x55FF6A00),
          thickness: 1,
        ),
        chipTheme: ChipThemeData(
          backgroundColor: _surface,
          selectedColor: _lightOrange,
          disabledColor: Colors.grey.shade900,
          labelStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
          secondaryLabelStyle: const TextStyle(
            color: Colors.black,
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
          contentTextStyle: const TextStyle(color: Colors.white70),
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
          backgroundColor: _surface,
          contentTextStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
          actionTextColor: _lightOrange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        popupMenuTheme: PopupMenuThemeData(
          color: _surface,
          surfaceTintColor: Colors.transparent,
          textStyle: const TextStyle(color: Colors.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: _orange.withValues(alpha: 0.4)),
          ),
        ),
        listTileTheme: const ListTileThemeData(
          iconColor: _orange,
          textColor: Colors.white,
        ),
        datePickerTheme: const DatePickerThemeData(
          backgroundColor: _surface,
          headerBackgroundColor: _deepOrange,
          headerForegroundColor: Colors.black,
          weekdayStyle: TextStyle(
            color: _lightOrange,
            fontWeight: FontWeight.w800,
          ),
          dayForegroundColor: WidgetStatePropertyAll(Colors.white),
          todayForegroundColor: WidgetStatePropertyAll(_lightOrange),
          todayBorder: BorderSide(color: _orange, width: 1.5),
          yearForegroundColor: WidgetStatePropertyAll(Colors.white),
          surfaceTintColor: Colors.transparent,
        ),
        timePickerTheme: const TimePickerThemeData(
          backgroundColor: _surface,
          hourMinuteTextColor: Colors.white,
          hourMinuteColor: Color(0xFF301607),
          dialHandColor: _orange,
          dialBackgroundColor: Color(0xFF211208),
          dialTextColor: Colors.white,
          entryModeIconColor: _lightOrange,
          dayPeriodTextColor: Colors.white,
          dayPeriodColor: Color(0xFF301607),
        ),
      ),
      home: StreamBuilder<User?>(
        stream: AuthService.instance.authStateChanges,
        initialData: AuthService.instance.currentUser,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator(color: _orange)),
            );
          }

          final user = snapshot.data;

          if (user == null) {
            return const AuthScreen();
          }

          return ChangeNotifierProvider(
            key: ValueKey(user.uid),
            create: (_) => TodoProvider(userId: user.uid)..loadTodos(),
            child: const TodoScreen(),
          );
        },
      ),
    );
  }
}
