import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/navigation/post_auth_destination.dart';
import 'core/models/auth_profile.dart';
import 'core/services/auth_service.dart';
import 'core/theme/app_theme.dart';
import 'shared/widgets/app_feedback.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/doctor/presentation/doctor_home_screen.dart';
import 'features/auth/presentation/register_screen.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static final AuthService _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DUFUTH SmartCare',
      theme: AppTheme.build(),
      debugShowCheckedModeBanner: false,
      home: AppEntryScreen(authService: _authService),
      routes: {
        LoginScreen.routeName: (context) => LoginScreen(authService: _authService),
        RegisterScreen.routeName: (context) =>
            RegisterScreen(authService: _authService),
        HomeScreen.routeName: (context) => HomeScreen(authService: _authService),
        DoctorHomeScreen.routeName: (context) =>
            DoctorHomeScreen(authService: _authService),
      },
    );
  }
}

class AppEntryScreen extends StatefulWidget {
  const AppEntryScreen({
    super.key,
    required this.authService,
  });

  final AuthService authService;

  @override
  State<AppEntryScreen> createState() => _AppEntryScreenState();
}

class _AppEntryScreenState extends State<AppEntryScreen> {
  static const _seenOnboardingKey = 'seen_onboarding';
  bool? _showOnboarding;
  bool _startupAssetsQueued = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _precacheStartupAssets();
    });
    _loadOnboardingPreference();
  }

  Future<void> _precacheStartupAssets() async {
    if (!mounted || _startupAssetsQueued) {
      return;
    }
    _startupAssetsQueued = true;

    final assets = <AssetImage>[
      const AssetImage('assets/branding/dufuth_logo.png'),
      const AssetImage('assets/home/female_doctor.png'),
      const AssetImage('assets/auth/doctor_illustration.png'),
      const AssetImage('assets/onboarding/slide_1.png'),
      const AssetImage('assets/onboarding/slide_2.png'),
      const AssetImage('assets/onboarding/slide_3.png'),
    ];

    for (final asset in assets) {
      await precacheImage(asset, context);
    }
  }

  Future<void> _loadOnboardingPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final seenOnboarding = prefs.getBool(_seenOnboardingKey) ?? false;
    if (!mounted) {
      return;
    }
    setState(() {
      _showOnboarding = !seenOnboarding;
    });
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_seenOnboardingKey, true);
    if (!mounted) {
      return;
    }
    setState(() {
      _showOnboarding = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_showOnboarding == null) {
      return const Scaffold(
        body: AppLoadingView(label: 'Preparing app'),
      );
    }

    if (_showOnboarding!) {
      return OnboardingScreen(
        onDone: _completeOnboarding,
      );
    }

    return AppBootstrapScreen(authService: widget.authService);
  }
}

class AppBootstrapScreen extends StatefulWidget {
  const AppBootstrapScreen({
    super.key,
    required this.authService,
  });

  final AuthService authService;

  @override
  State<AppBootstrapScreen> createState() => _AppBootstrapScreenState();
}

class _AppBootstrapScreenState extends State<AppBootstrapScreen> {
  late Future<_BootstrapResult> _bootstrapFuture;

  @override
  void initState() {
    super.initState();
    _bootstrapFuture = _resolveDestination();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.authService.initializePushNotifications();
    });
  }

  Future<_BootstrapResult> _resolveDestination() async {
    final shouldRememberSession = await widget.authService.shouldRememberSession();
    if (!shouldRememberSession) {
      if (widget.authService.currentUser != null) {
        await widget.authService.signOut();
      }
      return const _BootstrapResult(destination: _BootstrapDestination.login);
    }

    final restoredUser = await widget.authService.waitForRestoredUser();
    if (restoredUser == null) {
      final cachedProfile = await widget.authService.getCachedProfile();
      if (cachedProfile != null) {
        return _destinationForProfile(cachedProfile);
      }
      return const _BootstrapResult(destination: _BootstrapDestination.login);
    }

    try {
      final profile = await widget.authService.verifyToken();
      return _destinationForProfile(profile);
    } catch (_) {
      final cachedProfile = await widget.authService.getCachedProfile();
      if (cachedProfile != null) {
        return _destinationForProfile(cachedProfile);
      }
      return const _BootstrapResult(destination: _BootstrapDestination.login);
    }
  }

  _BootstrapResult _destinationForProfile(AuthProfile profile) {
    if (profile.role == 'admin' || profile.role == 'doctor') {
      return _BootstrapResult(
        destination: _BootstrapDestination.home,
        profile: profile,
      );
    }
    return _BootstrapResult(
      destination: profile.profileComplete
          ? _BootstrapDestination.home
          : _BootstrapDestination.register,
      profile: profile,
    );
  }

  Future<void> _signOutToLogin() async {
    await widget.authService.signOut();
    if (!mounted) {
      return;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (context) => LoginScreen(authService: widget.authService),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_BootstrapResult>(
      future: _bootstrapFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Scaffold(
            body: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFE8F3FF), Color(0xFFF8FBFF)],
                ),
              ),
              child: const AppLoadingView(label: 'Checking your account', showCard: true),
            ),
          );
        }

        final bootstrap = snapshot.data!;
        switch (bootstrap.destination) {
          case _BootstrapDestination.login:
            return LoginScreen(authService: widget.authService);
          case _BootstrapDestination.register:
            return RegisterScreen(authService: widget.authService);
          case _BootstrapDestination.home:
            return buildPostAuthDestination(
              authService: widget.authService,
              profile: bootstrap.profile!,
              onSignOut: _signOutToLogin,
            );
        }
      },
    );
  }
}

enum _BootstrapDestination {
  login,
  register,
  home,
}

class _BootstrapResult {
  const _BootstrapResult({
    required this.destination,
    this.profile,
  });

  final _BootstrapDestination destination;
  final AuthProfile? profile;
}
