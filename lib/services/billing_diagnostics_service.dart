import 'dart:async';

import 'package:flutter/services.dart';

import 'app_log_service.dart';

/// A read-only probe used after Play returns an incomplete tip catalog.
/// It never requests accounts, purchase history, tokens, or billing country.
class BillingDiagnosticsService {
  BillingDiagnosticsService({
    MethodChannel? channel,
    AppLogService? log,
    this.timeout = const Duration(seconds: 15),
  }) : _channel = channel ?? const MethodChannel('cards_wallet/support'),
       _log = log ?? AppLogService.instance;

  final MethodChannel _channel;
  final AppLogService _log;
  final Duration timeout;
  Future<void>? _capture;

  Future<void> capture() {
    return _capture ??= _collect().whenComplete(() => _capture = null);
  }

  Future<void> _collect() async {
    _log.action('Billing', 'Catalog diagnostic probe started');
    try {
      final report = await _channel
          .invokeMapMethod<String, dynamic>('getBillingDiagnostics')
          .timeout(timeout);
      if (report == null) {
        _log.action('Billing', 'Catalog diagnostic probe returned no report');
        return;
      }
      // Persist only explicitly approved scalar fields, never whole SDK objects.
      for (final entry in report.entries) {
        if (!_allowedField(entry.key)) continue;
        final value = entry.value;
        if (value is! String && value is! int && value is! bool) continue;
        final text = _describe(entry.key, value!);
        _log.action(
          'Billing',
          'Catalog diagnostic',
          details: {
            'field': entry.key,
            'value': text.length > 400 ? text.substring(0, 400) : text,
          },
        );
      }
      _log.action('Billing', 'Catalog diagnostic probe completed');
    } on TimeoutException {
      _log.action('Billing', 'Catalog diagnostic probe timed out');
    } on MissingPluginException {
      _log.action(
        'Billing',
        'Catalog diagnostic probe unavailable in this build',
      );
    } catch (error) {
      // Exception details can contain platform payloads; retain only the type.
      _log.action(
        'Billing',
        'Catalog diagnostic probe failed',
        details: {'errorType': error.runtimeType.toString()},
      );
    }
  }

  static String _describe(String key, Object value) {
    final String? name;
    if (key.endsWith('.statusCode')) {
      name = const {
        0: 'UNKNOWN',
        2: 'INVALID_PRODUCT_ID_FORMAT',
        3: 'PRODUCT_NOT_FOUND',
        4: 'NO_ELIGIBLE_OFFER',
      }[value];
    } else if (key.endsWith('ResponseCode')) {
      name = const {
        -3: 'SERVICE_TIMEOUT',
        -2: 'FEATURE_NOT_SUPPORTED',
        -1: 'SERVICE_DISCONNECTED',
        0: 'OK',
        1: 'USER_CANCELED',
        2: 'SERVICE_UNAVAILABLE',
        3: 'BILLING_UNAVAILABLE',
        4: 'ITEM_UNAVAILABLE',
        5: 'DEVELOPER_ERROR',
        6: 'ERROR',
        7: 'ITEM_ALREADY_OWNED',
        8: 'ITEM_NOT_OWNED',
        12: 'NETWORK_ERROR',
      }[value];
    } else {
      name = null;
    }
    return name == null ? value.toString() : '$value ($name)';
  }

  static bool _allowedField(String key) =>
      const {
        'packageName',
        'appVersion',
        'appBuild',
        'installerPackage',
        'playStoreVersion',
        'playStoreBuild',
        'playStoreEnabled',
        'playServicesVersion',
        'playServicesBuild',
        'playServicesEnabled',
        'probeStatus',
        'elapsedMs',
        'billingLibraryVersion',
        'setupResponseCode',
        'setupDebugMessage',
        'productDetailsResponseCode',
        'productDetailsDebugMessage',
        'queryResponseCode',
        'queryDebugMessage',
        'queryElapsedMs',
        'returnedProductIds',
        'missingProductIds',
      }.contains(key) ||
      RegExp(r'^support_tip_[1-7]\.statusCode$').hasMatch(key);
}
