import 'dart:ui' as ui;

import 'package:cards_wallet/models/card_data.dart';
import 'package:cards_wallet/models/carousel_options.dart';
import 'package:cards_wallet/widgets/infinite_card_deck.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

CardData _card(int index) => CardData(
  encryptedCardNumber: 'encrypted-$index',
  encryptedExpiryDate: 'encrypted-expiry-$index',
  lastFourDigits: index.toString().padLeft(4, '0'),
  cardType: 'visa',
  id: 'card-$index',
);

class _CardWithDetails extends CardData {
  _CardWithDetails()
    : super(
        encryptedCardNumber: 'encrypted',
        encryptedExpiryDate: 'encrypted',
        lastFourDigits: '4242',
        cardType: 'visa',
        id: 'detailed',
      );

  @override
  Future<String?> getDecryptedCardholderName() async => 'Alexandra Morrison';

  @override
  Future<String> getDecryptedExpiryDate() async => '12/30';
}

Widget _deck({
  ValueChanged<int>? onCardChanged,
  ValueChanged<CardData>? onCardEdit,
  CarouselOptions options = defaultCarouselOptions,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 400,
          height: 520,
          child: InfiniteCardDeck(
            cards: List.generate(8, _card),
            options: options,
            onCardChanged: onCardChanged,
            onCardEdit: onCardEdit,
          ),
        ),
      ),
    ),
  );
}

Color readPixel(ByteData data, int width, Offset offset) {
  final index = (offset.dy.round() * width + offset.dx.round()) * 4;
  return Color.fromARGB(
    data.getUint8(index + 3),
    data.getUint8(index),
    data.getUint8(index + 1),
    data.getUint8(index + 2),
  );
}

