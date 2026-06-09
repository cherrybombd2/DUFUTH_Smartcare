import 'package:flutter/material.dart';

import '../../../core/models/doctor_appointment_summary.dart';
import '../../../core/models/doctor_portal_profile.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/doctor_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/brand_mark.dart';
import '../../../shared/widgets/gender_portrait.dart';
import '../../auth/presentation/login_screen.dart';
import 'doctor_alerts_screen.dart';
import 'doctor_schedule_screen.dart';

class DoctorHomeScreen extends StatefulWidget {
  const DoctorHomeScreen({
    super.key,
    required this.authService,
  });

  static const routeName = '/doctor-home';

  final AuthService authService;

  @override
  State<DoctorHomeScreen> createState() => _DoctorHomeScreenState();
}

class _DoctorHomeScreenState extends State<DoctorHomeScreen> {
  int _currentIndex = 0;
  late final DoctorService _doctorService;
  DoctorPortalProfile? _profile;
  Object? _profileError;
  bool _isLoadingProfile = true;
  bool _isRefreshingDashboard = false;
  List<DoctorAppointmentSummary> _cachedAppointments = const [];
  int _scheduleRefreshSeed = 0;
  int _alertsRefreshSeed = 0;
  late Future<List<DoctorAppointmentSummary>> _appointmentsFuture;

  @override
  void initState() {
    super.initState();
    _doctorService = DoctorService(authService: widget.authService);
    _appointmentsFuture = _fetchAppointmentSummaries();
    _loadProfile();
  }

