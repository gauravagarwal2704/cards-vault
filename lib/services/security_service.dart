import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_log_service.dart';
import 'auth_service.dart';

class SecurityService {
  static final SecurityService _instance = SecurityService._internal();
  factory SecurityService() => _instance;
  SecurityService._internal();

  static const MethodChannel _channel = MethodChannel('cards_wallet/security');
  static const _allowScreenshotsKey = 'developer_allow_screenshots';

  Future<void>? _initialization;
  bool _isInitialized = false;
  bool _screenshotsAllowed = false;

  final AuthenticationCoordinator authentication = AuthenticationCoordinator();

  bool get supportsScreenshotBlocking => Platform.isAndroid;
  bool get screenshotsAllowed => _screenshotsAllowed;

  Future<void> initialize() async {
    if (_isInitialized) return;
    await (_initialization ??= _initialize());
    _isInitialized = true;
  }

  Future<void> _initialize() async {
    if (!supportsScreenshotBlocking) return;

    // Apply the saved setting before the first Flutter frame is released.
    var allowed = false;
    try {
      final preferences = await SharedPreferences.getInstance();
      allowed = preferences.getBool(_allowScreenshotsKey) ?? false;
    } catch (error, stackTrace) {
      _recordFailure(error, stackTrace);
    }
    try {
      await _applyScreenshotSetting(allowed);
      _screenshotsAllowed = allowed;
    } catch (error, stackTrace) {
      _recordFailure(error, stackTrace);
    }
  }

  Future<void> setScreenshotsAllowed(bool allowed) async {
    if (!supportsScreenshotBlocking || allowed == _screenshotsAllowed) return;

    final preferences = await SharedPreferences.getInstance();
    try {
      await _applyScreenshotSetting(allowed);
      if (!await preferences.setBool(_allowScreenshotsKey, allowed)) {
        throw StateError('Screenshot preference could not be saved');
      }
      _screenshotsAllowed = allowed;
    } catch (error, stackTrace) {
      _recordFailure(error, stackTrace);
      await _applyScreenshotSetting(_screenshotsAllowed);
      await preferences.setBool(_allowScreenshotsKey, _screenshotsAllowed);
      rethrow;
    }
  }

  Future<void> _applyScreenshotSetting(bool allowed) => _channel.invokeMethod(
    allowed ? 'disableScreenshotPrevention' : 'enableScreenshotPrevention',
  );

  void _recordFailure(Object error, StackTrace stackTrace) {
    AppLogService.instance.recordFailure(
      'Change screenshot prevention',
      error,
      stackTrace,
      category: 'Failure/Security',
    );
  }
}