void main() {
  testWidgets('swipe actions fade the deck and Edit targets the focused card', (
    tester,
  ) async {
    CardData? edited;
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: _deck(onCardEdit: (card) => edited = card),
      ),
    );
    await tester.pump();
    await tester.drag(
      find.byKey(const ValueKey('deck-swipe-card-0')),
      const Offset(-180, 0),
    );
    await tester.pumpAndSettle();
    final share = find.byTooltip('Share');
    final delete = find.byTooltip('Delete');
    final edit = find.byTooltip('Edit');
    for (final action in [share, delete, edit]) {
      expect(action.hitTestable(), findsOneWidget);
    }

    final background = Theme.of(tester.element(share)).colorScheme.surface;
    final shareBox = tester.getRect(share);
    final deleteBox = tester.getRect(delete);
    final gap = Offset(
      (shareBox.right + deleteBox.left) / 2,
      shareBox.center.dy,
    );
    final boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final pixels = await tester.runAsync(() async {
      final image = await boundary.toImage();
      try {
        final data = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        return [
          for (final offset in [gap, gap + const Offset(0, 60)])
            readPixel(data, image.width, boundary.globalToLocal(offset)),
        ];
      } finally {
        image.dispose();
      }
    });
    for (final pixel in pixels!) {
      expect(pixel.r, closeTo(background.r, .07));
      expect(pixel.g, closeTo(background.g, .07));
      expect(pixel.b, closeTo(background.b, .07));
    }

    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(edited?.id, 'card-0');
    expect(find.byTooltip('Edit'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('large decks render a bounded seven-card depth window', (
    tester,
  ) async {
    await tester.pumpWidget(_deck());
    await tester.pump();

    final renderedCards = find.byWidgetPredicate((widget) {
      final key = widget.key;
      return key is ValueKey<String> && key.value.startsWith('deck-card-');
    });

    expect(renderedCards, findsNWidgets(7));
    expect(
      find.descendant(of: renderedCards, matching: find.byType(Opacity)),
      findsNothing,
    );
    expect(find.text('1 / 8'), findsOneWidget);

    final lowestCardBottom = renderedCards
        .evaluate()
        .map(
          (element) => tester
              .getBottomRight(find.byElementPredicate((e) => e == element))
              .dy,
        )
        .reduce((a, b) => a > b ? a : b);
    final indicatorTop = tester.getTopLeft(find.text('1 / 8')).dy;

    expect(indicatorTop, greaterThan(lowestCardBottom));
    expect(indicatorTop - lowestCardBottom, lessThan(64));
  });

  testWidgets('vertical movement settles on a card with spring physics', (
    tester,
  ) async {
    int? selectedIndex;
    await tester.pumpWidget(
      _deck(onCardChanged: (index) => selectedIndex = index),
    );
    await tester.pump();

    await tester.timedDrag(
      find.byType(InfiniteCardDeck),
      const Offset(0, -150),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();

    expect(selectedIndex, isNotNull);
    expect(selectedIndex, isNot(0));
    expect(find.text('1 / 8'), findsNothing);
  });

  testWidgets('carousel spacing and size change visible card geometry', (
    tester,
  ) async {
    final front = find.byKey(const ValueKey('deck-card-card-0'));
    final neighbor = find.byKey(const ValueKey('deck-card-card-1'));

    await tester.pumpWidget(
      _deck(options: const CarouselOptions(spacing: 0, size: 0)),
    );
    final smallWidth = tester.getSize(front).width;
    final closeDistance =
        tester.getCenter(neighbor).dy - tester.getCenter(front).dy;

    await tester.pumpWidget(
      _deck(options: const CarouselOptions(spacing: 1, size: 0)),
    );
    expect(
      tester.getCenter(neighbor).dy - tester.getCenter(front).dy,
      greaterThan(closeDistance),
    );

    await tester.pumpWidget(
      _deck(options: const CarouselOptions(spacing: 1, size: 1)),
    );
    expect(tester.getSize(front).width, greaterThan(smallWidth));
    expect(find.text('1 / 8'), findsOneWidget);
  });

  testWidgets('gliding travels farther than precise for the same fling', (
    tester,
  ) async {
    Future<int> settledIndex(double momentum) async {
      await tester.pumpWidget(const SizedBox.shrink());
      var result = 0;
      await tester.pumpWidget(
        _deck(
          options: CarouselOptions(momentum: momentum),
          onCardChanged: (index) => result = index,
        ),
      );
      await tester.fling(
        find.byType(InfiniteCardDeck),
        const Offset(0, -120),
        1200,
      );
      await tester.pumpAndSettle();
      return result;
    }

    final precise = await settledIndex(0);
    final gliding = await settledIndex(1);
    expect(precise, lessThanOrEqualTo(1));
    expect(gliding, greaterThan(precise));
  });

  testWidgets('horizontal card actions do not move the vertical carousel', (
    tester,
  ) async {
    int? selectedIndex;
    await tester.pumpWidget(
      _deck(onCardChanged: (index) => selectedIndex = index),
    );
    await tester.pump();

    await tester.drag(
      find.byKey(const ValueKey('deck-swipe-card-0')),
      const Offset(-180, 0),
    );
    await tester.pumpAndSettle();

    expect(selectedIndex, isNull);
    expect(find.text('1 / 8'), findsOneWidget);
  });
  testWidgets(
    'horizontal carousel navigates sideways and opens actions upward',
    (tester) async {
      await tester.pumpWidget(
        _deck(
          options: const CarouselOptions(
            direction: Axis.horizontal,
            layout: CarouselLayout.fan,
            reduceMotion: true,
            momentum: 0,
          ),
        ),
      );
      final first = find.byKey(const ValueKey('deck-card-card-0'));
      final next = find.byKey(const ValueKey('deck-card-card-1'));
      expect(
        tester.getCenter(next).dx,
        greaterThan(tester.getCenter(first).dx),
      );

      await tester.drag(find.byType(InfiniteCardDeck), const Offset(-100, 0));
      await tester.pump();
      expect(find.text('2 / 8'), findsOneWidget);

      await tester.drag(
        find.byKey(const ValueKey('deck-swipe-card-1')),
        const Offset(0, -100),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Share'), findsOneWidget);
      expect(find.text('2 / 8'), findsOneWidget);
    },
  );

  testWidgets(
    'rubber band holds at the first card and haptics can be disabled',
    (tester) async {
      final calls = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        calls.add(call);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.pumpWidget(
        _deck(
          options: const CarouselOptions(
            effect: CarouselEffect.rubberBand,
            haptics: false,
            momentum: 0,
          ),
        ),
      );

      final front = find.byKey(const ValueKey('deck-card-card-0'));
      final start = tester.getCenter(front);
      final drag = await tester.startGesture(start);
      await drag.moveBy(const Offset(0, 30));
      await drag.moveBy(const Offset(0, 150));
      await tester.pump();
      expect(tester.getCenter(front).dy, greaterThan(start.dy));
      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.getCenter(front).dy, closeTo(start.dy, .1));
      expect(find.text('1 / 8'), findsOneWidget);

      await tester.drag(find.byType(InfiniteCardDeck), const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(find.text('2 / 8'), findsOneWidget);
      expect(
        calls.where((call) => call.method == 'HapticFeedback.vibrate'),
        isEmpty,
      );
    },
  );
  testWidgets('the smallest horizontal fan fits full card details on a phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 560);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InfiniteCardDeck(
            cards: [_CardWithDetails()],
            options: const CarouselOptions(
              size: 0,
              direction: Axis.horizontal,
              layout: CarouselLayout.fan,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ALEXANDRA MORRISON'), findsOneWidget);
    expect(find.text('12/30'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