  Future<void> _loadProfile({bool showLoader = true}) async {
    if (showLoader) {
      setState(() {
        _isLoadingProfile = true;
        _profileError = null;
      });
    }

    try {
      final profile = await _doctorService.fetchProfile();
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
        if (showLoader || _profile == null) {
          _profileError = error;
        }
        _isLoadingProfile = false;
      });
    }
  }

  Future<List<DoctorAppointmentSummary>> _fetchAppointmentSummaries() async {
    final appointments = await _doctorService.fetchAppointmentSummaries();
    if (mounted) {
      setState(() {
        _cachedAppointments = appointments;
      });
    }
    return appointments;
  }

  Future<void> _refreshProfile() async {
    await _loadProfile();
  }

  Future<void> _refreshDashboard() async {
    if (_isRefreshingDashboard) {
      return;
    }

    final nextAppointmentsFuture = _fetchAppointmentSummaries();
    setState(() {
      _isRefreshingDashboard = true;
      _appointmentsFuture = nextAppointmentsFuture;
    });
    try {
      await Future.wait([
        _loadProfile(showLoader: false),
        nextAppointmentsFuture,
      ]);
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshingDashboard = false;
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

  List<Widget> _buildTabs(DoctorPortalProfile profile) {
    return [
      _DoctorDashboardTab(
        profile: profile,
        appointmentsFuture: _appointmentsFuture,
        cachedAppointments: _cachedAppointments,
        isRefreshing: _isRefreshingDashboard,
        onRefresh: _refreshDashboard,
        onOpenSchedule: () {
          setState(() {
            _currentIndex = 1;
          });
        },
      ),
      DoctorScheduleScreen(
        doctorService: _doctorService,
        refreshSeed: _scheduleRefreshSeed,
      ),
      DoctorAlertsScreen(
        doctorService: _doctorService,
        refreshSeed: _alertsRefreshSeed,
      ),
      _DoctorProfileTab(
        profile: profile,
        onSignOut: _signOut,
      ),
    ];
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not load the doctor workspace right now.';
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
              return _DoctorLoadError(
                message: _friendlyError(_profileError!),
                onRetry: _refreshProfile,
                onSignOut: _signOut,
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
            if (value == 1) {
              _scheduleRefreshSeed += 1;
            }
            if (value == 2) {
              _alertsRefreshSeed += 1;
            }
          });
          if (value == 0) {
            _refreshDashboard();
          }
        },
        destinations: [
          const NavigationDestination(
            icon: _DoctorNavPngIcon(
              assetPath: 'assets/doctor_nav/dashboard.png',
              scale: 1.18,
            ),
            selectedIcon: _DoctorNavPngIcon(
              assetPath: 'assets/doctor_nav/dashboard.png',
              scale: 1.18,
            ),
            label: 'Dashboard',
          ),
          const NavigationDestination(
            icon: _DoctorNavPngIcon(
              assetPath: 'assets/doctor_nav/schedule.png',
              scale: 1.18,
            ),
            selectedIcon: _DoctorNavPngIcon(
              assetPath: 'assets/doctor_nav/schedule.png',
              scale: 1.18,
            ),
            label: 'Schedule',
          ),
          const NavigationDestination(
            icon: _DoctorNavPngIcon(
              assetPath: 'assets/doctor_nav/alerts.png',
              scale: 1.18,
            ),
            selectedIcon: _DoctorNavPngIcon(
              assetPath: 'assets/doctor_nav/alerts.png',
              scale: 1.18,
            ),
            label: 'Alerts',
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

  Widget _buildProfileNavigationIcon(DoctorPortalProfile profile) {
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

class _DoctorDashboardTab extends StatelessWidget {
  const _DoctorDashboardTab({
    required this.profile,
    required this.appointmentsFuture,
    required this.cachedAppointments,
    required this.isRefreshing,
    required this.onRefresh,
    required this.onOpenSchedule,
  });

  final DoctorPortalProfile profile;
  final Future<List<DoctorAppointmentSummary>> appointmentsFuture;
  final List<DoctorAppointmentSummary> cachedAppointments;
  final bool isRefreshing;
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenSchedule;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        key: const ValueKey('doctor-dashboard'),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
        if (isRefreshing) ...[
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
              child: _DoctorDashboardSwirlBand(),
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
                                  'Doctor Workspace',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: const Color(0xFF4F6D93),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Welcome!\n${profile.fullName}',
                                  style: theme.textTheme.headlineMedium?.copyWith(
                                    color: AppTheme.textPrimary,
                                    fontWeight: FontWeight.w900,
                                    height: 1.02,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  '${profile.specialty ?? 'Doctor'} | ${profile.departmentName}',
                                  style: const TextStyle(
                                    color: AppTheme.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                FilledButton(
                                  onPressed: onOpenSchedule,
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
                                  child: const Text('Open My Schedule'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const _DoctorDashboardIllustration(),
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
        FutureBuilder<List<DoctorAppointmentSummary>>(
          future: appointmentsFuture,
          builder: (context, snapshot) {
            final appointments =
                snapshot.data ?? cachedAppointments;
            final todayBookedCount = _countTodayBooked(appointments);
            final todayCancelledCount = _countTodayCancelled(appointments);
            final nextAppointment = _nextAppointment(appointments);

            return Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _DoctorDashboardMetricCard(
                        label: 'Booked Today',
                        value: '$todayBookedCount',
                        iconAssetPath: 'assets/nav/dashboard_calendar.png',
                        color: const Color(0xFFEAF2FF),
                        accent: AppTheme.brandBlue,
                        iconScale: 1.0,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _DoctorDashboardMetricCard(
                        label: 'Cancelled',
                        value: '$todayCancelledCount',
                        iconAssetPath: 'assets/doctor_nav/cancelled_calendar.png',
                        color: const Color(0xFFFFF4E7),
                        accent: const Color(0xFFB54708),
                        iconScale: 1.18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Next Appointment',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1B2A46),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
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
                  child: nextAppointment == null
                      ? const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'No active upcoming appointments yet.',
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            GenderPortrait(
                              gender: nextAppointment.patientGender,
                              maleAssetPath: 'assets/nav/profile_boy_tryout.png',
                              femaleAssetPath: 'assets/nav/profile_girl_tryout.png',
                              width: 56,
                              height: 56,
                              useRepaintBoundary: true,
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
                                    nextAppointment.patientName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 20,
                                      color: AppTheme.brandBlueDark,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    nextAppointment.departmentName,
                                    style: const TextStyle(
                                      color: AppTheme.textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${_friendlyDoctorDate(nextAppointment.appointmentDate)} | ${nextAppointment.startTime}',
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            );
          },
        ),
        ],
      ),
    );
  }

  int _countTodayBooked(List<DoctorAppointmentSummary> appointments) {
    final today = DateTime.now();
    final todayIso =
        '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    return appointments
        .where(
          (item) =>
              item.appointmentDate == todayIso &&
              item.status.toLowerCase() == 'booked',
        )
        .length;
  }

  int _countTodayCancelled(List<DoctorAppointmentSummary> appointments) {
    final today = DateTime.now();
    final todayIso =
        '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    return appointments
        .where(
          (item) =>
              item.appointmentDate == todayIso &&
              item.status.toLowerCase() == 'cancelled',
        )
        .length;
  }

  DoctorAppointmentSummary? _nextAppointment(
    List<DoctorAppointmentSummary> appointments,
  ) {
    final sorted = appointments
        .where((item) => _isUpcomingAppointment(item))
        .toList(growable: false)
      ..sort((left, right) {
        final leftDateTime =
            _appointmentStartDateTime(left) ?? DateTime(2100);
        final rightDateTime =
            _appointmentStartDateTime(right) ?? DateTime(2100);
        return leftDateTime.compareTo(rightDateTime);
      });
    return sorted.isEmpty ? null : sorted.first;
  }

  bool _isUpcomingAppointment(DoctorAppointmentSummary appointment) {
    if (appointment.status.toLowerCase() == 'cancelled') {
      return false;
    }

    final endDateTime = _appointmentEndDateTime(appointment);
    if (endDateTime == null) {
      final startDateTime = _appointmentStartDateTime(appointment);
      if (startDateTime == null) {
        return false;
      }
      return startDateTime.isAfter(DateTime.now());
    }

    return endDateTime.isAfter(DateTime.now());
  }

  DateTime? _appointmentStartDateTime(
    DoctorAppointmentSummary appointment,
  ) {
    final date = appointment.appointmentDate.trim();
    final startTime = appointment.startTime.trim();
    if (date.isEmpty || startTime.isEmpty) {
      return null;
    }

    return DateTime.tryParse('${date}T$startTime');
  }

  DateTime? _appointmentEndDateTime(DoctorAppointmentSummary appointment) {
    final date = appointment.appointmentDate.trim();
    final endTime = appointment.endTime.trim();
    if (date.isEmpty || endTime.isEmpty) {
      return null;
    }

    return DateTime.tryParse('${date}T$endTime');
  }

  String _friendlyDoctorDate(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      return value;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(parsed.year, parsed.month, parsed.day);
    final difference = target.difference(today).inDays;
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
    if (difference == 0) {
      return 'Today';
    }
    if (difference == 1) {
      return 'Tomorrow';
    }
    return '${months[parsed.month]} ${parsed.day}';
  }
}

class _DoctorDashboardMetricCard extends StatelessWidget {
  const _DoctorDashboardMetricCard({
    required this.label,
    required this.value,
    required this.iconAssetPath,
    required this.color,
    required this.accent,
    this.iconScale = 1,
  });

  final String label;
  final String value;
  final String iconAssetPath;
  final Color color;
  final Color accent;
  final double iconScale;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: Transform.scale(
                scale: iconScale,
                child: Image.asset(
                  iconAssetPath,
                  width: 34,
                  height: 34,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }
}

class _DoctorDashboardIllustration extends StatelessWidget {
  const _DoctorDashboardIllustration();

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

class _DoctorDashboardSwirlBand extends StatelessWidget {
  const _DoctorDashboardSwirlBand();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        height: 244,
        decoration: const BoxDecoration(
          color: Color(0xFF5E9DFF),
          borderRadius: BorderRadius.vertical(
            bottom: Radius.elliptical(360, 118),
          ),
        ),
      ),
    );
  }
}

class _DoctorProfileTab extends StatelessWidget {
  const _DoctorProfileTab({
    required this.profile,
    required this.onSignOut,
  });

  final DoctorPortalProfile profile;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const ValueKey('doctor-profile'),
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12000000),
                blurRadius: 24,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.center,
                child: _DoctorProfileHeaderAvatar(gender: profile.gender),
              ),
              const SizedBox(height: 16),
              Text(
                profile.fullName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.brandBlueDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                profile.specialty ?? 'Doctor',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textMuted),
              ),
              const SizedBox(height: 24),
              _ProfileLine(label: 'Department', value: profile.departmentName),
              _ProfileLine(label: 'Email', value: profile.email ?? 'Not provided'),
              _ProfileLine(label: 'Phone', value: profile.phone ?? 'Not provided'),
              _ProfileLine(
                label: 'Consultation Mode',
                value: profile.consultationMode ?? 'Not set',
              ),
              _ProfileLine(
                label: 'Experience',
                value: profile.yearsOfExperience == null
                    ? 'Not set'
                    : '${profile.yearsOfExperience} years',
              ),
              if (profile.bio?.trim().isNotEmpty == true)
                _ProfileLine(label: 'Bio', value: profile.bio!),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => onSignOut(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.brandBlueDark,
                  side: const BorderSide(color: Color(0xFFD6E0EE)),
                  backgroundColor: Colors.white,
                  minimumSize: const Size(0, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sign Out'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DoctorProfileHeaderAvatar extends StatelessWidget {
  const _DoctorProfileHeaderAvatar({required this.gender});

  final String? gender;

  @override
  Widget build(BuildContext context) {
    return GenderPortrait(
      gender: gender,
      maleAssetPath: 'assets/profile/boy_3d.png',
      femaleAssetPath: 'assets/profile/girl_3d.png',
      width: 90,
      height: 90,
      useRepaintBoundary: true,
      fallbackBackgroundColor: Colors.transparent,
      fallbackIconColor: AppTheme.brandBlue,
      fallbackIconSize: 56,
    );
  }
}

class _ProfileLine extends StatelessWidget {
  const _ProfileLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DoctorLoadError extends StatelessWidget {
  const _DoctorLoadError({
    required this.message,
    required this.onRetry,
    required this.onSignOut,
  });

  final String message;
  final Future<void> Function() onRetry;
  final Future<void> Function() onSignOut;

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
              size: 42,
              color: Color(0xFFB42318),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onSignOut,
              child: const Text('Sign Out'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DoctorNavPngIcon extends StatelessWidget {
  const _DoctorNavPngIcon({
    required this.assetPath,
    this.scale = 1,
  });

  final String assetPath;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 40,
      child: Center(
        child: RepaintBoundary(
          child: Transform.scale(
            scale: scale,
            child: Image(
              image: AssetImage(assetPath),
              width: 34,
              height: 34,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}
