import 'package:flutter/material.dart';

import '../../../core/models/auth_profile.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/gender_portrait.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.authService,
    required this.initialProfile,
    required this.onProfileUpdated,
    required this.onSignOut,
  });

  final AuthService authService;
  final AuthProfile initialProfile;
  final ValueChanged<AuthProfile> onProfileUpdated;
  final Future<void> Function() onSignOut;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _dateOfBirthController;

  late AuthProfile _currentProfile;
  bool _isEditing = false;
  bool _isSaving = false;
  String? _message;
  bool _messageIsError = false;

  @override
  void initState() {
    super.initState();
    _currentProfile = widget.initialProfile;
    _fullNameController =
        TextEditingController(text: widget.initialProfile.fullName ?? '');
    _emailController = TextEditingController(text: widget.initialProfile.email ?? '');
    _phoneController = TextEditingController(text: widget.initialProfile.phone ?? '');
    _dateOfBirthController =
        TextEditingController(text: widget.initialProfile.dateOfBirth ?? '');
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _dateOfBirthController.dispose();
    super.dispose();
  }

  void _setControllersFromProfile(AuthProfile profile) {
    _fullNameController.text = profile.fullName ?? '';
    _emailController.text = profile.email ?? '';
    _phoneController.text = profile.phone ?? '';
    _dateOfBirthController.text = profile.dateOfBirth ?? '';
  }

  void _toggleEditing() {
    setState(() {
      _message = null;
      _messageIsError = false;
      _isEditing = !_isEditing;
      if (!_isEditing) {
        _setControllersFromProfile(_currentProfile);
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
      _message = null;
    });

    try {
      final updatedProfile = await widget.authService.updateProfile(
        fullName: _fullNameController.text.trim(),
        phone: _nullableText(_phoneController),
      );

      widget.onProfileUpdated(updatedProfile);
      setState(() {
        _currentProfile = updatedProfile;
        _message = 'Profile updated successfully.';
        _messageIsError = false;
        _isEditing = false;
      });
    } catch (error) {
      setState(() {
        _message = _friendlyError(error);
        _messageIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    final profileTheme = baseTheme.copyWith(
      inputDecorationTheme: AppTheme.buildFormDecorationTheme(fillColor: Colors.white),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          backgroundColor: AppTheme.brandBlue,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          foregroundColor: AppTheme.brandBlueDark,
          side: const BorderSide(color: Color(0xFFD6E0EE)),
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
    );

    return ListView(
      key: const ValueKey('profile-screen'),
      padding: AppTheme.pagePadding,
      children: [
        AppSurfaceCard(
          padding: const EdgeInsets.all(24),
          child: Theme(
            data: profileTheme,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                    _ProfileHeaderAvatar(
                      gender: _currentProfile.gender ?? '',
                    ),
                      const Spacer(),
                      IconButton.filledTonal(
                        onPressed: _isSaving ? null : _toggleEditing,
                        icon: Icon(_isEditing ? Icons.close_rounded : Icons.edit_rounded),
                        tooltip: _isEditing ? 'Cancel editing' : 'Edit profile',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Patient Profile',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _emailController.text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isEditing ? 'Editing enabled' : 'View only',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _isEditing ? AppTheme.brandBlue : AppTheme.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _ProfileSectionCard(
                    title: 'Personal Information',
                    description: 'Basic identity and contact details for your profile.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _fullNameController,
                          enabled: _isEditing,
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Enter your full name.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _emailController,
                          enabled: false,
                          decoration: const InputDecoration(
                            labelText: 'Email Address',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _phoneController,
                          enabled: _isEditing,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Phone Number',
                            prefixIcon: Icon(Icons.call_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _dateOfBirthController,
                          enabled: false,
                          decoration: const InputDecoration(
                            labelText: 'Date of Birth (YYYY-MM-DD)',
                            prefixIcon: Icon(Icons.cake_outlined),
                            helperText: 'Date of birth can only be set during signup.',
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 16),
                    AppStatusBanner(
                      message: _message!,
                      isError: _messageIsError,
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (_isEditing) ...[
                    FilledButton(
                      onPressed: _isSaving ? null : _save,
                      child: _isSaving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save Profile'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton.icon(
                    onPressed: () => widget.onSignOut(),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Sign Out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not update your profile right now.';
  }

  String? _nullableText(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }
}

class _ProfileHeaderAvatar extends StatelessWidget {
  const _ProfileHeaderAvatar({required this.gender});

  final String gender;

  @override
  Widget build(BuildContext context) {
    return GenderPortrait(
      gender: gender,
      maleAssetPath: 'assets/profile/boy_3d.png',
      femaleAssetPath: 'assets/profile/girl_3d.png',
      width: 90,
      height: 90,
      fallbackBackgroundColor: Colors.transparent,
      fallbackIconColor: AppTheme.brandBlue,
      fallbackIconSize: 56,
    );
  }
}

class _ProfileSectionCard extends StatelessWidget {
  const _ProfileSectionCard({
    required this.title,
    required this.child,
    this.description,
  });

  final String title;
  final String? description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppSectionCard(
      title: title,
      description: description,
      child: child,
    );
  }
}
