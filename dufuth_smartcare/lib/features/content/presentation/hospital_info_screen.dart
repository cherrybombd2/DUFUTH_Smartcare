import 'package:flutter/material.dart';

import '../../../core/models/hospital_info.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/content_service.dart';
import '../../../core/theme/app_theme.dart';

class HospitalInfoScreen extends StatefulWidget {
  const HospitalInfoScreen({
    super.key,
    required this.contentService,
  });

  final ContentService contentService;

  @override
  State<HospitalInfoScreen> createState() => _HospitalInfoScreenState();
}

class _HospitalInfoScreenState extends State<HospitalInfoScreen> {
  late Future<HospitalInfo> _hospitalInfoFuture;
  HospitalInfo? _cachedInfo;

  @override
  void initState() {
    super.initState();
    _hospitalInfoFuture = _fetchHospitalInfo();
  }

  Future<HospitalInfo> _fetchHospitalInfo({bool forceRefresh = false}) async {
    final info = await widget.contentService.fetchHospitalInfo(
      forceRefresh: forceRefresh,
    );
    if (mounted) {
      _cachedInfo = info;
    }
    return info;
  }

  Future<void> _refresh() async {
    final nextFuture = _fetchHospitalInfo(forceRefresh: true);
    setState(() {
      _hospitalInfoFuture = nextFuture;
    });
    await nextFuture;
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      return error.detail;
    }
    return 'We could not load hospital information right now.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FF),
      appBar: AppBar(title: const Text('Hospital Info')),
      body: FutureBuilder<HospitalInfo>(
        future: _hospitalInfoFuture,
        builder: (context, snapshot) {
          final info = snapshot.data ?? _cachedInfo;
          final hasVisibleData = info != null;
          final isRefreshing =
              snapshot.connectionState != ConnectionState.done && hasVisibleData;

          if (snapshot.connectionState != ConnectionState.done && !hasVisibleData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError && !hasVisibleData) {
            return _ContentErrorState(
              message: _friendlyError(snapshot.error!),
              onRetry: _refresh,
            );
          }

          final resolved = info!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
              children: [
                if (isRefreshing) ...[
                  const LinearProgressIndicator(
                    minHeight: 3,
                    color: AppTheme.brandBlue,
                    backgroundColor: Color(0xFFDCE8FF),
                  ),
                  const SizedBox(height: 14),
                ],
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2C7DF7), Color(0xFF89B9FF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        resolved.hospitalName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (_hasText(resolved.tagline)) ...[
                        const SizedBox(height: 8),
                        Text(
                          resolved.tagline!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      if (_hasText(resolved.notice)) ...[
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            resolved.notice!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _InfoSectionCard(
                  title: 'About',
                  iconAssetPath: 'assets/nav/file_icon.png',
                  child: Text(
                    _valueOrFallback(
                      resolved.about,
                      fallback:
                          'Hospital background and patient-facing information will appear here.',
                    ),
                    style: const TextStyle(color: AppTheme.textMuted, height: 1.5),
                  ),
                ),
                const SizedBox(height: 14),
                _InfoSectionCard(
                  title: 'Contact',
                  iconAssetPath: 'assets/hospital_info/phone.png',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _InfoLine(label: 'Phone', value: resolved.phone),
                      _InfoLine(label: 'Email', value: resolved.email),
                      _InfoLine(
                        label: 'Emergency',
                        value: resolved.emergencyPhone,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _InfoSectionCard(
                  title: 'Hours',
                  iconAssetPath: 'assets/hospital_info/clock.png',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _InfoLine(label: 'Working Hours', value: resolved.workingHours),
                      _InfoLine(
                        label: 'Visiting Hours',
                        value: resolved.visitingHours,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _InfoSectionCard(
                  title: 'Location',
                  iconAssetPath: 'assets/hospital_info/map_pin.png',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _InfoLine(label: 'Address', value: resolved.address),
                      _InfoLine(label: 'Directions', value: resolved.directions),
                      _InfoLine(label: 'Website', value: resolved.website),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  bool _hasText(String? value) => value != null && value.trim().isNotEmpty;

  String _valueOrFallback(String? value, {required String fallback}) {
    if (_hasText(value)) {
      return value!.trim();
    }
    return fallback;
  }
}

class _InfoSectionCard extends StatelessWidget {
  const _InfoSectionCard({
    required this.title,
    required this.child,
    this.iconAssetPath,
  });

  final String title;
  final String? iconAssetPath;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 42,
                height: 42,
                child: iconAssetPath != null
                    ? Image.asset(
                        iconAssetPath!,
                        fit: BoxFit.contain,
                      )
                    : const Icon(
                        Icons.info_outline_rounded,
                        color: AppTheme.brandBlue,
                        size: 34,
                      ),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.brandBlueDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final resolved =
        value != null && value!.trim().isNotEmpty ? value!.trim() : 'Not provided yet';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(
            color: AppTheme.textMuted,
            height: 1.45,
            fontSize: 14,
          ),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(
                color: AppTheme.brandBlueDark,
                fontWeight: FontWeight.w700,
              ),
            ),
            TextSpan(text: resolved),
          ],
        ),
      ),
    );
  }
}

class _ContentErrorState extends StatelessWidget {
  const _ContentErrorState({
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
              size: 46,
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
