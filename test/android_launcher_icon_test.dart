import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

void main() {
  test('burgundy launcher foreground fits inside the adaptive safe circle', () {
    final foreground = image.decodePng(
      File(
        'android/app/src/main/res/drawable-nodpi/ic_launcher_adaptive_burgundy.png',
      ).readAsBytesSync(),
    )!;
    expect(foreground.width, 432);
    expect(foreground.height, 432);
    expect(foreground.getPixel(0, 0).a, 0);

    // A 432 px layer represents 108 dp. Keep the mark within the 66 dp
    // circle so even the corners of the horizontal card can survive the mask.
    const safeRadius = 132.0;
    const center = 216.0;
    var artworkPixels = 0;
    var clippedPixels = 0;
    for (final pixel in foreground) {
      if (pixel.a < 16) continue;
      artworkPixels++;
      final dx = pixel.x + 0.5 - center;
      final dy = pixel.y + 0.5 - center;
      if (dx * dx + dy * dy > safeRadius * safeRadius) clippedPixels++;
    }
    expect(artworkPixels, greaterThan(1000));
    expect(clippedPixels, 0);

    final adaptiveIcon = File(
      'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher_burgundy.xml',
    ).readAsStringSync();
    expect(
      adaptiveIcon,
      contains(
        '<foreground android:drawable="@drawable/ic_launcher_adaptive_burgundy"',
      ),
    );
    expect(
      adaptiveIcon,
      contains(
        '<background android:drawable="@color/cardvault_icon_burgundy_background"',
      ),
    );
  });
}
