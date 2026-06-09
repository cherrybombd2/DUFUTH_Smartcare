import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/navigation/post_auth_destination.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/brand_mark.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.authService,
  });

  static const routeName = '/login';

  final AuthService authService;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSubmitting = false;
  bool _isPasswordResetting = false;
  bool _rememberMe = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadRememberPreference();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadRememberPreference() async {
    final rememberMe = await widget.authService.shouldRememberSession();
    if (!mounted) {
      return;
    }
    setState(() {
      _rememberMe = rememberMe;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await widget.authService.signInWithEmailPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      await widget.authService.setRememberSession(_rememberMe);

      final profile = await widget.authService.verifyToken();

      if (!mounted) {
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (context) => buildPostAuthDestination(
            authService: widget.authService,
            profile: profile,
            onSignOut: () async {
              await widget.authService.signOut();
              if (!context.mounted) {
                return;
              }

              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(
                  builder: (context) => LoginScreen(
                    authService: widget.authService,
                  ),
                ),
                (route) => false,
              );
            },
          ),
        ),
      );
    } catch (error) {
      setState(() {
        _errorMessage = _friendlyError(error);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _sendPasswordReset() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _errorMessage = 'Enter your email address first to reset your password.';
      });
      return;
    }

    setState(() {
      _isPasswordResetting = true;
      _errorMessage = null;
    });

    try {
      await widget.authService.sendPasswordResetEmail(email: email);
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Check your email'),
          content: Text(
            'Password reset email sent. Check your inbox or spam folder for $email.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (error) {
      setState(() {
        _errorMessage = _friendlyAuthError(
          error,
          fallback: 'We could not send a reset email right now.',
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _isPasswordResetting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF5FAFF),
              Color(0xFFEAF4FF),
              Color(0xFFFDFEFF),
            ],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              top: -70,
              left: -30,
              right: -30,
              child: _AuthTopGlow(),
            ),
            const Positioned.fill(child: _AuthBubbleBackground()),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _AuthHeroBrand(),
                          const SizedBox(height: 18),
                          Text(
                            'Welcome Back!',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: _authInputDecoration(
                              labelText: 'user@example.com',
                              icon: Icons.mail_outline_rounded,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Enter your email address.';
                              }
                              if (!value.contains('@')) {
                                return 'Enter a valid email address.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: true,
                            decoration: _authInputDecoration(
                              labelText: 'Password',
                              icon: Icons.lock_outline_rounded,
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Enter your password.';
                              }
                              if (value.length < 6) {
                                return 'Password must be at least 6 characters.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 8),
                          CheckboxListTile(
                            value: _rememberMe,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            activeColor: AppTheme.brandBlue,
                            title: const Text(
                              'Remember me',
                              style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: const Text(
                              'Keep me signed in when I reopen the app.',
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                            onChanged: (_isSubmitting || _isPasswordResetting)
                                ? null
                                : (value) {
                                    setState(() {
                                      _rememberMe = value ?? false;
                                    });
                                  },
                          ),
                          const SizedBox(height: 4),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _isPasswordResetting || _isSubmitting
                                  ? null
                                  : _sendPasswordReset,
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF5D6B86),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                              ),
                              child: Text(
                                _isPasswordResetting
                                    ? 'Sending...'
                                    : 'Forgot Password?',
                              ),
                            ),
                          ),
                          if (_errorMessage != null) ...[
                            Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF1F0),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(color: Color(0xFFB42318)),
                              ),
                            ),
                          ],
                          FilledButton(
                            onPressed: _isSubmitting ? null : _submit,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(58),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                              backgroundColor: AppTheme.brandBlue,
                              foregroundColor: Colors.white,
                              textStyle: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            child: _isSubmitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Login'),
                          ),
                          const SizedBox(height: 18),
                          _SignupPrompt(
                            isSubmitting: _isSubmitting,
                            onSignUp: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (context) => RegisterScreen(
                                    authService: widget.authService,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _authInputDecoration({
    required String labelText,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: labelText,
      hintStyle: const TextStyle(
        color: Color(0xFF8A98AD),
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: Icon(icon, color: const Color(0xFF8A98AD)),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: Color(0xFFDCE7F6)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: AppTheme.brandBlue, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: Color(0xFFB42318), width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: Color(0xFFB42318), width: 1.4),
      ),
    );
  }

  String _friendlyError(Object error) {
    return _friendlyAuthError(
      error,
      fallback: 'Sign in failed. Please try again.',
    );
  }

  String _friendlyAuthError(
    Object error, {
    required String fallback,
  }) {
    if (error is ApiException) {
      return error.detail;
    }

    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-credential':
          return 'Email or password is incorrect.';
        case 'invalid-email':
          return 'That email address does not look valid.';
        case 'user-not-found':
          return 'This account does not exist yet.';
        case 'missing-email':
          return 'Enter your email address first.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a moment and try again.';
        case 'network-request-failed':
          return 'Network error. Check your connection and try again.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'operation-not-allowed':
          return 'Email/password sign-in is not enabled in Firebase yet.';
      }

      if ((error.message ?? '').isNotEmpty) {
        return error.message!;
      }
    }

    final message = error.toString();
    if (message.contains('invalid-credential')) {
      return 'Email or password is incorrect.';
    }
    if (message.contains('network-request-failed')) {
      return 'Network error. Check your connection and try again.';
    }
    if (message.contains('user-not-found')) {
      return 'This account does not exist yet.';
    }
    if (message.contains('too-many-requests')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }

    return fallback;
  }
}

