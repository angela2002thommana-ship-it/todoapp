import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AnimationController _entranceController;
  late final AnimationController _particleController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _showContent = false;

  String? _errorMessage;

  static const Color _orange = Color(0xFFFF6A00);
  static const Color _deepOrange = Color(0xFFFF4500);
  static const Color _lightOrange = Color(0xFFFFB347);
  static const Color _mutedOrange = Color(0xFFFFC078);
  Widget _buildScreenTitle() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) {
              return const LinearGradient(
                colors: [_deepOrange, _orange, _lightOrange],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ).createShader(bounds);
            },
            child: const Text(
              'MY TODOAPP',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                letterSpacing: 3,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Container(
            width: 85,
            height: 3,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_deepOrange, _orange, _lightOrange],
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: _orange.withValues(alpha: 0.6),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();

    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: Curves.easeOutCubic,
          ),
        );

    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;

      setState(() => _showContent = true);
      _entranceController.forward();
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _entranceController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      if (_isLogin) {
        await AuthService.instance.signIn(email: email, password: password);
      } else {
        await AuthService.instance.signUp(email: email, password: password);
      }
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = switch (error.code) {
          'invalid-email' => 'Please enter a valid email address.',
          'user-not-found' => 'No account found. Please register first.',
          'wrong-password' => 'Incorrect password. Try again.',
          'invalid-credential' => 'Invalid email or password.',
          'user-disabled' => 'This account has been disabled.',
          'email-already-in-use' =>
            'An account already exists with this email.',
          'weak-password' =>
            'Choose a stronger password with at least 6 characters.',
          'network-request-failed' =>
            'Network error. Check your internet connection.',
          'too-many-requests' => 'Too many attempts. Please try again later.',
          'operation-not-allowed' =>
            'This authentication method is currently unavailable.',
          _ => error.message ?? 'Authentication failed. Please try again.',
        };
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Something went wrong. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _switchMode() {
    if (_isLoading) return;

    setState(() {
      _isLogin = !_isLogin;
      _errorMessage = null;
      _obscurePassword = true;
      _formKey.currentState?.reset();
      _passwordController.clear();
    });
  }

  Widget _gradientButton({
    required String text,
    required VoidCallback? onPressed,
    required bool loading,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: onPressed == null
                ? [Colors.grey.shade800, Colors.grey.shade700]
                : const [_deepOrange, _orange, _lightOrange],
          ),
          borderRadius: BorderRadius.circular(15),
          boxShadow: onPressed == null
              ? []
              : const [
                  BoxShadow(
                    color: Color(0x88FF6A00),
                    blurRadius: 20,
                    spreadRadius: 1,
                    offset: Offset(0, 5),
                  ),
                ],
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            shadowColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          child: loading
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Text(
                  text,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool password,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: password && _obscurePassword,
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      keyboardType: password
          ? TextInputType.visiblePassword
          : TextInputType.emailAddress,
      textInputAction: password ? TextInputAction.done : TextInputAction.next,
      autofillHints: password
          ? (_isLogin
                ? const [AutofillHints.password]
                : const [AutofillHints.newPassword])
          : const [AutofillHints.email],
      onFieldSubmitted: password ? (_) => _submit() : null,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _mutedOrange, fontSize: 13),
        prefixIcon: Icon(icon, color: _lightOrange, size: 21),
        suffixIcon: password
            ? IconButton(
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: _lightOrange,
                ),
              )
            : null,
        filled: true,
        fillColor: const Color(0xFF17110D),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xAA9B4815), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _orange, width: 1.6),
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
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return password
              ? 'Please enter your password.'
              : 'Please enter your email.';
        }

        if (!password &&
            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())) {
          return 'Enter a valid email address.';
        }

        if (password && !_isLogin && value.length < 6) {
          return 'Password must be at least 6 characters.';
        }

        return null;
      },
    );
  }

  @override
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      resizeToAvoidBottomInset: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFF050505)),

          Positioned(
            top: -130,
            left: -100,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _deepOrange.withValues(alpha: 0.20),
                    _orange.withValues(alpha: 0.06),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          Positioned(
            bottom: -150,
            right: -110,
            child: Container(
              width: 360,
              height: 360,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _orange.withValues(alpha: 0.17),
                    _deepOrange.withValues(alpha: 0.05),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          Positioned.fill(
            child: AnimatedBuilder(
              animation: _particleController,
              builder: (context, child) {
                return CustomPaint(
                  painter: _ParticlePainter(
                    progress: _particleController.value,
                  ),
                );
              },
            ),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 24,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 48,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 430),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 500),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeIn,
                          child: _showContent
                              ? FadeTransition(
                                  key: const ValueKey('auth-content'),
                                  opacity: _fadeAnimation,
                                  child: SlideTransition(
                                    position: _slideAnimation,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _buildScreenTitle(),
                                        _buildAuthCard(),
                                      ],
                                    ),
                                  ),
                                )
                              : const SizedBox(
                                  key: ValueKey('auth-loading'),
                                  height: 100,
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: _orange,
                                      strokeWidth: 2.5,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAuthCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: const Color(0xDD090909),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xCCFF6A00), width: 1.2),
        boxShadow: const [
          BoxShadow(color: Color(0x44FF6A00), blurRadius: 25, spreadRadius: 1),
          BoxShadow(color: Colors.black, blurRadius: 20, offset: Offset(0, 10)),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) {
                return const LinearGradient(
                  colors: [_deepOrange, _orange, _lightOrange],
                ).createShader(bounds);
              },
              child: Text(
                _isLogin ? 'Welcome Back' : 'Join the Journey',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                ),
              ),
            ),

            const SizedBox(height: 8),

            Text(
              _isLogin
                  ? 'Sign in to continue to your tasks.'
                  : 'Create an account and manage your tasks anywhere.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFFFD2A6),
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 22),

            _buildField(
              controller: _emailController,
              label: 'Email address',
              icon: Icons.email_outlined,
              password: false,
            ),

            const SizedBox(height: 15),

            _buildField(
              controller: _passwordController,
              label: 'Password',
              icon: Icons.lock_outline_rounded,
              password: true,
            ),

            if (_errorMessage != null) ...[
              const SizedBox(height: 13),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFFF8A80),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],

            const SizedBox(height: 22),

            _gradientButton(
              text: _isLogin ? 'SIGN IN' : 'CREATE ACCOUNT',
              onPressed: _isLoading ? null : _submit,
              loading: _isLoading,
            ),

            const SizedBox(height: 10),

            TextButton(
              onPressed: _isLoading ? null : _switchMode,
              style: TextButton.styleFrom(
                foregroundColor: _lightOrange,
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: Text(
                _isLogin
                    ? "Don't have an account? Register"
                    : 'Already have an account? Sign in',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  final double progress;

  _ParticlePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(27);

    for (int i = 0; i < 36; i++) {
      final x = random.nextDouble() * size.width;
      final baseY = random.nextDouble() * size.height;

      final speed = 0.12 + random.nextDouble() * 0.35;

      final y = (baseY - progress * size.height * speed) % size.height;

      final radius = 1.5 + random.nextDouble() * 4.0;

      final phase = progress * math.pi * 2 + i;

      final opacity = (0.25 + (math.sin(phase) + 1) * 0.2).clamp(0.0, 0.7);

      final center = Offset(x, y);

      final glowPaint = Paint()
        ..color = Color.fromRGBO(255, 106, 0, opacity * 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      canvas.drawCircle(center, radius * 2, glowPaint);

      final particlePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = i % 2 == 0
            ? Color.fromRGBO(255, 140, 40, opacity)
            : Color.fromRGBO(255, 190, 110, opacity);

      canvas.drawCircle(center, radius, particlePaint);

      final highlightPaint = Paint()
        ..color = Color.fromRGBO(255, 220, 180, opacity * 0.9)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(
        Offset(x - radius * 0.3, y - radius * 0.3),
        radius * 0.2,
        highlightPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
