import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class CardSnapshotShare {
  static const _prefix = 'card_snapshot_';
  static const _retention = Duration(hours: 1);
  static final _directoryName = RegExp(r'^card_snapshot_[A-Za-z0-9_-]+$');
  static final _imageName = RegExp(r'^card_snapshot_[A-Za-z0-9_-]+\.png$');

  static Future<void> sharePng(Uint8List png, {required Rect origin}) async {
    final cache = await getTemporaryDirectory();
    final directory = await cache.createTemp(_prefix);
    final name = directory.path.split(Platform.pathSeparator).last;

    try {
      final file = await File('${directory.path}/$name.png').writeAsBytes(png);
      await Share.shareXFiles([
        XFile(file.path, mimeType: 'image/png'),
      ], sharePositionOrigin: origin);
    } finally {
      try {
        await directory.delete(recursive: true);
      } on FileSystemException {
        // The system may already have reclaimed the cache.
      }

      // On Android, Share Plus copies the PNG into its FileProvider cache.
      // Leave the copy readable by the recipient while it imports the file.
      if (Platform.isAndroid) {
        Timer(_retention, () => unawaited(purgeExpired()));
      }
    }
  }

  /// Discards expired snapshot files and staging directories from interrupted
  /// shares. Called on app startup as well as after the recipient's read window.
  static Future<void> purgeExpired() async {
    try {
      final cache = await getTemporaryDirectory();
      final cutoff = DateTime.now().subtract(_retention);
      await _purge(
        cache,
        cutoff,
        (entity, name) => entity is Directory && _directoryName.hasMatch(name),
      );
      await _purge(
        Directory('${cache.path}/share_plus'),
        cutoff,
        (entity, name) => entity is File && _imageName.hasMatch(name),
      );
    } catch (_) {
      // Cache cleanup must not block startup.
    }
  }

  static Future<void> _purge(
    Directory directory,
    DateTime cutoff,
    bool Function(FileSystemEntity entity, String name) matches,
  ) async {
    if (await FileSystemEntity.type(directory.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      return;
    }

    await for (final entity in directory.list(followLinks: false)) {
      final name = entity.path.split(Platform.pathSeparator).last;
      if (!matches(entity, name)) continue;
      try {
        final stat = await entity.stat();
        if (stat.modified.isBefore(cutoff)) {
          await entity.delete(recursive: entity is Directory);
        }
      } on FileSystemException {
        // The OS or the share plugin may remove entries concurrently.
      }
    }
  }
}
