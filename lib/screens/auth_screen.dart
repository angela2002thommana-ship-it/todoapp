import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../services/auth_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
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

  Color get _background => Theme.of(context).colorScheme.surface;

  Color get _deepOrange => Theme.of(context).colorScheme.primary;

  Color get _orange => Theme.of(context).colorScheme.secondary;

  Color get _lightOrange => Theme.of(context).colorScheme.tertiary;

  Color get _text => Theme.of(context).colorScheme.onSurface;

  Color get _muted => Theme.of(context).colorScheme.onSurfaceVariant;

  LinearGradient get _luxuryGradient {
    final scheme = Theme.of(context).colorScheme;

    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [scheme.primary, scheme.secondary, scheme.tertiary],
    );
  }

  Future<void> _signInWithGoogle() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await AuthService.instance.signInWithGoogle();
    } on GoogleSignInException catch (error) {
      if (!mounted) return;

      if (error.code == GoogleSignInExceptionCode.canceled) {
        // The user closed the Google account picker.
        return;
      }

      setState(() {
        _errorMessage = 'Google sign-in failed. Please check your Google configuration and try again.';
      });
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = switch (error.code) {
          'popup-closed-by-user' => 'Google sign-in was cancelled.',
          'popup-blocked' => 'Your browser blocked the Google sign-in popup.',
          'account-exists-with-different-credential' => 'An account already exists with this email using another sign-in method.',
          'network-request-failed' =>
            'Network error. Check your internet connection.',
          'unauthorized-domain' =>
            'This website domain is not authorised for Google sign-in.',
          'missing-google-id-token' =>
            'Google authentication did not return a valid token.',
          _ => error.message ?? 'Google sign-in failed. Please try again.',
        };
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Unable to sign in with Google. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _googleSignInButton() {
    return SizedBox(
      width: double.infinity,
      height: 49,
      child: OutlinedButton(
        onPressed: _isLoading ? null : _signInWithGoogle,
        style: OutlinedButton.styleFrom(
          foregroundColor: _text,
          side: BorderSide(color: _orange.withValues(alpha: 0.4)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
              child: SvgPicture.network(
                'https://fonts.gstatic.com/s/i/productlogos/googleg/v6/24px.svg',
                width: 23,
                height: 23,
                placeholderBuilder: (context) => const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 1.5),
                ),
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.g_mobiledata,
                    color: Color(0xFF4285F4),
                    size: 27,
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Continue with Google',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ],
        ),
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
    _nameController.dispose();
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
        await AuthService.instance.signUp(
          email: email,
          password: password,
          displayName: _nameController.text.trim(),
        );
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
      _nameController.clear();
      _passwordController.clear();
    });
  }

  Widget _buildBranding() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.surfaceContainerHighest,
                Theme.of(context).colorScheme.surfaceContainerLow,
              ],
            ),
            border: Border.all(
              color: _lightOrange.withValues(alpha: 0.75),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: _orange.withValues(alpha: 0.25),
                blurRadius: 25,
                spreadRadius: 2,
              ),
              const BoxShadow(
                color: Colors.black54,
                blurRadius: 15,
                offset: Offset(0, 7),
              ),
            ],
          ),
          child: Icon(
            Icons.auto_awesome_rounded,
            color: _lightOrange,
            size: 37,
          ),
        ),
        const SizedBox(height: 17),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            return _luxuryGradient.createShader(bounds);
          },
          child: const Text(
            'MY TODOAPP',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w900,
              letterSpacing: 3,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 76,
          height: 2.5,
          decoration: BoxDecoration(
            gradient: _luxuryGradient,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: _orange.withValues(alpha: 0.55),
                blurRadius: 12,
                spreadRadius: 1,
              ),
            ],
          ),
        ),
        const SizedBox(height: 11),
        Text(
          'PLAN WITH PURPOSE. ACHIEVE WITH EASE.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _muted,
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _gradientButton({
    required String text,
    required VoidCallback? onPressed,
    required bool loading,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: double.infinity,
      height: 51,
      decoration: BoxDecoration(
        gradient: onPressed == null
            ? LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.surfaceContainerHighest,
                  Theme.of(context).colorScheme.surfaceContainerLow,
                ],
              )
            : _luxuryGradient,
        borderRadius: BorderRadius.circular(15),
        boxShadow: onPressed == null
            ? []
            : [
                BoxShadow(
                  color: _orange.withValues(alpha: 0.30),
                  blurRadius: 19,
                  spreadRadius: 1,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: _background,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: loading
            ? SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(color: _text, strokeWidth: 2),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    text,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Icon(Icons.arrow_forward_rounded, size: 19),
                ],
              ),
      ),
    );
  }

  Widget _buildNameField() {
    return TextFormField(
      controller: _nameController,
      textCapitalization: TextCapitalization.words,
      keyboardType: TextInputType.name,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.name],
      style: TextStyle(color: _text, fontSize: 14, fontWeight: FontWeight.w600),
      decoration: _fieldDecoration(
        label: 'Full name',
        icon: Icons.person_outline_rounded,
      ),
      validator: (value) {
        if (!_isLogin) {
          final name = value?.trim() ?? '';

          if (name.isEmpty) {
            return 'Please enter your full name.';
          }

          if (name.length < 2) {
            return 'Name must contain at least 2 characters.';
          }
        }

        return null;
      },
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: _muted, fontSize: 12),
      floatingLabelStyle: TextStyle(
        color: _lightOrange,
        fontWeight: FontWeight.w700,
      ),
      prefixIcon: Icon(icon, color: _lightOrange, size: 20),
      suffixIcon: suffixIcon,
      filled: true,

      fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: _orange.withValues(alpha: 0.28),
          width: 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _lightOrange, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.redAccent, width: 1.4),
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
      textAlign: TextAlign.start,
      style: TextStyle(color: _text, fontSize: 14, fontWeight: FontWeight.w600),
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
      decoration: _fieldDecoration(
        label: label,
        icon: icon,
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
                  size: 19,
                ),
              )
            : null,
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

  Widget _buildAuthCard() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 25),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).colorScheme.surfaceContainerHighest,
            Theme.of(context).colorScheme.surface,
            Theme.of(context).colorScheme.surfaceContainerLow,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _lightOrange.withValues(alpha: 0.35),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: _orange.withValues(alpha: 0.12),
            blurRadius: 28,
            spreadRadius: 1,
          ),
          const BoxShadow(
            color: Colors.black54,
            blurRadius: 22,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  _isLogin ? 'Welcome Back' : 'Create Your Account',
                  key: ValueKey(_isLogin),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _text,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  _isLogin
                      ? 'Sign in and continue your journey.'
                      : 'Start organising your day with purpose.',
                  key: ValueKey('subtitle_$_isLogin'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 25),

              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                child: _isLogin
                    ? const SizedBox.shrink()
                    : Column(
                        children: [
                          _buildNameField(),
                          const SizedBox(height: 17),
                        ],
                      ),
              ),

              _buildField(
                controller: _emailController,
                label: 'Email address',
                icon: Icons.email_outlined,
                password: false,
              ),
              const SizedBox(height: 17),

              _buildField(
                controller: _passwordController,
                label: 'Password',
                icon: Icons.lock_outline_rounded,
                password: true,
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: const Color(0xFF5B211B).withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: Colors.redAccent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: Color(0xFFFF8A80),
                        size: 18,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: Color(0xFFFFB4AA),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 23),

              _gradientButton(
                text: _isLogin ? 'SIGN IN' : 'CREATE ACCOUNT',
                onPressed: _isLoading ? null : _submit,
                loading: _isLoading,
              ),

              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 1,
                      color: _orange.withValues(alpha: 0.2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'OR',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: 1,
                      color: _orange.withValues(alpha: 0.2),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Google sign-in button is now in the correct position.
              _googleSignInButton(),

              const SizedBox(height: 9),

              TextButton(
                onPressed: _isLoading ? null : _switchMode,
                style: TextButton.styleFrom(
                  foregroundColor: _lightOrange,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    _isLogin
                        ? "Don't have an account?  Register"
                        : 'Already have an account?  Sign in',
                    key: ValueKey('switch_$_isLogin'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ambientGlow({required double size, required Color color}) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.19),
              color.withValues(alpha: 0.06),
              Colors.transparent,
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      resizeToAvoidBottomInset: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: _background),
          Positioned(
            top: -150,
            left: -120,
            child: _ambientGlow(size: 380, color: _deepOrange),
          ),
          Positioned(
            bottom: -170,
            right: -130,
            child: _ambientGlow(size: 420, color: _orange),
          ),
          Positioned(
            top: 180,
            right: -190,
            child: _ambientGlow(size: 300, color: _lightOrange),
          ),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _particleController,
              builder: (context, child) {
                return CustomPaint(
                  painter: _ParticlePainter(
                    progress: _particleController.value,
                    primary: Theme.of(context).colorScheme.primary,
                    secondary: Theme.of(context).colorScheme.secondary,
                    tertiary: Theme.of(context).colorScheme.tertiary,
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 24,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(0.0, constraints.maxHeight - 48),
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
                                        _buildBranding(),
                                        const SizedBox(height: 30),
                                        _buildAuthCard(),
                                        const SizedBox(height: 23),
                                        Text(
                                          'YOUR DAY. YOUR GOALS. YOUR PROGRESS.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: _muted,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 1.1,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : SizedBox(
                                  key: ValueKey('auth-loading'),
                                  height: 100,
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: _lightOrange,
                                      strokeWidth: 2.2,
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
}

class _ParticlePainter extends CustomPainter {
  final double progress;
  final Color primary;
  final Color secondary;
  final Color tertiary;

  _ParticlePainter({
    required this.progress,
    required this.primary,
    required this.secondary,
    required this.tertiary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(27);

    for (int i = 0; i < 36; i++) {
      final x = random.nextDouble() * size.width;
      final baseY = random.nextDouble() * size.height;
      final speed = 0.12 + random.nextDouble() * 0.35;

      final y = (baseY - progress * size.height * speed) % size.height;

      final radius = 1.5 + random.nextDouble() * 3.5;
      final phase = progress * math.pi * 2 + i;

      final opacity = (0.20 + (math.sin(phase) + 1) * 0.16)
          .clamp(0.0, 0.65)
          .toDouble();

      final particleColor = i % 3 == 0
          ? primary
          : i % 3 == 1
          ? secondary
          : tertiary;

      final center = Offset(x, y);

      final glowPaint = Paint()
        ..color = particleColor.withValues(alpha: opacity * 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      canvas.drawCircle(center, radius * 2, glowPaint);

      final particlePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = particleColor.withValues(alpha: opacity);

      canvas.drawCircle(center, radius, particlePaint);

      final highlightPaint = Paint()
        ..color = Color.lerp(
          tertiary,
          Colors.white,
          0.45,
        )!.withValues(alpha: opacity * 0.8)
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
    return oldDelegate.progress != progress ||
        oldDelegate.primary != primary ||
        oldDelegate.secondary != secondary ||
        oldDelegate.tertiary != tertiary;
  }
}
