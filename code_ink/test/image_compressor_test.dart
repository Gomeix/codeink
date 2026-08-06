import 'dart:io';

import 'package:code_ink/utils/image_compressor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('compresses a large portfolio image below the upload limit', () {
    final source = File(
      'assets/images/portfolio/portfolio-realismo.png',
    ).readAsBytesSync();

    final compressed = compressImage(source);

    expect(compressed.length, lessThanOrEqualTo(650 * 1024));
    expect(img.decodeJpg(compressed), isNotNull);
  });
}
