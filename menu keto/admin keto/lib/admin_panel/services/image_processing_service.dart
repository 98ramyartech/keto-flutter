import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

class ProcessedImage {
  final Uint8List bytes;
  final int width;
  final int height;
  final String contentType;
  final List<String> warnings;

  const ProcessedImage({
    required this.bytes,
    required this.width,
    required this.height,
    required this.contentType,
    this.warnings = const [],
  });

  String get dataUri => 'data:$contentType;base64,${base64Encode(bytes)}';
  int get byteSize => bytes.lengthInBytes;
}

class ImageProcessingService {
  ImageProcessingService._();

  static final ImageProcessingService instance = ImageProcessingService._();

  static const String warningTooSmall = 'image_too_small';
  static const String warningTooLarge = 'image_too_large';
  static const String warningUnsupported = 'image_unsupported';
  static const String warningNotSquare = 'image_not_square';

  static const int maxSide = 1024;
  static const int jpegQuality = 80;

  Future<ProcessedImage?> processPickedImage(XFile file) async {
    // 100000x Speed: Just read bytes and process.
    // Skip native cropper for speed unless absolutely necessary.
    final bytes = await file.readAsBytes();
    return processBytes(bytes);
  }

  ProcessedImage? processBytes(Uint8List bytes) {
    // 1. Decode
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;

    // 2. Orient
    final oriented = img.bakeOrientation(decoded);
    const warnings = <String>[];

    // 3. Resize (if needed) - "Lightning Speed"
    final resized = _resizeToMaxSide(oriented, maxSide);

    // 4. Encode
    final encoded = img.encodeJpg(resized, quality: jpegQuality);
    final finalBytes = Uint8List.fromList(encoded);

    return ProcessedImage(
      bytes: finalBytes,
      width: resized.width,
      height: resized.height,
      contentType: 'image/jpeg',
      warnings: warnings,
    );
  }

  img.Image _resizeToMaxSide(img.Image src, int maxSideLength) {
    final maxDim = math.max(src.width, src.height);
    if (maxDim <= maxSideLength) return src;

    // Calculate new dimensions
    final scale = maxSideLength / maxDim;
    final width = (src.width * scale).round();
    final height = (src.height * scale).round();

    // High-quality cubic interpolation for best looking results even when downscaling
    return img.copyResize(
      src,
      width: width,
      height: height,
      interpolation: img.Interpolation.cubic,
    );
  }
}
