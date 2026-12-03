import 'package:cards_wallet/models/card_data.dart';
import 'package:cards_wallet/models/carousel_options.dart';
import 'package:cards_wallet/widgets/infinite_card_deck.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

CardData _card(int index) => CardData(
  encryptedCardNumber: 'encrypted-$index',
  encryptedExpiryDate: 'encrypted-expiry-$index',
  lastFourDigits: index.toString().padLeft(4, '0'),
  cardType: 'visa',
  id: 'card-$index',
);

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

void main() {
  testWidgets('swipe Edit targets the focused card and closes the tray', (
    tester,
  ) async {
    CardData? edited;
    await tester.pumpWidget(_deck(onCardEdit: (card) => edited = card));
    await tester.pump();
    await tester.drag(
      find.byKey(const ValueKey('deck-swipe-card-0')),
      const Offset(-180, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(edited?.id, 'card-0');
    expect(find.text('Edit'), findsNothing);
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
      _deck(
        options: (
          swipe: CarouselSwipe.balanced,
          spacing: CarouselSpacing.close,
          size: CarouselSize.small,
        ),
      ),
    );
    final smallWidth = tester.getSize(front).width;
    final closeDistance =
        tester.getCenter(neighbor).dy - tester.getCenter(front).dy;

    await tester.pumpWidget(
      _deck(
        options: (
          swipe: CarouselSwipe.balanced,
          spacing: CarouselSpacing.wide,
          size: CarouselSize.small,
        ),
      ),
    );
    expect(
      tester.getCenter(neighbor).dy - tester.getCenter(front).dy,
      greaterThan(closeDistance),
    );

    await tester.pumpWidget(
      _deck(
        options: (
          swipe: CarouselSwipe.balanced,
          spacing: CarouselSpacing.wide,
          size: CarouselSize.large,
        ),
      ),
    );
    expect(tester.getSize(front).width, greaterThan(smallWidth));
    expect(find.text('1 / 8'), findsOneWidget);
  });

  testWidgets('gliding travels farther than precise for the same fling', (
    tester,
  ) async {
    Future<int> settledIndex(CarouselSwipe swipe) async {
      await tester.pumpWidget(const SizedBox.shrink());
      var result = 0;
      await tester.pumpWidget(
        _deck(
          options: (
            swipe: swipe,
            spacing: CarouselSpacing.standard,
            size: CarouselSize.standard,
          ),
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

    final precise = await settledIndex(CarouselSwipe.precise);
    final gliding = await settledIndex(CarouselSwipe.gliding);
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
}
