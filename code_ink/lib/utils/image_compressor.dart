import 'dart:typed_data';

import 'package:image/image.dart' as img;

Uint8List compressImage(
  Uint8List source, {
  int maxBytes = 650 * 1024,
  int maxDimension = 1400,
}) {
  final original = img.decodeImage(source);
  if (original == null) {
    throw const FormatException('Formato de imagem não suportado');
  }
  img.Image decoded = img.bakeOrientation(original);

  if (decoded.width > maxDimension || decoded.height > maxDimension) {
    if (decoded.width >= decoded.height) {
      decoded = img.copyResize(decoded, width: maxDimension);
    } else {
      decoded = img.copyResize(decoded, height: maxDimension);
    }
  }

  var quality = 84;
  var encoded = Uint8List.fromList(img.encodeJpg(decoded, quality: quality));

  while (encoded.length > maxBytes) {
    if (quality > 40) {
      quality -= 8;
    } else {
      final nextWidth = (decoded.width * .85).round();
      final nextHeight = (decoded.height * .85).round();
      if (nextWidth < 320 || nextHeight < 320) break;
      decoded = img.copyResize(decoded, width: nextWidth, height: nextHeight);
      quality = 76;
    }
    encoded = Uint8List.fromList(img.encodeJpg(decoded, quality: quality));
  }

  if (encoded.length > maxBytes) {
    throw const FormatException('Não foi possível comprimir a imagem');
  }
  return encoded;
}
