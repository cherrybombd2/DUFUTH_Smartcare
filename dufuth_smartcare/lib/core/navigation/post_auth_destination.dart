import 'package:flutter/material.dart';

import '../../features/admin/presentation/admin_workspace_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/doctor/presentation/doctor_home_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../models/auth_profile.dart';
import '../services/auth_service.dart';

Widget buildPostAuthDestination({
  required AuthService authService,
  required AuthProfile profile,
  required Future<void> Function() onSignOut,
}) {
  if (profile.role == 'doctor') {
    return DoctorHomeScreen(authService: authService);
  }
  if (profile.role == 'admin') {
    return AdminWorkspaceScreen(
      authService: authService,
      profile: profile,
      onSignOut: onSignOut,
    );
  }
  return profile.profileComplete
      ? HomeScreen(
          authService: authService,
          initialProfile: profile,
        )
      : RegisterScreen(authService: authService);
}
