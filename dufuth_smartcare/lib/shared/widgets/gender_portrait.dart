import 'package:flutter/material.dart';

class GenderPortrait extends StatelessWidget {
  const GenderPortrait({
    super.key,
    required this.gender,
    required this.maleAssetPath,
    required this.femaleAssetPath,
    required this.width,
    required this.height,
    this.fit = BoxFit.contain,
    this.useRepaintBoundary = false,
    this.fallbackBackgroundColor = Colors.transparent,
    this.fallbackIconColor = Colors.black54,
    this.fallbackIcon = Icons.person_rounded,
    this.fallbackIconSize = 24,
  });

  final String? gender;
  final String maleAssetPath;
  final String femaleAssetPath;
  final double width;
  final double height;
  final BoxFit fit;
  final bool useRepaintBoundary;
  final Color fallbackBackgroundColor;
  final Color fallbackIconColor;
  final IconData fallbackIcon;
  final double fallbackIconSize;

  @override
  Widget build(BuildContext context) {
    final normalized = (gender ?? '').trim().toLowerCase();
    final assetPath = _assetPathForGender(normalized);
    if (assetPath != null) {
      final image = SizedBox(
        width: width,
        height: height,
        child: Image.asset(
          assetPath,
          fit: fit,
        ),
      );
      if (useRepaintBoundary) {
        return RepaintBoundary(child: image);
      }
      return image;
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: fallbackBackgroundColor,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(
        fallbackIcon,
        color: fallbackIconColor,
        size: fallbackIconSize,
      ),
    );
  }

  String? _assetPathForGender(String normalized) {
    if (_isMale(normalized)) {
      return maleAssetPath;
    }
    if (_isFemale(normalized)) {
      return femaleAssetPath;
    }
    return null;
  }

  bool _isMale(String value) {
    return value == 'male' || value == 'm' || value == 'boy';
  }

  bool _isFemale(String value) {
    return value == 'female' || value == 'f' || value == 'girl';
  }
}
