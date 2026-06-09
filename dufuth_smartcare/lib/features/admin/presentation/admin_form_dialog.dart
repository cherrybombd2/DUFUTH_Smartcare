import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_surface.dart';

class AdminFormDialog extends StatelessWidget {
  const AdminFormDialog({
    super.key,
    required this.title,
    required this.child,
    required this.actions,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    final dialogTheme = baseTheme.copyWith(
      inputDecorationTheme: AppTheme.buildFormDecorationTheme(fillColor: Colors.white),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppTheme.brandBlue,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          foregroundColor: AppTheme.brandBlueDark,
          side: const BorderSide(color: Color(0xFFD6E0EE)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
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
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : Colors.white,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppTheme.brandBlue
              : const Color(0xFFD6E0EE),
        ),
      ),
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: const Color(0xFFF8FCFF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(30),
      ),
      child: Theme(
        data: dialogTheme,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: AppTheme.dialogPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppTheme.brandBlueDark,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      height: 1.45,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Flexible(
                  child: SingleChildScrollView(
                    child: child,
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 10,
                  children: actions,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AdminFormSection extends StatelessWidget {
  const AdminFormSection({
    super.key,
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

class AdminActionButtonStyles {
  static ButtonStyle neutral() {
    return OutlinedButton.styleFrom(
      minimumSize: const Size(0, 48),
      foregroundColor: AppTheme.brandBlueDark,
      side: const BorderSide(color: Color(0xFFD6E0EE)),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      textStyle: const TextStyle(
        fontWeight: FontWeight.w700,
      ),
    );
  }

  static ButtonStyle positive() {
    return OutlinedButton.styleFrom(
      minimumSize: const Size(0, 48),
      foregroundColor: const Color(0xFF067647),
      side: const BorderSide(color: Color(0xFFA6F4C5)),
      backgroundColor: const Color(0xFFE8FBF4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      textStyle: const TextStyle(
        fontWeight: FontWeight.w700,
      ),
    );
  }

  static ButtonStyle caution() {
    return OutlinedButton.styleFrom(
      minimumSize: const Size(0, 48),
      foregroundColor: const Color(0xFFB42318),
      side: const BorderSide(color: Color(0xFFFDB0AC)),
      backgroundColor: const Color(0xFFFFF0F0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      textStyle: const TextStyle(
        fontWeight: FontWeight.w700,
      ),
    );
  }

  static ButtonStyle destructive() {
    return OutlinedButton.styleFrom(
      minimumSize: const Size(0, 48),
      foregroundColor: const Color(0xFF912018),
      side: const BorderSide(color: Color(0xFFF7B3AD)),
      backgroundColor: const Color(0xFFFFEAE8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      textStyle: const TextStyle(
        fontWeight: FontWeight.w700,
      ),
    );
  }

  static ButtonStyle cautionFilled() {
    return FilledButton.styleFrom(
      minimumSize: const Size(0, 48),
      backgroundColor: const Color(0xFFB42318),
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      textStyle: const TextStyle(
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