class _AuthTopGlow extends StatelessWidget {
  const _AuthTopGlow();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        height: 220,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.84),
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.elliptical(340, 110),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE3EEFC).withValues(alpha: 0.65),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthBubbleBackground extends StatelessWidget {
  const _AuthBubbleBackground();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: const [
          _Bubble(top: 150, left: 20, size: 14),
          _Bubble(top: 206, left: 42, size: 8),
          _Bubble(top: 250, right: 36, size: 10),
          _Bubble(top: 320, right: 18, size: 16),
          _Bubble(bottom: 220, left: 26, size: 18),
          _Bubble(bottom: 162, left: 54, size: 10),
          _Bubble(bottom: 112, right: 48, size: 12),
          _Bubble(bottom: 36, right: 18, size: 18),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    this.top,
    this.right,
    this.bottom,
    this.left,
    required this.size,
  });

  final double? top;
  final double? right;
  final double? bottom;
  final double? left;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      right: right,
      bottom: bottom,
      left: left,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFFD9EFFF).withValues(alpha: 0.55),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _AuthHeroBrand extends StatelessWidget {
  const _AuthHeroBrand();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _AuthHeroLogo(),
        const SizedBox(height: 16),
        const Text(
          'DUFUTH SmartCare',
          style: TextStyle(
            color: AppTheme.brandBlueDark,
            fontWeight: FontWeight.w900,
            fontSize: 26,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _AuthHeroLogo extends StatelessWidget {
  const _AuthHeroLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 176,
      height: 176,
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: Image.asset(
        BrandMark.logoAssetPath,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => const Icon(
          Icons.local_hospital_rounded,
          color: AppTheme.brandBlueDark,
          size: 42,
        ),
      ),
    );
  }
}

class _DoctorIllustration extends StatelessWidget {
  const _DoctorIllustration();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(44),
        bottomRight: Radius.circular(18),
      ),
      child: Image.asset(
        'assets/auth/doctor_illustration.png',
        height: 154,
        width: 138,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: 138,
            height: 154,
            decoration: const BoxDecoration(
              color: Color(0xFFEAF4FF),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(44),
                bottomRight: Radius.circular(18),
              ),
            ),
            child: const Icon(
              Icons.medical_services_rounded,
              color: AppTheme.brandBlue,
              size: 52,
            ),
          );
        },
      ),
    );
  }
}

class _SignupPrompt extends StatelessWidget {
  const _SignupPrompt({
    required this.isSubmitting,
    required this.onSignUp,
  });

  final bool isSubmitting;
  final VoidCallback onSignUp;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 168,
      child: Stack(
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Don't have an account?",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF4F5F78),
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 2),
                TextButton(
                  onPressed: isSubmitting ? null : onSignUp,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    foregroundColor: AppTheme.brandBlueDark,
                    textStyle: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: const Text('Sign Up'),
                ),
              ],
            ),
          ),
          const Positioned(
            right: 0,
            bottom: 0,
            child: _DoctorIllustration(),
          ),
        ],
      ),
    );
  }
}
