import 'package:flutter/material.dart';

import '../models/card_data.dart';
import '../models/carousel_options.dart';
import '../providers/card_view_provider.dart';
import '../theme/app_spacing.dart';
import 'infinite_card_deck.dart';

class CarouselSettingsSheet extends StatelessWidget {
  const CarouselSettingsSheet({super.key, required this.provider});

  final CardViewProvider provider;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: provider,
      builder: (context, _) {
        final options = provider.carouselOptions;
        final theme = Theme.of(context);
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .82,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'Customize carousel',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                _CarouselPreview(options: options),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DropdownButtonFormField<CarouselLayout>(
                          key: ValueKey(options.layout),
                          isExpanded: true,
                          initialValue: options.layout,
                          decoration: const InputDecoration(
                            labelText: 'Layout',
                          ),
                          items: [
                            for (final layout in CarouselLayout.values)
                              DropdownMenuItem(
                                value: layout,
                                child: Text(layout.label),
                              ),
                          ],
                          onChanged: (layout) => provider.setCarouselOptions(
                            options.copyWith(layout: layout),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Swipe direction',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        SegmentedButton<Axis>(
                          segments: const [
                            ButtonSegment(
                              value: Axis.horizontal,
                              label: Text('Horizontal'),
                            ),
                            ButtonSegment(
                              value: Axis.vertical,
                              label: Text('Vertical'),
                            ),
                          ],
                          selected: {options.direction},
                          showSelectedIcon: false,
                          onSelectionChanged: (value) =>
                              provider.setCarouselOptions(
                                options.copyWith(direction: value.single),
                              ),
                        ),
                        if (options.direction == Axis.horizontal)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.xs),
                            child: Text(
                              'Swipe up on a card for actions',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        const SizedBox(height: AppSpacing.md),
                        _slider(
                          context,
                          label: 'Flick momentum',
                          sliderKey: const ValueKey('carousel-momentum'),
                          low: 'Low',
                          high: 'High',
                          value: options.momentum,
                          update: (value) => provider.carouselOptions.copyWith(
                            momentum: value,
                          ),
                        ),
                        _slider(
                          context,
                          label: 'Card spacing',
                          sliderKey: const ValueKey('carousel-spacing'),
                          low: 'Close',
                          high: 'Wide',
                          value: options.spacing,
                          update: (value) =>
                              provider.carouselOptions.copyWith(spacing: value),
                        ),
                        _slider(
                          context,
                          label: 'Card size',
                          sliderKey: const ValueKey('carousel-size'),
                          low: 'Small',
                          high: 'Large',
                          value: options.size,
                          update: (value) =>
                              provider.carouselOptions.copyWith(size: value),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        DropdownButtonFormField<CarouselEffect>(
                          key: ValueKey(options.effect),
                          initialValue: options.effect,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Swipe effect',
                            helperText: switch (options.effect) {
                              CarouselEffect.smooth => null,
                              CarouselEffect.spring =>
                                'Cards bounce slightly as they settle.',
                              CarouselEffect.rubberBand => 'The deck stretches at the first and last cards.',
                            },
                            helperMaxLines: 2,
                          ),
                          items: [
                            for (final effect in CarouselEffect.values)
                              DropdownMenuItem(
                                value: effect,
                                child: Text(effect.label),
                              ),
                          ],
                          onChanged: (effect) => provider.setCarouselOptions(
                            options.copyWith(effect: effect),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Reduced motion'),
                          subtitle: const Text(
                            'Skip animated settling and card tilt',
                          ),
                          value: options.reduceMotion,
                          onChanged: (value) => provider.setCarouselOptions(
                            options.copyWith(reduceMotion: value),
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Haptic feedback'),
                          value: options.haptics,
                          onChanged: (value) => provider.setCarouselOptions(
                            options.copyWith(haptics: value),
                          ),
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            onPressed: options == defaultCarouselOptions
                                ? null
                                : () => provider.setCarouselOptions(
                                    defaultCarouselOptions,
                                  ),
                            child: const Text('Reset defaults'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _slider(
    BuildContext context, {
    required String label,
    required Key sliderKey,
    required String low,
    required String high,
    required double value,
    required CarouselOptions Function(double) update,
  }) {
    final theme = Theme.of(context);
    final percent = '${(value * 100).round()}%';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.titleSmall),
          Row(
            children: [
              Text(low, style: theme.textTheme.bodySmall),
              Expanded(
                child: Semantics(
                  label: label,
                  child: Slider(
                    key: sliderKey,
                    value: value,
                    divisions: 20,
                    label: percent,
                    semanticFormatterCallback: (value) =>
                        '${(value * 100).round()} percent',
                    onChanged: (value) => provider.setCarouselOptions(
                      update(value),
                      persist: false,
                    ),
                    onChangeEnd: (value) =>
                        provider.setCarouselOptions(update(value)),
                  ),
                ),
              ),
              Text(high, style: theme.textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _CarouselPreview extends StatelessWidget {
  const _CarouselPreview({required this.options});

  final CarouselOptions options;

  static final _sampleCards = [
    for (final (name, lastFour, start, end) in const [
      ('Travel', '1184', 0xff85454e, 0xff532530),
      ('Groceries', '9201', 0xff3a465d, 0xff1e2536),
      ('Everyday', '6729', 0xff98375b, 0xff602039),
      ('Dining', '3387', 0xff23656b, 0xff123237),
      ('Bills', '7710', 0xff655176, 0xff362842),
    ])
      CardData(
        encryptedCardNumber: '',
        encryptedExpiryDate: '',
        lastFourDigits: lastFour,
        cardType: '',
        cardNickname: name,
        customGradientStartColor: start,
        customGradientEndColor: end,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final horizontal = options.direction == Axis.horizontal;
    final height = (MediaQuery.sizeOf(context).height * .32).clamp(0.0, 250.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            horizontal
                ? 'Preview · Swipe left or right'
                : 'Preview · Swipe up or down',
            style: theme.textTheme.labelMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: SizedBox(
              height: height,
              child: FittedBox(
                child: SizedBox(
                  width: 360,
                  height: 305,
                  child: InfiniteCardDeck(
                    key: const ValueKey('carousel-preview'),
                    initialIndex: 2,
                    showCardActions: false,
                    cards: _sampleCards,
                    options: options,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
