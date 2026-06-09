import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/models/auth_profile.dart';
import '../../../core/models/patient_appointment_summary.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/booking_service.dart';
import '../../../core/services/content_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/brand_mark.dart';
import '../../../shared/widgets/gender_portrait.dart';
import '../../content/presentation/faq_screen.dart';
import '../../content/presentation/hospital_info_screen.dart';
import '../../appointments/presentation/appointments_screen.dart';
import '../../auth/presentation/login_screen.dart';
import '../../booking/presentation/book_appointment_screen.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../reminders/presentation/reminders_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.authService,
    this.initialProfile,
  });

  static const routeName = '/home';

  final AuthService authService;
  final AuthProfile? initialProfile;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  AuthProfile? _profile;
  Object? _profileError;
  bool _isLoadingProfile = true;
  bool _isRefreshingAppointments = false;
  List<PatientAppointmentSummary> _cachedAppointments = const [];
  late Future<List<PatientAppointmentSummary>> _appointmentsFuture;
  late final BookingService _bookingService;
  late final ContentService _contentService;
  int _appointmentsRefreshSeed = 0;
  Timer? _appointmentVisibilityTimer;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
    _isLoadingProfile = widget.initialProfile == null;
    _bookingService = BookingService(authService: widget.authService);
    _contentService = ContentService();
    _appointmentsFuture = _fetchAppointments();
    _appointmentVisibilityTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) {
        if (mounted) {
          setState(() {});
        }
      },
    );
    _loadProfile();
  }

  @override
  void dispose() {
    _appointmentVisibilityTimer?.cancel();
    super.dispose();
  }

  Future<List<PatientAppointmentSummary>> _fetchAppointments() async {
    final appointments = await _bookingService.fetchMyAppointmentSummaries();
    if (mounted) {
      setState(() {
        _cachedAppointments = appointments;
      });
    }
    return appointments;
  }

  Future<void> _loadProfile() async {
    final shouldShowLoader = _profile == null;
    if (shouldShowLoader) {
      setState(() {
        _isLoadingProfile = true;
        _profileError = null;
      });
    }

    try {
      final profile = await widget.authService.fetchCurrentProfile();
      if (!mounted) {
        return;
      }
      setState(() {
        _profile = profile;
        _profileError = null;
        _isLoadingProfile = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        if (shouldShowLoader) {
          _profileError = error;
        }
        _isLoadingProfile = false;
      });
    }
  }

  Future<void> _refreshProfile() async {
    await _loadProfile();
  }

  Future<void> _refreshAppointments() async {
    if (_isRefreshingAppointments) {
      return;
    }

    final nextFuture = _fetchAppointments();
    setState(() {
      _isRefreshingAppointments = true;
      _appointmentsFuture = nextFuture;
      _appointmentsRefreshSeed += 1;
    });
    try {
      await nextFuture;
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshingAppointments = false;
        });
      }
    }
  }

  Future<void> _signOut() async {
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

  Future<void> _openBookingFlow() async {
    final appointment = await Navigator.of(context).push(
      MaterialPageRoute<Object?>(
        builder: (context) => BookAppointmentScreen(
          bookingService: _bookingService,
        ),
      ),
    );

    if (!mounted || appointment == null) {
      return;
    }

    setState(() {
      _appointmentsRefreshSeed += 1;
      _appointmentsFuture = _fetchAppointments();
      _currentIndex = 1;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Appointment booked successfully.')),
    );
  }

  List<Widget> _buildTabs(AuthProfile profile) {
    return [
      _HomeOverview(
        profile: profile,
        appointmentsFuture: _appointmentsFuture,
        cachedAppointments: _cachedAppointments,
        isRefreshingAppointments: _isRefreshingAppointments,
        onBookNow: _openBookingFlow,
        onOpenAppointments: () {
          setState(() {
            _currentIndex = 1;
          });
        },
        onOpenReminders: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => RemindersScreen(
                bookingService: _bookingService,
              ),
            ),
          );
        },
        onOpenMessages: () {
          setState(() {
            _currentIndex = 2;
          });
        },
        onOpenHospitalInfo: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => HospitalInfoScreen(
                contentService: _contentService,
              ),
            ),
          );
        },
        onOpenUpcoming: () {
          setState(() {
            _currentIndex = 1;
          });
        },
      ),
      AppointmentsScreen(
        bookingService: _bookingService,
        onBookNow: _openBookingFlow,
        onAppointmentsChanged: _refreshAppointments,
        refreshSeed: _appointmentsRefreshSeed,
      ),
      FaqScreen(
        contentService: _contentService,
        embedded: true,
      ),
      ProfileScreen(
        authService: widget.authService,
        initialProfile: profile,
        onProfileUpdated: (updatedProfile) {
          setState(() {
            _profile = updatedProfile;
            _profileError = null;
          });
        },
        onSignOut: _signOut,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final profileNavigationIcon = _profile != null
        ? _buildProfileNavigationIcon(_profile!)
        : const Icon(Icons.person_rounded);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FF),
      body: SafeArea(
        child: Builder(
          builder: (context) {
            if (_isLoadingProfile) {
              return const Center(child: CircularProgressIndicator());
            }

            if (_profileError != null) {
              return _ProfileLoadError(
                message: _friendlyProfileError(_profileError),
                onRetry: _refreshProfile,
              );
            }

            final profile = _profile!;
            return IndexedStack(
              index: _currentIndex,
              children: _buildTabs(profile),
            );
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (value) {
          setState(() {
            _currentIndex = value;
          });
          if (value == 0 || value == 1) {
            _refreshAppointments();
          }
        },
        destinations: [
          const NavigationDestination(
            icon: _NavPngIcon(
              assetPath: 'assets/nav/home_tryout.png',
              scale: 1.15,
            ),
            selectedIcon: _NavPngIcon(
              assetPath: 'assets/nav/home_tryout.png',
              scale: 1.15,
            ),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: _NavPngIcon(
              assetPath: 'assets/nav/appointments_tryout.png',
              scale: 1.28,
            ),
            selectedIcon: _NavPngIcon(
              assetPath: 'assets/nav/appointments_tryout.png',
              scale: 1.28,
            ),
            label: 'Appointments',
          ),
          const NavigationDestination(
            icon: _NavPngIcon(
              assetPath: 'assets/nav/faq_tryout.png',
              scale: 1.22,
            ),
            selectedIcon: _NavPngIcon(
              assetPath: 'assets/nav/faq_tryout.png',
              scale: 1.22,
            ),
            label: 'FAQ',
          ),
          NavigationDestination(
            icon: profileNavigationIcon,
            selectedIcon: profileNavigationIcon,
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  String _friendlyProfileError(Object? error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not load your profile right now.';
  }

  Widget _buildProfileNavigationIcon(AuthProfile profile) {
    return GenderPortrait(
      gender: profile.gender,
      maleAssetPath: 'assets/nav/profile_boy_tryout.png',
      femaleAssetPath: 'assets/nav/profile_girl_tryout.png',
      width: 28.8,
      height: 28.8,
      fallbackBackgroundColor: Colors.transparent,
      fallbackIconColor: IconTheme.of(context).color ?? Colors.black54,
      fallbackIconSize: 24,
    );
  }
}

class _HomeOverview extends StatelessWidget {
  const _HomeOverview({
    required this.profile,
    required this.appointmentsFuture,
    required this.cachedAppointments,
    required this.isRefreshingAppointments,
    required this.onBookNow,
    required this.onOpenAppointments,
    required this.onOpenReminders,
    required this.onOpenMessages,
    required this.onOpenHospitalInfo,
    required this.onOpenUpcoming,
  });

  final AuthProfile profile;
  final Future<List<PatientAppointmentSummary>> appointmentsFuture;
  final List<PatientAppointmentSummary> cachedAppointments;
  final bool isRefreshingAppointments;
  final VoidCallback onBookNow;
  final VoidCallback onOpenAppointments;
  final VoidCallback onOpenReminders;
  final VoidCallback onOpenMessages;
  final VoidCallback onOpenHospitalInfo;
  final VoidCallback onOpenUpcoming;

  PatientAppointmentSummary? _findUpcoming(
    List<PatientAppointmentSummary> appointments,
  ) {
    final upcomingAppointments = appointments
        .where(_isVisibleUpcomingAppointment)
        .toList(growable: false)
      ..sort((left, right) {
        final leftDateTime = _appointmentStartDateTime(left) ?? DateTime(2100);
        final rightDateTime = _appointmentStartDateTime(right) ?? DateTime(2100);
        return leftDateTime.compareTo(rightDateTime);
      });

    if (upcomingAppointments.isEmpty) {
      return null;
    }

    return upcomingAppointments.first;
  }

  bool _isVisibleUpcomingAppointment(PatientAppointmentSummary appointment) {
    if (appointment.status.toLowerCase() == 'cancelled') {
      return false;
    }

    final endDateTime = _appointmentEndDateTime(appointment);
    if (endDateTime == null) {
      return true;
    }

    return endDateTime.isAfter(DateTime.now());
  }

  DateTime? _appointmentStartDateTime(
    PatientAppointmentSummary appointment,
  ) {
    final date = appointment.appointmentDate.trim();
    final startTime = appointment.startTime.trim();
    if (date.isEmpty || startTime.isEmpty) {
      return null;
    }

    return DateTime.tryParse('${date}T$startTime');
  }

  DateTime? _appointmentEndDateTime(PatientAppointmentSummary appointment) {
    final date = appointment.appointmentDate.trim();
    final endTime = appointment.endTime.trim();
    if (date.isEmpty || endTime.isEmpty) {
      return null;
    }

    return DateTime.tryParse('${date}T$endTime');
  }

  String _friendlyUpcomingDate(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      return value;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(parsed.year, parsed.month, parsed.day);
    final difference = target.difference(today).inDays;
    final month = _monthName(parsed.month);

    if (difference == 0) {
      return 'Today';
    }
    if (difference == 1) {
      return 'Tomorrow';
    }
    return '$month ${parsed.day}';
  }

  String _monthName(int month) {
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quickActions = [
      _QuickActionCard(
        title: 'Appointments',
        subtitle: 'Book and manage visits',
        iconAssetPath: 'assets/nav/dashboard_calendar.png',
        color: const Color(0xFFEAF2FF),
        onTap: onOpenAppointments,
      ),
      _QuickActionCard(
        title: 'Reminders',
        subtitle: 'Medication and alerts',
        iconAssetPath: 'assets/nav/dashboard_bell.png',
        color: const Color(0xFFEAF9F3),
        onTap: onOpenReminders,
      ),
      _QuickActionCard(
        title: 'FAQ & Help',
        subtitle: 'Common questions and support',
        iconAssetPath: 'assets/nav/faq_tryout.png',
        color: const Color(0xFFFFF4E7),
        onTap: onOpenMessages,
      ),
      _QuickActionCard(
        title: 'Hospital Info',
        subtitle: 'Directions, FAQ, contacts',
        iconAssetPath: 'assets/nav/file_icon.png',
        color: const Color(0xFFF2EEFF),
        onTap: onOpenHospitalInfo,
      ),
    ];

    return ListView(
      key: const ValueKey('home-overview'),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      children: [
        if (isRefreshingAppointments) ...[
          const LinearProgressIndicator(
            minHeight: 3,
            color: AppTheme.brandBlue,
            backgroundColor: Color(0xFFDCE8FF),
          ),
          const SizedBox(height: 14),
        ],
        Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned(
              left: -36,
              right: -36,
              top: -8,
              child: _HomeSwirlBand(),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: BrandMark(compact: true),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5F3FE),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 18,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -22,
                        top: -24,
                        child: Container(
                          width: 132,
                          height: 132,
                          decoration: BoxDecoration(
                            color: const Color(0xFF7FB0FF).withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Positioned(
                        left: -18,
                        bottom: -26,
                        child: Container(
                          width: 116,
                          height: 116,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.10),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Welcome to DUFUTH SmartCare',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: const Color(0xFF4F6D93),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Welcome!\n${profile.displayName}',
                                  style: theme.textTheme.headlineMedium?.copyWith(
                                    color: AppTheme.textPrimary,
                                    fontWeight: FontWeight.w900,
                                    height: 1.02,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                FilledButton(
                                  onPressed: onBookNow,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppTheme.brandBlue,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 22,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  child: const Text('Book Now'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const _HomeDoctorIllustration(),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: quickActions.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 1.25,
          ),
          itemBuilder: (context, index) => quickActions[index],
        ),
        const SizedBox(height: 20),
        Text(
          'Upcoming Appointment',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1B2A46),
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onOpenUpcoming,
          child: Ink(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: FutureBuilder<List<PatientAppointmentSummary>>(
                    future: appointmentsFuture,
                    builder: (context, snapshot) {
                      final appointments =
                          snapshot.data ?? cachedAppointments;
                      final upcoming = _findUpcoming(appointments);

                      if (snapshot.connectionState != ConnectionState.done &&
                          appointments.isEmpty) {
                        return const Row(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: Color(0xFFD7E7FF),
                              child: Icon(Icons.person_rounded, color: AppTheme.brandBlue),
                            ),
                            SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Loading appointment...',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1D2E4A),
                                    ),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    'Checking your next visit',
                                    style: TextStyle(color: Color(0xFF68768D)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }

                      if (upcoming == null) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const CircleAvatar(
                                  radius: 28,
                                  backgroundColor: Color(0xFFD7E7FF),
                                  child: Icon(Icons.person_rounded, color: AppTheme.brandBlue),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'No appointment booked yet',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF1D2E4A),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Tap here to see your appointments list',
                                        style: TextStyle(color: Color(0xFF68768D)),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        profile.profileComplete
                                            ? 'Your next confirmed consultation will show here.'
                                            : 'Complete your profile before booking',
                                        style: const TextStyle(
                                          color: AppTheme.brandBlue,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              GenderPortrait(
                                gender: upcoming.doctorGender,
                                maleAssetPath: 'assets/profile/boy_3d.png',
                                femaleAssetPath: 'assets/profile/girl_3d.png',
                                width: 56,
                                height: 56,
                                fallbackBackgroundColor: const Color(0xFFD7E7FF),
                                fallbackIconColor: AppTheme.brandBlue,
                                fallbackIconSize: 28,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      upcoming.doctorName,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF1D2E4A),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      upcoming.departmentName,
                                      style: const TextStyle(color: Color(0xFF68768D)),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${_friendlyUpcomingDate(upcoming.appointmentDate)} - ${upcoming.startTime}',
                                      style: const TextStyle(
                                        color: AppTheme.brandBlue,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Color(0xFF8B97AA)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.title,
    required this.subtitle,
    required this.color,
    this.icon,
    this.iconAssetPath,
    this.onTap,
  }) : assert(
         icon != null || iconAssetPath != null,
         'Either icon or iconAssetPath must be provided.',
       );

  final String title;
  final String subtitle;
  final IconData? icon;
  final String? iconAssetPath;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: iconAssetPath != null
                    ? _DashboardPngIcon(assetPath: iconAssetPath!)
                    : Icon(icon, color: AppTheme.brandBlue, size: 32),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1D2E4A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF68768D),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeDoctorIllustration extends StatelessWidget {
  const _HomeDoctorIllustration();

  @override
  Widget build(BuildContext context) {
    return const RepaintBoundary(
      child: Image(
        image: AssetImage('assets/home/female_doctor.png'),
        width: 118,
        height: 156,
        fit: BoxFit.contain,
      ),
    );
  }
}

class _HomeSwirlBand extends StatelessWidget {
  const _HomeSwirlBand();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        height: 244,
        decoration: BoxDecoration(
          color: const Color(0xFF5E9DFF),
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.elliptical(360, 118),
          ),
        ),
      ),
    );
  }
}

class _DashboardPngIcon extends StatelessWidget {
  const _DashboardPngIcon({required this.assetPath});

  final String assetPath;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Image(
        image: AssetImage(assetPath),
        width: 36,
        height: 36,
        fit: BoxFit.contain,
      ),
    );
  }
}

class _ProfileLoadError extends StatelessWidget {
  const _ProfileLoadError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFB42318),
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => onRetry(),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavPngIcon extends StatelessWidget {
  const _NavPngIcon({
    required this.assetPath,
    this.scale = 1,
  });

  final String assetPath;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 32,
      child: Center(
        child: RepaintBoundary(
          child: Transform.scale(
            scale: scale,
            child: Image(
              image: AssetImage(assetPath),
              width: 26,
              height: 26,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}
