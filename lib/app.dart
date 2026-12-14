import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/todo_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/todo_screen.dart';
import 'services/auth_service.dart';
import 'theme/app_theme_controller.dart';

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = AppThemeController.instance;

    return AnimatedBuilder(
      animation: themeController,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'My Todo List',
          theme: AppPalette.lightTheme(themeController),
          darkTheme: AppPalette.darkTheme(themeController),
          themeMode: themeController.themeMode,
          home: StreamBuilder<User?>(
            stream: AuthService.instance.authStateChanges,
            initialData: AuthService.instance.currentUser,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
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
      },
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
