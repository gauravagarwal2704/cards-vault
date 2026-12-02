import 'dart:io';

import 'package:cards_wallet/models/card_data.dart';
import 'package:cards_wallet/providers/theme_provider.dart';
import 'package:cards_wallet/screens/card_detail_screen.dart';
import 'package:cards_wallet/screens/card_edit_screen.dart';
import 'package:cards_wallet/services/auth_service.dart';
import 'package:cards_wallet/services/card_snapshot_share.dart';
import 'package:cards_wallet/widgets/wallet_card_face.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SnapshotPathProvider extends PathProviderPlatform {
  _SnapshotPathProvider(this.path);

  final String path;

  @override
  Future<String?> getTemporaryPath() async => path;
}

class _DetailTestCard extends CardData {
  final bool hasAdditionalInfo;

  _DetailTestCard({this.hasAdditionalInfo = false})
    : super(
        encryptedCardNumber: 'unused',
        encryptedExpiryDate: 'unused',
        lastFourDigits: '1111',
        cardType: 'Visa',
        cardNickname: 'Everyday',
        notes: hasAdditionalInfo ? 'First line\nSecond line' : null,
      );

  @override
  Future<String> getDecryptedCardNumber() async => '4111111111111111';

  @override
  Future<String> getDecryptedExpiryDate() async => '12/30';

  @override
  Future<String?> getDecryptedCardholderName() async => 'Test User';

  @override
  Future<String?> getDecryptedCvv() async => '123';

  @override
  Future<String?> getDecryptedAccountNumber() async =>
      hasAdditionalInfo ? '001234567890' : null;

  @override
  Future<String?> getDecryptedIfscCode() async =>
      hasAdditionalInfo ? 'HDFC0001234' : null;

  @override
  Future<String?> getDecryptedUpiId() async =>
      hasAdditionalInfo ? 'test@bank' : null;
}

