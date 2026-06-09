import 'package:flutter/material.dart';

import '../../../core/models/auth_profile.dart';
import '../../../core/services/admin_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/brand_mark.dart';
import 'admin_appointments_screen.dart';
import 'admin_departments_screen.dart';
import 'admin_doctors_screen.dart';
import 'admin_faq_screen.dart';
import 'admin_hospital_info_screen.dart';
import 'admin_slots_screen.dart';
import 'admin_users_screen.dart';

class AdminWorkspaceScreen extends StatefulWidget {
  const AdminWorkspaceScreen({
    super.key,
    required this.authService,
    required this.profile,
    required this.onSignOut,
  });

  final AuthService authService;
  final AuthProfile profile;
  final Future<void> Function() onSignOut;

  @override
  State<AdminWorkspaceScreen> createState() => _AdminWorkspaceScreenState();
}

class _AdminWorkspaceScreenState extends State<AdminWorkspaceScreen> {
  late final AdminService _adminService;

  @override
  void initState() {
    super.initState();
    _adminService = AdminService(authService: widget.authService);
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final workspaceCards = [
      _AdminWorkspaceCard(
        title: 'Departments',
        description: 'Create and update care units',
        backgroundColor: const Color(0xFFEAF2FF),
        icon: Icons.apartment_rounded,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => AdminDepartmentsScreen(
              adminService: _adminService,
            ),
          ),
        ),
      ),
      _AdminWorkspaceCard(
        title: 'Doctors',
        description: 'Manage doctors and linked accounts',
        backgroundColor: const Color(0xFFFFF3E7),
        assetPath: 'assets/admin/doctor_icon.png',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => AdminDoctorsScreen(
              adminService: _adminService,
            ),
          ),
        ),
      ),
      _AdminWorkspaceCard(
        title: 'Users',
        description: 'Review and manage app accounts',
        backgroundColor: const Color(0xFFEAF4FF),
        assetPath: 'assets/admin/manage_users_icon.png',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => AdminUsersScreen(
              adminService: _adminService,
              currentAdminUid: widget.profile.uid,
            ),
          ),
        ),
      ),
      _AdminWorkspaceCard(
        title: 'Availability',
        description: 'Create and update doctor slots',
        backgroundColor: const Color(0xFFE9F9F1),
        assetPath: 'assets/admin/availability_icon.png',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => AdminSlotsScreen(
              adminService: _adminService,
            ),
          ),
        ),
      ),
      _AdminWorkspaceCard(
        title: 'Appointments',
        description: 'Monitor bookings and schedules',
        backgroundColor: const Color(0xFFF1EDFF),
        assetPath: 'assets/nav/dashboard_calendar.png',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => AdminAppointmentsScreen(
              adminService: _adminService,
            ),
          ),
        ),
      ),
      _AdminWorkspaceCard(
        title: 'Hospital Info',
        description: 'Update contacts, directions, and details',
        backgroundColor: const Color(0xFFEAF4FF),
        assetPath: 'assets/nav/file_icon.png',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => AdminHospitalInfoScreen(
              adminService: _adminService,
            ),
          ),
        ),
      ),
      _AdminWorkspaceCard(
        title: 'FAQ',
        description: 'Manage common patient questions',
        backgroundColor: const Color(0xFFFFF7EA),
        assetPath: 'assets/nav/faq_tryout.png',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => AdminFaqScreen(
              adminService: _adminService,
            ),
          ),
        ),
      ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FF),
      body: SafeArea(
        child: MediaQuery(
          data: mediaQuery.copyWith(textScaler: const TextScaler.linear(1)),
          child: ListView(
            key: const ValueKey('admin-workspace-screen'),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  const Positioned(
                    left: -36,
                    right: -36,
                    top: -14,
                    child: _AdminWorkspaceSwirlBand(),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: BrandMark(compact: true),
                      ),
                      const SizedBox(height: 18),
                      _AdminWorkspaceHeroCard(profile: widget.profile),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'Core Operations',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.brandBlueDark,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose the area you want to manage.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final useSingleColumn = constraints.maxWidth < 360;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: workspaceCards.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: useSingleColumn ? 1 : 2,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      childAspectRatio: useSingleColumn ? 2.15 : 1.02,
                    ),
                    itemBuilder: (context, index) => workspaceCards[index],
                  );
                },
              ),
              const SizedBox(height: 22),
              _AdminAccountCard(
                email: widget.profile.email,
                onSignOut: widget.onSignOut,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminWorkspaceHeroCard extends StatelessWidget {
  const _AdminWorkspaceHeroCard({required this.profile});

  final AuthProfile profile;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final useStackedLayout = constraints.maxWidth < 360 || textScale > 1.15;
        final headingSize = useStackedLayout ? 24.0 : 30.0;

        return Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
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
          child: useStackedLayout
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _AdminWorkspaceHeroText(
                      profile: profile,
                      headingSize: headingSize,
                    ),
                    const SizedBox(height: 14),
                    const Align(
                      alignment: Alignment.centerRight,
                      child: _AdminWorkspaceIllustration(),
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: _AdminWorkspaceHeroText(
                        profile: profile,
                        headingSize: headingSize,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const _AdminWorkspaceIllustration(),
                  ],
                ),
        );
      },
    );
  }
}

