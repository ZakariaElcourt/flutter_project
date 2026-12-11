import 'dart:typed_data';

import 'package:ai_learning_dashboard/core/utils/avatar_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('detects PNG and JPEG images from their magic bytes', () {
    final png = Uint8List.fromList(<int>[
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      0x00,
    ]);
    final jpeg = Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 0xE0, 0x00]);
    final gif = Uint8List.fromList(<int>[0x47, 0x49, 0x46, 0x38, 0x39, 0x61]);

    expect(avatarExtensionFor(png), 'png');
    expect(avatarExtensionFor(jpeg), 'jpeg');
    expect(avatarExtensionFor(gif), isNull);
    expect(avatarExtensionFor(Uint8List(0)), isNull);
  });

  test('uses a 5 MB upload limit', () {
    expect(maxAvatarFileBytes, 5 * 1024 * 1024);
  });
}