Widget _testApp({bool hasAdditionalInfo = false}) {
  return MultiProvider(
    providers: [
      Provider<AuthenticationCoordinator>.value(
        value: AuthenticationCoordinator.forTesting(_AllowAuthentication()),
      ),
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
    ],
    child: Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) => MaterialApp(
        theme: themeProvider.lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => CardDetailScreen(
                      card: _DetailTestCard(
                        hasAdditionalInfo: hasAdditionalInfo,
                      ),
                      cardIndex: 0,
                    ),
                  ),
                ),
                child: const Text('Open card'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _AllowAuthentication implements AuthenticationBackend {
  @override
  bool isAuthenticationInProgress = false;
  @override
  String? get lastErrorMessage => null;

  @override
  Future<bool> authenticateForProtectedAction({required String reason}) async =>
      true;

  @override
  Future<bool> authenticateForAppLock(BuildContext context) async => true;

  @override
  Future<void> cancelAuthentication() async {}

  @override
  void clearCardDetailsAuthCooldown() {}

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async => const [];

  @override
  Future<void> prepareForAppLock() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('detail sections expose full-card edit actions', (tester) async {
    await tester.pumpWidget(_testApp());
    await tester.tap(find.text('Open card'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('edit-card-details')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('edit-additional-information')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('edit-card-details')),
        matching: find.byIcon(Icons.edit_outlined),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'copying protected fields preserves visibility and the hide timer',
    (tester) async {
      final copied = <String>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const securityChannel = MethodChannel('cards_wallet/security');
      messenger.setMockMethodCallHandler(securityChannel, (call) async {
        expect(call.method, 'copySensitiveText');
        copied.add(call.arguments as String);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(securityChannel, null),
      );
      await tester.pumpWidget(_testApp());
      await tester.tap(find.text('Open card'));
      await tester.pumpAndSettle();

      WalletCardFace face() => tester.widget(find.byType(WalletCardFace));
      Future<void> copyField(String label) async {
        final copy = find.byTooltip('Copy $label');
        await tester.ensureVisible(copy);
        await tester.tap(copy);
        await tester.pumpAndSettle();
      }

      for (final label in ['Card Number', 'Expiry Date', 'Security code']) {
        await copyField(label);
        expect(find.byTooltip('Show $label'), findsOneWidget);
      }
      expect(copied, ['4111111111111111', '12/30', '123']);
      expect(face().cardNumber, '•••• •••• •••• 1111');
      expect(face().expiryDate, CardData.hiddenExpiryDate);
      expect(find.text('123'), findsNothing);

      final showNumber = find.byTooltip('Show Card Number');
      await tester.ensureVisible(showNumber);
      await tester.tap(showNumber);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 25));
      await copyField('Card Number');
      expect(copied.last, '4111111111111111');
      expect(face().cardNumber, '4111 1111 1111 1111');

      await tester.pump(const Duration(seconds: 6));
      expect(face().cardNumber, '•••• •••• •••• 1111');
      expect(find.byTooltip('Show Card Number'), findsOneWidget);
    },
  );

  testWidgets('individual and global eyes keep the card preview in sync', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp());
    await tester.tap(find.text('Open card'));
    await tester.pumpAndSettle();

    WalletCardFace face() => tester.widget(find.byType(WalletCardFace));
    final showExpiry = find.byTooltip('Show Expiry Date');
    await tester.ensureVisible(showExpiry);
    await tester.tap(showExpiry);
    await tester.pumpAndSettle();
    expect(face().expiryDate, '12/30');
    expect(face().cardNumber, '•••• •••• •••• 1111');

    final showCvv = find.byTooltip('Show Security code');
    await tester.ensureVisible(showCvv);
    await tester.tap(showCvv);
    await tester.pumpAndSettle();
    expect(find.text('123'), findsOneWidget);

    await tester.tap(find.byTooltip('Hide Security code'));
    await tester.pumpAndSettle();
    expect(find.text('123'), findsNothing);

    await tester.tap(find.byTooltip('Show all card details'));
    await tester.pumpAndSettle();
    expect(face().cardNumber, '4111 1111 1111 1111');
    expect(face().expiryDate, '12/30');
    expect(find.text('123'), findsOneWidget);
    expect(face().snapshotSecurityCode, isNull);

    await tester.tap(find.byTooltip('Hide all card details'));
    await tester.pumpAndSettle();
    expect(face().cardNumber, '•••• •••• •••• 1111');
    expect(face().expiryDate, CardData.hiddenExpiryDate);
    expect(find.byTooltip('Show Expiry Date'), findsOneWidget);
  });

  testWidgets('share drawer places field choices above the three actions', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 650);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_testApp(hasAdditionalInfo: true));
    await tester.tap(find.text('Open card'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Share card'));
    await tester.pumpAndSettle();

    final number = find.widgetWithText(FilterChip, 'Card number');
    final cvv = find.widgetWithText(FilterChip, 'CVV');
    final upi = find.widgetWithText(FilterChip, 'UPI ID');
    final primary = find.widgetWithText(FilledButton, 'Share selected details');
    final snapshot = find.widgetWithText(OutlinedButton, 'Share snapshot');
    final encrypted = find.widgetWithText(
      OutlinedButton,
      'Share encrypted file',
    );

    const expectedIcons = {
      'Card number': Icons.credit_card_outlined,
      'Expiry': Icons.calendar_today_outlined,
      'CVV': Icons.lock_outline,
      'Name': Icons.person_outline,
      'Account number': Icons.account_balance_outlined,
      'IFSC code': Icons.tag,
      'UPI ID': Icons.qr_code,
    };
    expect(find.byType(FilterChip), findsNWidgets(expectedIcons.length));
    for (final entry in expectedIcons.entries) {
      final pill = find.widgetWithText(FilterChip, entry.key);
      expect(
        find.descendant(of: pill, matching: find.byIcon(entry.value)),
        findsOneWidget,
      );
      final label = tester.widget<Text>(
        find.descendant(of: pill, matching: find.text(entry.key)),
      );
      expect(label.maxLines, 1);
      expect(label.softWrap, isFalse);
    }
    final numberSize = tester.getSize(number);
    expect(numberSize.width, greaterThan(tester.getSize(cvv).width));
    expect(
      tester.getTopLeft(upi).dy,
      greaterThan(tester.getTopLeft(number).dy),
    );
    expect(
      tester.getTopLeft(primary).dy,
      greaterThan(tester.getBottomLeft(upi).dy),
    );
    expect(
      tester.getTopLeft(snapshot).dy,
      greaterThan(tester.getBottomLeft(primary).dy),
    );
    expect(tester.getTopLeft(snapshot).dy, tester.getTopLeft(encrypted).dy);
    expect(tester.getSize(snapshot), tester.getSize(encrypted));
    expect(tester.widget<FilledButton>(primary).onPressed, isNull);

    await tester.tap(number);
    await tester.pumpAndSettle();
    final selectedNumber = tester.widget<FilterChip>(number);
    expect(selectedNumber.selected, isTrue);
    expect(
      find.descendant(
        of: number,
        matching: find.byIcon(Icons.credit_card_outlined),
      ),
      findsOneWidget,
    );
    expect(selectedNumber.showCheckmark, isFalse);
    expect(tester.getSize(number), numberSize);
    expect(tester.widget<FilledButton>(primary).onPressed, isNotNull);
    await tester.tap(number);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(primary).onPressed, isNull);

    await tester.ensureVisible(encrypted);
    await tester.tap(encrypted);
    await tester.pumpAndSettle();
    expect(find.text('Share Card File'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'sharing the unmasked preview sends a PNG and keeps the details masked',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 650);
      addTearDown(tester.view.reset);
      final temp = Directory.systemTemp.createTempSync(
        'cardvault-snapshot-test-',
      );
      final previousPathProvider = PathProviderPlatform.instance;
      PathProviderPlatform.instance = _SnapshotPathProvider(temp.path);
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
      Uint8List? sharedImage;
      File? stagedImage;
      messenger.setMockMethodCallHandler(shareChannel, (call) async {
        if (call.method == 'shareFiles') {
          final args = call.arguments as Map;
          expect(args['mimeTypes'], ['image/png']);
          final path = (args['paths'] as List).single as String;
          stagedImage = File(path);
          sharedImage = stagedImage!.readAsBytesSync();
        }
        return 'test-recipient';
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(shareChannel, null);
        PathProviderPlatform.instance = previousPathProvider;
        if (temp.existsSync()) temp.deleteSync(recursive: true);
      });
      await tester.pumpWidget(_testApp());
      await tester.tap(find.text('Open card'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Share card'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share snapshot'));
      await tester.pumpAndSettle();

      final capture = find.descendant(
        of: find.byType(Dialog),
        matching: find.byWidgetPredicate(
          (widget) => widget is RepaintBoundary && widget.key is GlobalKey,
        ),
      );
      final face = find.descendant(
        of: capture,
        matching: find.byType(WalletCardFace),
      );
      final expiry = find.descendant(of: face, matching: find.text('12/30'));
      final cvvLabel = find.descendant(of: face, matching: find.text('CVV'));
      final cvv = find.descendant(of: face, matching: find.text('123'));
      expect(cvvLabel, findsOneWidget);
      expect(cvv, findsOneWidget);
      expect(
        tester.getTopLeft(cvvLabel).dx,
        greaterThan(tester.getTopRight(expiry).dx),
      );
      expect(
        tester.getCenter(cvv).dy,
        closeTo(tester.getCenter(expiry).dy, 0.01),
      );
      expect(tester.getRect(face).contains(tester.getBottomRight(cvv)), isTrue);
      expect(tester.getSize(capture), tester.getSize(face));
      final captureHeight = tester.getSize(capture).height;
      final snapshot = tester.widget<WalletCardFace>(face);
      expect(snapshot.cardNumber, '4111 1111 1111 1111');
      expect(snapshot.expiryDate, '12/30');
      expect(snapshot.cardholderName, 'Test User');
      expect(find.text('Share image'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.runAsync(() async {
        final share = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Share image'),
        );
        final shareFuture = (share.onPressed! as Future<void> Function())();
        await tester.pump();
        await shareFuture.timeout(const Duration(seconds: 5));
      });
      expect(sharedImage?.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
      expect(
        ByteData.sublistView(sharedImage!).getUint32(20),
        (captureHeight * 3).ceil(),
      );
      expect(stagedImage?.existsSync(), isFalse);
      await tester.pumpAndSettle();
      final detail = tester.widget<WalletCardFace>(find.byType(WalletCardFace));
      expect(detail.cardNumber, '•••• •••• •••• 1111');
      expect(detail.expiryDate, CardData.hiddenExpiryDate);
      expect(detail.snapshotSecurityCode, isNull);
    },
  );

  test(
    'snapshot cleanup keeps fresh images and unrelated share files',
    () async {
      final temp = await Directory.systemTemp.createTemp(
        'cardvault-cache-test-',
      );
      final previousPathProvider = PathProviderPlatform.instance;
      PathProviderPlatform.instance = _SnapshotPathProvider(temp.path);
      addTearDown(() async {
        PathProviderPlatform.instance = previousPathProvider;
        await temp.delete(recursive: true);
      });

      final shareCache = await Directory('${temp.path}/share_plus').create();
      final oldImage = await File('${shareCache.path}/card_snapshot_old.png')
          .writeAsString('old');
      final freshImage = await File(
        '${shareCache.path}/card_snapshot_fresh.png',
      ).writeAsString('fresh');
      final unrelatedFile = await File('${shareCache.path}/diagnostics.txt')
          .writeAsString('unrelated');
      final old = DateTime.now().subtract(const Duration(hours: 2));
      await oldImage.setLastModified(old);
      await unrelatedFile.setLastModified(old);

      await CardSnapshotShare.purgeExpired();

      expect(await oldImage.exists(), isFalse);
      expect(await freshImage.exists(), isTrue);
      expect(await unrelatedFile.exists(), isTrue);
    },
  );

  testWidgets('additional information copies each complete saved value', (
    tester,
  ) async {
    final copied = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(_testApp(hasAdditionalInfo: true));
    await tester.tap(find.text('Open card'));
    await tester.pumpAndSettle();
    for (final entry in {
      'Account Number': '001234567890',
      'IFSC Code': 'HDFC0001234',
      'UPI ID': 'test@bank',
      'Notes': 'First line\nSecond line',
    }.entries) {
      final copy = find.byTooltip('Copy ${entry.key}');
      await tester.ensureVisible(copy);
      await tester.pumpAndSettle();
      await tester.tap(copy);
      await tester.pumpAndSettle();
      expect(copied.last, entry.value);
      expect(find.text('${entry.key} copied'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    }
    expect(copied, hasLength(4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty additional fields keep visible disabled copy buttons', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp());
    await tester.tap(find.text('Open card'));
    await tester.pumpAndSettle();
    for (final label in ['Account Number', 'IFSC Code', 'UPI ID', 'Notes']) {
      final copy = find.byTooltip('Copy $label');
      expect(copy, findsOneWidget);
      final button = find.ancestor(of: copy, matching: find.byType(IconButton));
      expect(tester.widget<IconButton>(button).onPressed, isNull);
    }
  });

  testWidgets('dragging the displayed card down closes its detail route', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp());
    await tester.tap(find.text('Open card'));
    await tester.pumpAndSettle();

    final swipeTarget = find.byKey(const ValueKey('card-detail-swipe-target'));
    expect(swipeTarget, findsOneWidget);

    await tester.drag(swipeTarget, const Offset(0, 140));
    await tester.pumpAndSettle();

    expect(find.text('Open card'), findsOneWidget);
    expect(find.byType(CardDetailScreen), findsNothing);
  });

  testWidgets('additional information pencil opens its editor section', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp());
    await tester.tap(find.text('Open card'));
    await tester.pumpAndSettle();

    final editAdditional = find.byKey(
      const ValueKey('edit-additional-information'),
    );
    await tester.ensureVisible(editAdditional);
    await tester.tap(editAdditional);
    await tester.pumpAndSettle();

    expect(find.byType(CardEditScreen), findsOneWidget);
    final section = find.text('Additional Information');
    expect(section, findsOneWidget);
    final preview = find.descendant(
      of: find.byType(CardEditScreen),
      matching: find.byType(WalletCardFace),
    );
    final previewBottom = tester.getBottomLeft(preview).dy;
    expect(section.hitTestable(), findsOneWidget);
    expect(tester.getTopLeft(section).dy, greaterThan(previewBottom));
    expect(tester.getTopLeft(section).dy, lessThan(previewBottom + 100));
  });
}
