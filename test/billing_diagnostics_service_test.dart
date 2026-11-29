import 'dart:async';

import 'package:cards_wallet/services/app_log_service.dart';
import 'package:cards_wallet/services/billing_diagnostics_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryLogs implements DiagnosticLogStore {
  @override
  Future<void> clear() async {}
  @override
  Future<List<String>> load() async => [];
  @override
  Future<void> save(List<String> entries) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('cards_wallet/billing-diagnostics-test');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late AppLogService log;
  late BillingDiagnosticsService diagnostics;

  setUp(() {
    log = AppLogService.forTesting(_MemoryLogs());
    diagnostics = BillingDiagnosticsService(channel: channel, log: log);
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'records raw catalog failure codes and redacts debug messages',
    () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'getBillingDiagnostics');
        expect(call.arguments, isNull);
        return {
          'probeStatus': 'completed',
          'queryResponseCode': 4,
          'queryDebugMessage': 'Unavailable for private@example.com',
          'support_tip_1.statusCode': 3,
          'missingProductIds': 'support_tip_1,support_tip_2',
          'installerPackage': 'com.android.vending',
          'playStoreVersion': '44.1',
          'playServicesEnabled': true,
          'purchaseToken': 'sensitive-token-do-not-store',
          'account': 'private-account-do-not-store',
          'billingCountry': 'private-country-do-not-store',
          'queryDetails': {'receipt': 'private-receipt-do-not-store'},
          'support_tip_1.statusCode.extra': 'private-extra-do-not-store',
        };
      });
      await diagnostics.capture();
      final report = log.buildReport({});
      expect(report, contains('field=queryResponseCode, value=4'));
      expect(
        report,
        contains('field=support_tip_1.statusCode, value=3 (PRODUCT_NOT_FOUND)'),
      );
      expect(report, contains('value=4 (ITEM_UNAVAILABLE)'));
      expect(
        report,
        contains('field=installerPackage, value=com.android.vending'),
      );
      expect(report, contains('[REDACTED_ACCOUNT_ID]'));
      for (final secret in ['private@example.com', 'do-not-store']) {
        expect(report, isNot(contains(secret)));
      }
    },
  );

  test('coalesces overlapping probes and permits a later refresh', () async {
    var calls = 0;
    final pending = Completer<Map<String, Object>>();
    messenger.setMockMethodCallHandler(channel, (_) async {
      calls++;
      return calls == 1 ? await pending.future : {'probeStatus': 'completed'};
    });
    final first = diagnostics.capture();
    final second = diagnostics.capture();
    expect(identical(first, second), isTrue);
    pending.complete({'probeStatus': 'completed'});
    await Future.wait([first, second]);
    expect(calls, 1);
    await diagnostics.capture();
    expect(calls, 2);
  });

  test('timeout and platform errors remain diagnostic only', () async {
    diagnostics = BillingDiagnosticsService(
      channel: channel,
      log: log,
      timeout: const Duration(milliseconds: 5),
    );
    final pending = Completer<Object?>();
    messenger.setMockMethodCallHandler(channel, (_) => pending.future);
    await diagnostics.capture();
    expect(log.buildReport({}), contains('probe timed out'));
    pending.complete(null);

    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(
        code: 'failed',
        details: 'secret-platform-payload',
      );
    });
    await diagnostics.capture();
    final report = log.buildReport({});
    expect(report, contains('errorType=PlatformException'));
    expect(report, isNot(contains('secret-platform-payload')));
  });

  test('missing native handler is reported without throwing', () async {
    await diagnostics.capture();
    expect(log.buildReport({}), contains('probe unavailable in this build'));
  });
}