class _AdminAccountCard extends StatelessWidget {
  const _AdminAccountCard({
    required this.email,
    required this.onSignOut,
  });

  final String? email;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 340;
          final info = Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FF),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.admin_panel_settings_rounded,
                  color: AppTheme.brandBlue,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Account',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.brandBlueDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      email ?? 'Admin account',
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        height: 1.35,
                      ),
                      maxLines: stacked ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          );

          final signOutButton = FilledButton.icon(
            onPressed: onSignOut,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 50),
              backgroundColor: const Color(0xFFE8EEF8),
              foregroundColor: AppTheme.brandBlueDark,
              elevation: 0,
            ),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sign Out'),
          );

          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                info,
                const SizedBox(height: 16),
                signOutButton,
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: info),
              const SizedBox(width: 14),
              signOutButton,
            ],
          );
        },
      ),
    );
  }
}

class _AdminWorkspaceHeroText extends StatelessWidget {
  const _AdminWorkspaceHeroText({
    required this.profile,
    required this.headingSize,
  });

  final AuthProfile profile;
  final double headingSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Admin Workspace',
          style: TextStyle(
            fontSize: headingSize,
            height: 1.05,
            fontWeight: FontWeight.w800,
            color: AppTheme.brandBlueDark,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Manage hospital operations, staff, schedules, appointments, and patient-facing content.',
          style: TextStyle(
            color: AppTheme.textMuted,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            'Signed in as ${profile.fullName ?? profile.email ?? 'Admin'}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppTheme.brandBlueDark,
            ),
          ),
        ),
      ],
    );
  }
}

class _AdminWorkspaceCard extends StatelessWidget {
  const _AdminWorkspaceCard({
    required this.title,
    required this.description,
    required this.backgroundColor,
    required this.onTap,
    this.icon,
    this.assetPath,
  });

  final String title;
  final String description;
  final Color backgroundColor;
  final IconData? icon;
  final String? assetPath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: assetPath != null
                      ? Image.asset(
                          assetPath!,
                          width: 36,
                          height: 36,
                          fit: BoxFit.contain,
                        )
                      : Icon(
                          icon,
                          color: AppTheme.brandBlue,
                          size: 32,
                        ),
                ),
              ),
              const Spacer(),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.brandBlueDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                description,
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminWorkspaceSwirlBand extends StatelessWidget {
  const _AdminWorkspaceSwirlBand();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 250,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFF5E95F5),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.elliptical(240, 70),
                ),
              ),
            ),
          ),
          Positioned(
            left: -34,
            right: -34,
            bottom: 26,
            child: Container(
              height: 104,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.elliptical(260, 74),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminWorkspaceIllustration extends StatelessWidget {
  const _AdminWorkspaceIllustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 106,
      height: 130,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.32),
        borderRadius: BorderRadius.circular(24),
      ),
      padding: const EdgeInsets.all(8),
      child: Image.asset(
        'assets/home/female_doctor.png',
        fit: BoxFit.contain,
      ),
    );
  }
}
