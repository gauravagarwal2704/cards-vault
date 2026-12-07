import 'dart:ui' show lerpDouble;

import 'package:flutter/painting.dart' show Axis;

enum CarouselLayout {
  stacked('Stacked deck'),
  fan('Fan deck');

  const CarouselLayout(this.label);
  final String label;
}

enum CarouselEffect {
  smooth('Smooth'),
  spring('Spring'),
  rubberBand('Rubber band');

  const CarouselEffect(this.label);
  final String label;
}

class CarouselOptions {
  const CarouselOptions({
    this.momentum = 0.5,
    this.spacing = 0.5,
    this.size = 0.5,
    this.direction = Axis.vertical,
    this.layout = CarouselLayout.stacked,
    this.effect = CarouselEffect.smooth,
    this.reduceMotion = false,
    this.haptics = true,
  });

  final double momentum;
  final double spacing;
  final double size;
  final Axis direction;
  final CarouselLayout layout;
  final CarouselEffect effect;
  final bool reduceMotion;
  final bool haptics;

  double get widthFraction => interpolate(size, 0.74, 0.85, 0.94);
  double get peekFraction => interpolate(spacing, 0.14, 0.22, 0.32);
  double get fitFraction => interpolate(spacing, 0.68, 1, 1);
  double get depthCompression => interpolate(spacing, 0.76, 0.76, 0.56);

  static double interpolate(
    double value,
    double low,
    double mid,
    double high,
  ) => value <= .5
      ? lerpDouble(low, mid, value * 2)!
      : lerpDouble(mid, high, (value - .5) * 2)!;

  CarouselOptions copyWith({
    double? momentum,
    double? spacing,
    double? size,
    Axis? direction,
    CarouselLayout? layout,
    CarouselEffect? effect,
    bool? reduceMotion,
    bool? haptics,
  }) => CarouselOptions(
    momentum: momentum ?? this.momentum,
    spacing: spacing ?? this.spacing,
    size: size ?? this.size,
    direction: direction ?? this.direction,
    layout: layout ?? this.layout,
    effect: effect ?? this.effect,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    haptics: haptics ?? this.haptics,
  );

  factory CarouselOptions.fromPreferences(List<String>? saved) {
    // Older versions stored three named presets. Map each to the same values
    // on the new sliders and retain the original vertical deck and gestures.
    if (saved == null) return defaultCarouselOptions;
    if (saved.length == 3) {
      return CarouselOptions(
        momentum: switch (saved[0]) {
          'precise' => 0,
          'gliding' => 1,
          _ => .5,
        },
        spacing: switch (saved[1]) {
          'close' => 0,
          'wide' => 1,
          _ => .5,
        },
        size: switch (saved[2]) {
          'small' => 0,
          'large' => 1,
          _ => .5,
        },
      );
    }
    if (saved.length != 8) return defaultCarouselOptions;

    double readSlider(int index) {
      final value = double.tryParse(saved[index]);
      return value == null || !value.isFinite ? .5 : value.clamp(0, 1);
    }

    return CarouselOptions(
      momentum: readSlider(0),
      spacing: readSlider(1),
      size: readSlider(2),
      direction: saved[3] == Axis.horizontal.name
          ? Axis.horizontal
          : Axis.vertical,
      layout: CarouselLayout.values.firstWhere(
        (value) => value.name == saved[4],
        orElse: () => CarouselLayout.stacked,
      ),
      effect: CarouselEffect.values.firstWhere(
        (value) => value.name == saved[5],
        orElse: () => CarouselEffect.smooth,
      ),
      reduceMotion: saved[6] == 'true',
      haptics: saved[7] != 'false',
    );
  }

  List<String> toPreferences() => [
    momentum.toString(),
    spacing.toString(),
    size.toString(),
    direction.name,
    layout.name,
    effect.name,
    reduceMotion.toString(),
    haptics.toString(),
  ];

  @override
  bool operator ==(Object other) =>
      other is CarouselOptions &&
      other.momentum == momentum &&
      other.spacing == spacing &&
      other.size == size &&
      other.direction == direction &&
      other.layout == layout &&
      other.effect == effect &&
      other.reduceMotion == reduceMotion &&
      other.haptics == haptics;

  @override
  int get hashCode => Object.hash(
    momentum,
    spacing,
    size,
    direction,
    layout,
    effect,
    reduceMotion,
    haptics,
  );
}

const defaultCarouselOptions = CarouselOptions();
