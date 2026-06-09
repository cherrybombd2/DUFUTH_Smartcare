import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/auth_profile.dart';
import 'api_service.dart';

class AuthService {
  static const _rememberMeKey = 'remember_me';
  static const _cachedProfileKey = 'cached_auth_profile';

  AuthService({
    FirebaseAuth? firebaseAuth,
    FirebaseMessaging? firebaseMessaging,
    ApiService? apiService,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _firebaseMessaging = firebaseMessaging ?? FirebaseMessaging.instance,
        _apiService = apiService ?? ApiService(baseUrl: AppConfig.apiBaseUrl);

  final FirebaseAuth _firebaseAuth;
  final FirebaseMessaging _firebaseMessaging;
  final ApiService _apiService;
  StreamSubscription<String>? _tokenRefreshSubscription;
  bool _pushInitialized = false;

  User? get currentUser => _firebaseAuth.currentUser;

  Future<User?> waitForRestoredUser({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final immediateUser = _firebaseAuth.currentUser;
    if (immediateUser != null) {
      return immediateUser;
    }

    try {
      return await _firebaseAuth
          .authStateChanges()
          .firstWhere((user) => user != null)
          .timeout(timeout);
    } catch (_) {
      return _firebaseAuth.currentUser;
    }
  }

  Future<bool> shouldRememberSession() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_rememberMeKey) ?? false;
  }

  Future<void> setRememberSession(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberMeKey, value);
  }

  Future<void> cacheProfile(AuthProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cachedProfileKey, jsonEncode(profile.toJson()));
  }

  Future<AuthProfile?> getCachedProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cachedProfileKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return AuthProfile.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearCachedProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cachedProfileKey);
  }

  Future<UserCredential> signUpWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await syncCurrentDeviceToken();
    return credential;
  }

  Future<UserCredential> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final credential = await _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    await syncCurrentDeviceToken();
    return credential;
  }

  Future<void> initializePushNotifications() async {
    if (_pushInitialized) {
      return;
    }
    _pushInitialized = true;

    try {
      await _firebaseMessaging.requestPermission();
      await _firebaseMessaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      await syncCurrentDeviceToken();
      _tokenRefreshSubscription ??=
          _firebaseMessaging.onTokenRefresh.listen((token) async {
        try {
          await _syncDeviceToken(token);
        } catch (_) {}
      });
    } catch (_) {}
  }

  Future<void> syncCurrentDeviceToken() async {
    if (_firebaseAuth.currentUser == null) {
      return;
    }

    try {
      final token = await _firebaseMessaging.getToken();
      if (token == null || token.isEmpty) {
        return;
      }
      await _syncDeviceToken(token);
    } catch (_) {}
  }

  Future<String> getIdToken({bool forceRefresh = false}) async {
    final user = _firebaseAuth.currentUser ?? await waitForRestoredUser();
    if (user == null) {
      throw StateError('No signed-in Firebase user.');
    }

    final idToken = await user.getIdToken(forceRefresh);
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Firebase returned an empty ID token.');
    }

    return idToken;
  }

  Future<AuthProfile> verifyToken() async {
    final idToken = await getIdToken();
    final response = await _apiService.postWithToken(
      path: '/auth/verify-token',
      idToken: idToken,
    );
    await syncCurrentDeviceToken();
    final profile = AuthProfile.fromJson(
      (response['user'] as Map<String, dynamic>?) ?? response,
    );
    await cacheProfile(profile);
    return profile;
  }

  Future<AuthProfile> fetchCurrentProfile() async {
    final idToken = await getIdToken();
    final response = await _apiService.getWithToken(
      path: '/auth/me',
      idToken: idToken,
    );
    await syncCurrentDeviceToken();
    final profile = AuthProfile.fromJson(response);
    await cacheProfile(profile);
    return profile;
  }

  Future<AuthProfile> registerPatient({
    required String fullName,
    String? phone,
    String? gender,
    String? dateOfBirth,
    String? address,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? medicalRecordNumber,
  }) async {
    final idToken = await getIdToken();
    final response = await _apiService.postWithToken(
      path: '/auth/register',
      idToken: idToken,
      body: {
        'full_name': fullName,
        'phone': phone,
        'gender': gender,
        'date_of_birth': dateOfBirth,
        'address': address,
        'emergency_contact_name': emergencyContactName,
        'emergency_contact_phone': emergencyContactPhone,
        'medical_record_number': medicalRecordNumber,
      },
    );
    await syncCurrentDeviceToken();
    final profile = AuthProfile.fromJson(response);
    await cacheProfile(profile);
    return profile;
  }

  Future<AuthProfile> updateProfile({
    String? fullName,
    String? phone,
    String? gender,
    String? dateOfBirth,
    String? address,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? medicalRecordNumber,
  }) async {
    final idToken = await getIdToken();
    final body = <String, dynamic>{};
    if (fullName != null) {
      body['full_name'] = fullName;
    }
    if (phone != null) {
      body['phone'] = phone;
    }
    if (gender != null) {
      body['gender'] = gender;
    }
    if (dateOfBirth != null) {
      body['date_of_birth'] = dateOfBirth;
    }
    if (address != null) {
      body['address'] = address;
    }
    if (emergencyContactName != null) {
      body['emergency_contact_name'] = emergencyContactName;
    }
    if (emergencyContactPhone != null) {
      body['emergency_contact_phone'] = emergencyContactPhone;
    }
    if (medicalRecordNumber != null) {
      body['medical_record_number'] = medicalRecordNumber;
    }
    final response = await _apiService.patchWithToken(
      path: '/auth/me',
      idToken: idToken,
      body: body,
    );
    await syncCurrentDeviceToken();
    final profile = AuthProfile.fromJson(response);
    await cacheProfile(profile);
    return profile;
  }

  Future<void> signOut({bool clearRememberSession = true}) async {
    if (clearRememberSession) {
      await setRememberSession(false);
    }
    await clearCachedProfile();
    await _firebaseAuth.signOut();
  }

  Future<void> sendPasswordResetEmail({
    required String email,
  }) {
    return _firebaseAuth.sendPasswordResetEmail(email: email);
  }

  Future<void> _syncDeviceToken(String token) async {
    final idToken = await getIdToken(forceRefresh: false);
    await _apiService.postWithToken(
      path: '/auth/device-token',
      idToken: idToken,
      body: {
        'token': token,
        'platform': _platformName(),
      },
    );
  }

  String _platformName() {
    if (kIsWeb) {
      return 'web';
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.macOS:
        return 'macos';
      case TargetPlatform.windows:
        return 'windows';
      case TargetPlatform.linux:
        return 'linux';
      case TargetPlatform.fuchsia:
        return 'fuchsia';
    }
  }
}
